# mac-setup

macOS 用の最小セットアップ。Ubuntu 側の `install.sh` / `bootstrap.sh` とは独立で、
zsh / Oh My Zsh / fzf 周りだけを移植する。

## 適用

```sh
git clone <this-repo> ~/dotfiles
~/dotfiles/mac-setup/setup.sh
exec zsh
```

## 中身

- `Brewfile` — zsh / git / fzf / zoxide / eza / bat / fd / ripgrep
  (Ubuntu の `apt/dev-packages.txt` の CLI ツールに対応)。
- `.zshrc` — Oh My Zsh (テーマ `robbyrussell`, `plugins=(git)`) +
  zoxide/fzf の初期化 + tmux 自動アタッチ (リモートのみ)。`setup.sh` が
  `~/.zshrc` にコピーする (既存があれば `~/.zshrc.bak.<timestamp>` に退避)。
- `setup.sh` — Homebrew 導入 → `brew bundle` → Oh My Zsh → `.zshrc` 配置。冪等。

## Ubuntu 版との違い

- パッケージは apt ではなく Homebrew。`bat`/`fd` は macOS では本来の名前
  (Linux の `batcat`/`fdfind` ではない)。
- `chsh` は基本不要 (macOS は標準で zsh)。Homebrew の新しい zsh に切り替えたい
  場合のみ `setup.sh` が手順を案内する。
- IME (fcitx5/ibus/mozc) / GNOME / Neovim 等の Linux・デスクトップ固有部分は含まない。
