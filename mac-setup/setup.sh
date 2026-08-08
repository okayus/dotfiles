#!/usr/bin/env bash
# macOS セットアップ。プロファイルで入れる範囲を変える。冪等。
#
#   ./mac-setup/setup.sh            # base     (既定。職場 Mac はこれ)
#   ./mac-setup/setup.sh personal   # base + 個人の private repo 一式
#
# base:
#   Homebrew / CLI ツール / Oh My Zsh / zsh・wezterm・tmux 設定 / nvim + nvim-config
#   すべて public repo で完結する。個人 GitHub アカウントへのログインは不要。
#   ~/.gitconfig には一切触らない（職場マシンに個人メールを持ち込まないため）。
#
# personal:
#   base に加えて okayus-claude (Claude Code 設定) と個人リポジトリを入れる。
#   個人アカウントでの `gh auth login` が必要。

set -euo pipefail

PROFILE="${1:-base}"
case "$PROFILE" in
  base|personal) ;;
  *) echo "usage: $0 [base|personal]" >&2; exit 2 ;;
esac

# dotfiles のルート（このスクリプトの位置から解決するので clone 先を問わない）
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
DOTFILES="$(cd "$HERE/.." && pwd -P)"
SHARED="$DOTFILES/shared"
STAMP="$(date +%Y%m%d%H%M%S)"

log()  { printf '\033[1;34m[mac-setup:%s]\033[0m %s\n' "$PROFILE" "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }

if [ "$(uname -s)" != "Darwin" ]; then
  warn "macOS 専用スクリプトです (uname=$(uname -s))。中止します。"
  exit 1
fi

# link <target> <linkpath> — 実体があれば退避してから symlink
link() {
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
  log "link: ${linkpath#$HOME/} -> ${target#$DOTFILES/}"
}

# ---------- 1. Homebrew ----------
if ! command -v brew >/dev/null 2>&1; then
  log "install Homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
  log "Homebrew は既存 (skip)"
fi

# このシェルに brew を読み込む (Apple Silicon / Intel 両対応)
if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [ -x /usr/local/bin/brew ]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# ---------- 2. パッケージ ----------
log "brew bundle (Brewfile.base)"
brew bundle --file="$HERE/Brewfile.base"

if [ "$PROFILE" = "personal" ]; then
  log "brew bundle (Brewfile.personal)"
  brew bundle --file="$HERE/Brewfile.personal"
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

# ---------- 4. 共用設定を配置 ----------
# symlink なので、このマシンで設定を直すと dotfiles の差分になる。
link "$SHARED/zshrc"       "$HOME/.zshrc"
link "$SHARED/wezterm.lua" "$HOME/.wezterm.lua"
link "$SHARED/tmux.conf"   "$HOME/.config/tmux/tmux.conf"

# マシン固有ファイルの雛形（既にあれば触らない）
if [ ! -f "$HOME/.zshrc.local" ]; then
  cp "$HERE/local-examples/zshrc.local.example" "$HOME/.zshrc.local"
  log "create: ~/.zshrc.local (雛形。マシン固有の設定はここへ)"
fi
# 起動時ワークスペースは実在のプロジェクト名を含むため、雛形はプレースホルダのみ。
# この repo は public なので、実際のディレクトリ名はここには置かない。
if [ ! -f "$HOME/.wezterm.local.lua" ]; then
  cp "$HERE/local-examples/wezterm.local.lua.example" "$HOME/.wezterm.local.lua"
  log "create: ~/.wezterm.local.lua (雛形。起動時ワークスペースはここへ)"
fi

# ---------- 5. nvim 設定 (public repo・認証不要) ----------
if [ ! -d "$HOME/.config/nvim" ]; then
  log "clone nvim-config (LazyVim)"
  git clone https://github.com/okayus/nvim-config.git "$HOME/.config/nvim"
else
  log "~/.config/nvim は既存 (skip)"
fi

# ---------- 6. mise でランタイム ----------
if command -v mise >/dev/null 2>&1; then
  if [ ! -f "$HOME/.config/mise/config.toml" ]; then
    mkdir -p "$HOME/.config/mise"
    cp "$HERE/mise-config.toml" "$HOME/.config/mise/config.toml"
    log "create: ~/.config/mise/config.toml"
  fi
  log "mise install (node/fd/uv)"
  mise install || warn "mise install が失敗。あとで手動実行のこと"
fi

# ---------- 7. personal のみ: private repo ----------
if [ "$PROFILE" = "personal" ]; then
  if ! gh auth status >/dev/null 2>&1; then
    warn "gh 未認証。'gh auth login' 後にもう一度 personal で実行すると private repo が入る"
  else
    clone_if_missing() {  # <repo> <dest>
      if [ ! -d "$2" ]; then
        log "clone $1"
        git clone "https://github.com/okayus/$1.git" "$2" || warn "clone 失敗: $1"
      fi
    }
    clone_if_missing okayus-claude "$HOME/okayus-claude"
    clone_if_missing obsidian-memo "$HOME/obsidian-memo"
    clone_if_missing daily-tools   "$HOME/dev/daily-tools"

    if [ -x "$HOME/okayus-claude/bootstrap.sh" ]; then
      log "okayus-claude/bootstrap.sh"
      "$HOME/okayus-claude/bootstrap.sh"
    fi
  fi
fi

# ---------- 8. ログインシェル ----------
BREW_ZSH="$(brew --prefix)/bin/zsh"
if [ -x "$BREW_ZSH" ] && [ "${SHELL:-}" != "$BREW_ZSH" ]; then
  warn "ログインシェルを Homebrew zsh にする場合は手動で:"
  warn "  echo '$BREW_ZSH' | sudo tee -a /etc/shells"
  warn "  chsh -s '$BREW_ZSH'"
fi

cat <<EOF

==========================================================
mac-setup ($PROFILE) 完了。新しいシェルを開く:  exec zsh

確認:
  Ctrl+R / Ctrl+T / Alt+C   fzf が出るか
  z <dir>                   zoxide でジャンプできるか
  nvim                      LazyVim が起動しプラグインが入るか
  tmux                      prefix + | で分割できるか

設定を直すと $DOTFILES の差分になる:
  git -C $DOTFILES status

このマシンだけの設定:
  ~/.zshrc.local
  ~/.wezterm.local.lua
  ~/.config/tmux/local.conf
EOF

if [ "$PROFILE" = "base" ]; then
cat <<'EOF'

base プロファイルなので ~/.gitconfig は触っていない。
コミット用の名前とメールはこのマシンで自分で設定すること:
  git config --global user.name  "..."
  git config --global user.email "..."
EOF
fi
echo "=========================================================="
