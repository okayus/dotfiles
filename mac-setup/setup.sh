#!/usr/bin/env bash
# macOS minimal setup: Homebrew + CLI ツール + Oh My Zsh + ~/.zshrc。
# Ubuntu 側の install.sh / bootstrap.sh とは独立。冪等。
#
#   git clone <repo> ~/dotfiles
#   ~/dotfiles/mac-setup/setup.sh

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

log()  { printf '\033[1;34m[mac-setup]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[warn]\033[0m %s\n' "$*"; }

if [[ "$(uname -s)" != "Darwin" ]]; then
  warn "macOS 専用スクリプトです (uname=$(uname -s))。中止します。"
  exit 1
fi

# ---------- 1. Homebrew ----------
if ! command -v brew >/dev/null 2>&1; then
  log "install Homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
  log "Homebrew は既存 (skip)"
fi

# このシェルに brew を読み込む (Apple Silicon / Intel 両対応)
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# ---------- 2. CLI パッケージ ----------
log "brew bundle (Brewfile)"
brew bundle --file="$HERE/Brewfile"

# ---------- 3. Oh My Zsh ----------
if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
  log "install Oh My Zsh"
  RUNZSH=no CHSH=no sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" \
    "" --unattended
else
  log "Oh My Zsh は既存 (skip)"
fi

# ---------- 4. ~/.zshrc を配置 (差分があればバックアップ) ----------
if [[ -f "$HOME/.zshrc" ]] && ! cmp -s "$HERE/.zshrc" "$HOME/.zshrc"; then
  BAK="$HOME/.zshrc.bak.$(date +%Y%m%d%H%M%S)"
  log "既存 ~/.zshrc を $BAK に退避"
  cp "$HOME/.zshrc" "$BAK"
fi
log "copy mac-setup/.zshrc -> ~/.zshrc"
cp "$HERE/.zshrc" "$HOME/.zshrc"

# ---------- 5. (任意) ログインシェルを Homebrew zsh に ----------
# macOS 標準でも zsh だが、Brewfile で入れた新しい zsh を使いたい場合のみ。
BREW_ZSH="$(brew --prefix)/bin/zsh"
if [[ -x "$BREW_ZSH" ]] && [[ "$SHELL" != "$BREW_ZSH" ]]; then
  warn "ログインシェルを Homebrew zsh にしたい場合は手動で:"
  warn "  echo '$BREW_ZSH' | sudo tee -a /etc/shells"
  warn "  chsh -s '$BREW_ZSH'"
fi

cat <<'EOF'

==========================================================
mac-setup 完了。新しいシェルを開く:  exec zsh

確認:
  - Ctrl+R / Ctrl+T / Alt+C が fzf になっているか
  - z <dir> でジャンプできるか (zoxide)
==========================================================
EOF
