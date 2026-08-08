# mac-setup

macOS 用セットアップ。**プロファイル**で入れる範囲を変える。冪等。

```sh
git clone https://github.com/okayus/dotfiles.git ~/dotfiles
~/dotfiles/mac-setup/setup.sh            # base（既定）
~/dotfiles/mac-setup/setup.sh personal   # base + 個人の private repo
exec zsh
```

## プロファイル

| | base | personal |
|---|---|---|
| 想定 | **職場の Mac** | 個人の Mac |
| Homebrew / CLI ツール | ○ | ○ |
| zsh (Oh My Zsh) / tmux / wezterm | ○ | ○ |
| nvim + nvim-config | ○ | ○ |
| mise (node/fd/uv) | ○ | ○ |
| 個人 GitHub へのログイン | **不要** | 必要 |
| `~/.gitconfig` | **触らない** | 触らない |
| okayus-claude (Claude Code 設定) | × | ○ |
| obsidian-memo / daily-tools | × | ○ |
| rustup | × | ○ |

base が参照するのは public repo（`dotfiles`, `nvim-config`）だけなので、
職場の Mac に個人アカウントでログインする必要がない。

### base が `~/.gitconfig` を触らない理由

`~/.gitconfig` には個人のコミット用メールアドレスが入る。職場のマシンに
それを配ると、業務リポジトリへのコミットに個人メールが混ざる。
base 完了後、そのマシンで使う名前とメールを自分で設定すること。

```sh
git config --global user.name  "..."
git config --global user.email "..."
```

## 設定の実体は `shared/`

`~/.zshrc` `~/.wezterm.lua` `~/.config/tmux/tmux.conf` は
[`dotfiles/shared/`](../shared) への **symlink**。Ubuntu と macOS で同じ
ファイルを使う（唯一の正）。このマシンで設定を直すと `dotfiles` の差分になる。

## マシン固有の設定は 3 つのローカルファイルへ

`shared/` には**マシン固有の値を書かない**。個別の設定は次に置く。
どれも dotfiles では追跡しない。

| ファイル | 用途 |
|---|---|
| `~/.zshrc.local` | PATH 追加、alias、プロキシなど。`shared/zshrc` の最後で読む |
| `~/.wezterm.local.lua` | 起動時ワークスペース、フォントサイズ。`function(config, wezterm)` を return する |
| `~/.config/tmux/local.conf` | tmux の上書き |

雛形は [`local-examples/`](local-examples) にあり、`setup.sh` が
（存在しなければ）コピーする。

**起動時ワークスペースを `shared/wezterm.lua` に書かない**のは、マシンごとに
ディレクトリ構成が違うのに加えて、この repo が public だからでもある。
実在のプロジェクト名は `~/.wezterm.local.lua` にだけ置くこと。

`~/.wezterm.local.lua` が壊れていても wezterm 本体は起動する（`pcall` で
握って `wezterm.log_error` に流す）。

## Ubuntu 版との違い

- パッケージは apt ではなく Homebrew。`bat`/`fd` は macOS では本来の名前で入る。
- `chsh` は基本不要（macOS は標準で zsh）。Homebrew の新しい zsh に切り替えたい
  場合のみ `setup.sh` が手順を案内する。
- IME (fcitx5/mozc) / GNOME / `/etc/default/keyboard` などデスクトップ固有部分は含まない。
  CapsLock→Ctrl は macOS の システム設定 > キーボード > 修飾キー で設定する。
- rust / haskell のツールチェイン（`rust_analyzer` / `hls`）は base に入れない。
  入っていなければ nvim が該当 LSP を読み込まないだけで、他は普通に動く。

## 検証済みの挙動

Linux 上で以下を実機確認してある（macOS 分岐は条件を反転して検証）。

- `shared/tmux.conf` — `default-shell` が存在するパスに解決される。
  copy-mode の `y` が Linux で `wl-copy`、Darwin 分岐で `pbcopy` になる。
- `shared/wezterm.lua` — `~/.wezterm.local.lua` の設定が実際に反映される。
  ローカルファイルが壊れていても本体は起動する。
- `shared/zshrc` — `zsh -n` 構文チェック。

未検証: Homebrew の formula 名（Linux から `brew` を実行できないため）。
初回の `brew bundle` で失敗したら `Brewfile.base` の名前を直すこと。
