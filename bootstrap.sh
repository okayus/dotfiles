#!/usr/bin/env bash
# Developer environment bootstrap (zsh / nvim / mise / Claude Code / repos).
#
# install.sh    -> system & desktop (keyboard, IME, GNOME)
# bootstrap.sh  -> developer toolchain on top
#
# 推奨実行順:
#   ./install.sh    # 一度だけ。再ログインしてから ↓
#   ./bootstrap.sh
#
# secrets (~/.claude, ~/.ssh, ~/crena/.env など) は別途 rsync で持ち込む前提。

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

log()  { printf '\033[1;34m[bootstrap]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }

CRENA_REPOS_FILE="${CRENA_REPOS_FILE:-$DOTFILES_DIR/repos/crena.txt}"
NVIM_CONFIG_REPO="https://github.com/okayus/nvim-config.git"
CLINIC_REPO="https://github.com/okayus/clinic.git"

# ---------- 1. apt パッケージ ----------
log "apt update & install dev packages"
sudo apt update
xargs -a "$DOTFILES_DIR/apt/dev-packages.txt" sudo apt install -y
# Ubuntu の bat/fd は batcat/fdfind なので .zshrc 側のエイリアスでカバー

# ---------- 2. デフォルトシェルを zsh に ----------
if [ "$(getent passwd "$USER" | cut -d: -f7)" != "/usr/bin/zsh" ]; then
  log "change login shell to zsh (パスワード入力が必要)"
  chsh -s /usr/bin/zsh || warn "chsh に失敗。後で手動で実行してください"
fi

# ---------- 3. Oh My Zsh ----------
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  log "install Oh My Zsh"
  RUNZSH=no CHSH=no sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" \
    "" --unattended
else
  log "Oh My Zsh は既存 (skip)"
fi

# ---------- 4. mise (Node / uv 等のランタイム管理) ----------
if ! command -v mise >/dev/null 2>&1 && [ ! -x "$HOME/.local/bin/mise" ]; then
  log "install mise"
  curl https://mise.run | sh
fi
export PATH="$HOME/.local/bin:$PATH"

if [ -f "$HOME/.config/mise/config.toml" ]; then
  log "mise install (config.toml 検出)"
  mise install || warn "mise install で一部失敗"
else
  warn "~/.config/mise/config.toml が無い。rsync 後に 'mise install' を実行してください"
fi

# ---------- 5. pnpm / bun / deno ----------
if ! command -v pnpm >/dev/null 2>&1; then
  log "install pnpm"
  curl -fsSL https://get.pnpm.io/install.sh | sh -
fi

if [ ! -d "$HOME/.bun" ]; then
  log "install bun"
  curl -fsSL https://bun.sh/install | bash
fi

if [ ! -d "$HOME/.deno" ]; then
  log "install deno"
  curl -fsSL https://deno.land/install.sh | sh
fi

# ---------- 5b. PATH 設定を ~/.zshrc に追記 (冪等) ----------
# pnpm v11+ は $PNPM_HOME/bin に置かれるが、公式インストーラが
# 非対話モードで zsh の rc を更新しないことがあるので自前で書く。
# bun も同様、mise は activate も必要なのでまとめて。
ZSHRC="$HOME/.zshrc"
MARKER="# >>> dotfiles bootstrap PATH >>>"
if [ -f "$ZSHRC" ] && ! grep -qF "$MARKER" "$ZSHRC"; then
  log "append PATH config to ~/.zshrc"
  cat >> "$ZSHRC" <<'EOF'

# >>> dotfiles bootstrap PATH >>>
# pnpm (v11+: binaries live in $PNPM_HOME/bin)
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in *":$PNPM_HOME/bin:"*) ;; *) export PATH="$PNPM_HOME/bin:$PATH" ;; esac

# bun
export BUN_INSTALL="$HOME/.bun"
case ":$PATH:" in *":$BUN_INSTALL/bin:"*) ;; *) export PATH="$BUN_INSTALL/bin:$PATH" ;; esac

# mise (runtime activation)
if [ -x "$HOME/.local/bin/mise" ]; then
  eval "$($HOME/.local/bin/mise activate zsh)"
fi

# zoxide (z コマンド: cd 履歴から jump)
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh)"
fi

# fzf (Ctrl+R 履歴検索 / Ctrl+T ファイル選択 / Alt+C ディレクトリ移動)
if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --zsh)"
fi
# <<< dotfiles bootstrap PATH <<<
EOF
else
  log "~/.zshrc に PATH 設定は反映済み (skip)"
fi

# ---------- 6. Neovim (stable, v0.11+) ----------
if ! command -v nvim >/dev/null 2>&1 || ! nvim --version | head -1 | grep -qE 'v0\.(1[1-9]|[2-9][0-9])'; then
  log "install Neovim stable to /opt"
  TMP=$(mktemp -d)
  curl -fsSL -o "$TMP/nvim.tar.gz" \
    https://github.com/neovim/neovim/releases/download/stable/nvim-linux-x86_64.tar.gz
  sudo tar -C /opt -xzf "$TMP/nvim.tar.gz"
  sudo ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim
  rm -rf "$TMP"
else
  log "nvim は既存 (skip)"
fi

if [ ! -d "$HOME/.config/nvim" ]; then
  log "clone nvim-config (LazyVim)"
  git clone "$NVIM_CONFIG_REPO" "$HOME/.config/nvim"
else
  log "~/.config/nvim は既存 (skip)"
fi

# ---------- 7. Claude Code (native installer) ----------
if [ ! -x "$HOME/.local/bin/claude" ]; then
  log "install Claude Code"
  curl -fsSL https://claude.ai/install.sh | bash
else
  log "claude は既存 (skip)"
fi

# ---------- 7b. ~/.claude config (commands / skills / settings) ----------
if [ -x "$DOTFILES_DIR/install-claude.sh" ]; then
  log "install ~/.claude config (delegating to install-claude.sh)"
  "$DOTFILES_DIR/install-claude.sh"
fi

# ---------- 8. GitHub CLI 認証 ----------
if ! gh auth status >/dev/null 2>&1; then
  log "gh auth login (ブラウザ認証)"
  gh auth login -h github.com -p https -w || warn "gh 認証は後でやり直し可能"
else
  log "gh は認証済み (skip)"
fi

# ---------- 9. リポジトリのクローン ----------
mkdir -p "$HOME/workspace" "$HOME/crena"

if [ ! -d "$HOME/workspace/clinic/.git" ]; then
  log "clone clinic"
  git clone "$CLINIC_REPO" "$HOME/workspace/clinic"
else
  log "clinic は既存 (skip)"
fi

if [ -f "$CRENA_REPOS_FILE" ]; then
  count=$(grep -cv '^\s*$' "$CRENA_REPOS_FILE" || true)
  log "clone crena 配下のリポジトリ ($count 件)"
  cd "$HOME/crena"
  while IFS= read -r url; do
    [ -z "$url" ] && continue
    name=$(basename "$url" .git)
    if [ -d "$name/.git" ]; then
      echo "  skip $name"
    else
      git clone "$url" "$name" || warn "clone 失敗: $url"
    fi
  done < "$CRENA_REPOS_FILE"
  cd - >/dev/null
else
  warn "$CRENA_REPOS_FILE が無い (skip)"
fi

# ---------- 10. 仕上げメモ ----------
cat <<'EOF'

==========================================================
bootstrap 完了。残り手作業（旧マシンから rsync 推奨）:

  rsync -av ~/.zshrc ~/.gitconfig NEW:~/
  rsync -av ~/.config/mise/ NEW:~/.config/mise/
  rsync -av ~/.claude/ NEW:~/.claude/
  rsync -av ~/crena/.env ~/crena/.mcp.json ~/crena/CLAUDE.md \
            ~/crena/.claude/ NEW:~/crena/
  rsync -av ~/.ssh/ NEW:~/.ssh/   # 必要なら

完了後:
  - 新シェル起動 (`exec zsh` か再ログイン)
  - `mise install` で Node/uv 等を実体化
  - `claude` 初回起動でログイン
  - chmod 700 ~/crena/.env
==========================================================
EOF
