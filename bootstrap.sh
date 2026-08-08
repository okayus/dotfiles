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

# ---------- 5b. 共用設定を配置 (symlink・冪等) ----------
# PATH / mise / zoxide / fzf の設定は shared/zshrc が持つ。以前はこのスクリプトが
# ~/.zshrc へ追記していたが、それだと macOS 側と内容が二重管理になり静かにずれる。
# shared/ を唯一の正とし、両 OS がそこへ symlink を張る。
#
# マシン固有の設定は追跡しない ~/.zshrc.local / ~/.wezterm.local.lua /
# ~/.config/tmux/local.conf に置く（shared/ 側がそれぞれ読み込む）。
SHARED="$DOTFILES_DIR/shared"
STAMP="$(date +%Y%m%d%H%M%S)"

link_shared() {  # <target> <linkpath>
  local target="$1" linkpath="$2"
  if [ -L "$linkpath" ] && [ "$(readlink "$linkpath")" = "$target" ]; then
    return 0
  fi
  if [ -e "$linkpath" ] || [ -L "$linkpath" ]; then
    warn "既存を退避: $linkpath -> $linkpath.bak.$STAMP"
    mv "$linkpath" "$linkpath.bak.$STAMP"
  fi
  mkdir -p "$(dirname "$linkpath")"
  ln -sfn "$target" "$linkpath"
  log "link: ${linkpath#$HOME/} -> shared/$(basename "$target")"
}

link_shared "$SHARED/zshrc"       "$HOME/.zshrc"
link_shared "$SHARED/wezterm.lua" "$HOME/.wezterm.lua"
link_shared "$SHARED/tmux.conf"   "$HOME/.config/tmux/tmux.conf"

if [ ! -f "$HOME/.zshrc.local" ]; then
  cp "$DOTFILES_DIR/mac-setup/local-examples/zshrc.local.example" "$HOME/.zshrc.local"
  log "create: ~/.zshrc.local (雛形)"
fi
if [ ! -f "$HOME/.wezterm.local.lua" ]; then
  cp "$DOTFILES_DIR/mac-setup/local-examples/wezterm.local.lua.example" "$HOME/.wezterm.local.lua"
  log "create: ~/.wezterm.local.lua (雛形。起動時ワークスペースはここへ)"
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
bootstrap 完了。

zsh / wezterm / tmux の設定は shared/ への symlink になっている。
旧マシンから ~/.zshrc を rsync してはいけない（symlink を実体で
潰してしまい、また二重管理に戻る）。

このマシンだけの設定は次に書く（追跡しない）:
  ~/.zshrc.local
  ~/.wezterm.local.lua          # 起動時ワークスペースはここ
  ~/.config/tmux/local.conf

残り手作業（旧マシンから rsync 推奨）:

  rsync -av ~/.gitconfig NEW:~/
  rsync -av ~/.config/mise/ NEW:~/.config/mise/
  rsync -av ~/.zshrc.local ~/.wezterm.local.lua NEW:~/   # あれば
  rsync -av ~/crena/.env ~/crena/.mcp.json ~/crena/CLAUDE.md \
            ~/crena/.claude/ NEW:~/crena/
  rsync -av ~/.ssh/ NEW:~/.ssh/   # 必要なら

Claude Code の設定 (~/.claude) は private repo で管理する:
  git clone git@github.com:okayus/okayus-claude.git
  ./okayus-claude/bootstrap.sh

完了後:
  - 新シェル起動 (`exec zsh` か再ログイン)
  - `mise install` で Node/uv 等を実体化
  - `claude` 初回起動でログイン
  - chmod 700 ~/crena/.env
==========================================================
EOF
