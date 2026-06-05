# ~/.zshrc — macOS minimal (Oh My Zsh + fzf + zoxide)
# Ubuntu 側の ~/.zshrc から zsh/omz/fzf 部分だけ移植した最小版。
# setup.sh が ~/.zshrc にコピーする。

# ===== Homebrew (Apple Silicon: /opt/homebrew, Intel: /usr/local) =====
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# ===== Oh My Zsh =====
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git)
source "$ZSH/oh-my-zsh.sh"

# ===== completions =====
autoload -Uz compinit
compinit

# ===== zoxide (z: frecency でディレクトリ jump) =====
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh)"
fi

# ===== fzf (Ctrl+R 履歴検索 / Ctrl+T ファイル選択 / Alt+C ディレクトリ移動) =====
if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --zsh)"
fi

# ===== aliases (任意。必要ならコメントを外す) =====
# macOS の Homebrew では bat/fd/eza は本来の名前で入るのでリネーム用 alias は不要。
# command -v eza >/dev/null 2>&1 && alias ls='eza'
# command -v bat >/dev/null 2>&1 && alias cat='bat --paging=never'

# ===== tmux auto-attach (リモートセッションのみ) =====
# SSH/mosh ログイン時、対話シェルかつ tmux 外なら自動アタッチ。
# 既存セッション "main" があれば再接続、無ければ新規 (-A)。ローカル端末では起動しない。
if [[ -o interactive && -z "$TMUX" && -z "$VSCODE_INJECTION" && "$TERM_PROGRAM" != "vscode" ]]; then
  if [[ -n "$SSH_CONNECTION" || -n "$SSH_TTY" ]]; then
    if command -v tmux >/dev/null 2>&1; then
      tmux new-session -A -s main
    fi
  fi
fi
