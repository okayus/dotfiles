# dotfiles

Personal dev-environment setup for **Ubuntu** (apt) and **macOS** (Homebrew).
JP keyboard layout, CapsLock as Ctrl, Mozc IME (Ubuntu), and a portable
zsh / Oh My Zsh / fzf shell stack shared across both OSes.

> 個人/業務固有の設定（`~/.claude` の commands・skills、クローンする社内 repo の
> 一覧など）はこの public repo には含めていない。それらは別の private repo で管理。

## Apply on a new machine

### Ubuntu

```sh
git clone <this-repo> ~/dotfiles
~/dotfiles/install.sh        # system & desktop (sudo, requires logout)
# log out / log back in
~/dotfiles/bootstrap.sh      # developer toolchain
```

`install.sh` と `bootstrap.sh` は独立。前者はOS/デスクトップ寄り、
後者はzsh/nvim/mise/Claude Codeなどの開発環境を載せる。

### macOS

```sh
git clone <this-repo> ~/dotfiles
~/dotfiles/mac-setup/setup.sh            # base（既定。職場の Mac はこれ）
~/dotfiles/mac-setup/setup.sh personal   # base + 個人の private repo
exec zsh
```

`base` は public repo だけで完結し、個人 GitHub アカウントへのログインを
必要としない。`~/.gitconfig` にも触らないので、職場のマシンに個人のコミット用
メールアドレスが持ち込まれることがない。詳細は
[`mac-setup/README.md`](mac-setup/README.md)。

## Layout

### 共通（Ubuntu / macOS 両方が使う）

- `shared/` — OS 非依存の設定本体。**これが唯一の正**で、各 OS のインストーラが
  ここへ symlink を張る。
  - `zshrc` → `~/.zshrc`
  - `wezterm.lua` → `~/.wezterm.lua`
  - `tmux.conf` → `~/.config/tmux/tmux.conf`

  マシン固有の値は書かない。個別の設定は `~/.zshrc.local` /
  `~/.wezterm.local.lua` / `~/.config/tmux/local.conf` に置く（追跡しない）。
  起動時ワークスペースなど**実在のプロジェクト名は、public なこの repo には
  置かず**ローカルファイルにだけ書く。

### macOS

- `mac-setup/` — `setup.sh [base|personal]`、`Brewfile.base` / `Brewfile.personal`、
  ローカル設定の雛形 `local-examples/`。`shared/` を symlink で配置し、
  nvim-config（public）を clone する。

### Ubuntu (system / desktop)

- `install.sh` — entry point for system/desktop (idempotent). Detects Ubuntu
  version via `/etc/os-release` and picks the matching IME framework
  (`ibus` on 22.04, `fcitx5` on 24.04+).
- `bootstrap.sh` — developer toolchain (zsh + Oh My Zsh, nvim+LazyVim, mise,
  pnpm/bun/deno, Claude Code, repo clones, calls `install-claude.sh`)
- `install-claude.sh` — `~/.claude/` 配下に CLAUDE.md / commands / skills /
  settings.json を展開する単体スクリプト。**この repo には `claude/` を同梱して
  いない**ため、`claude/` が無ければ何もせずスキップする（自分用の `claude/` を
  置けば展開される）。
- `apt/packages-ibus.txt`   — IME packages for Ubuntu 22.04
- `apt/packages-fcitx5.txt` — IME packages for Ubuntu 24.04+
- `apt/dev-packages.txt`    — developer CLI packages (bootstrap.sh)
- `system/default-keyboard` — copied to `/etc/default/keyboard` (sudo)
- `fcitx5/profile` — seeded to `~/.config/fcitx5/profile` (JIS layout + mozc;
  fcitx5 のデフォルト profile は `Default Layout=us` で `@` キーが `[` 化するため)
- `gnome/apply.sh` — `gsettings` for the user session (CapsLock→Ctrl のみ;
  ibus 側設定は ibus-setup に任せる)
- `mozc/README.md` — manual steps to migrate the user dictionary
- `enable-sshd.sh` — 旧マシンから rsync を受けるための openssh-server 有効化

## Notes

- 22.04: ibus + ibus-mozc。`gnome/apply.sh` で CapsLock→Ctrl のみ適用、
  Mozc の入力ソース追加は `ibus-setup` か GNOME Region & Language で。
- 24.04+: fcitx5 + fcitx5-mozc。`fcitx5/profile` を install.sh が seed するため
  keyboard-jp / mozc は登録済み。微調整したい場合のみ `fcitx5-configtool`。
- `~/.config/mozc/` is intentionally **not** tracked (contains an encryption
  key and personal learning history).
- `bootstrap.sh` の社内 repo クローン（`repos/crena.txt`）は public repo では
  同梱していないため、その場合は warn を出してスキップする。
