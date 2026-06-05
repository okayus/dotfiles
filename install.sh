#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ---------- Detect Ubuntu version -> pick IME framework ----------
# 22.04 以前: ibus (ibus-mozc)
# 24.04 以降: fcitx5 (fcitx5-mozc)  # デスクトップ既定が切り替わったため
if [ -r /etc/os-release ]; then
  . /etc/os-release
else
  echo "ERROR: /etc/os-release not readable" >&2; exit 1
fi
UBUNTU_MAJOR=${VERSION_ID%%.*}

if [ "${ID:-}" != "ubuntu" ]; then
  echo "WARN: Non-Ubuntu distro ($ID). Defaulting IME=fcitx5."
  IME=fcitx5
elif [ "${UBUNTU_MAJOR:-0}" -ge 24 ]; then
  IME=fcitx5
else
  IME=ibus
fi

PACKAGES_FILE="$DOTFILES_DIR/apt/packages-$IME.txt"
[ -f "$PACKAGES_FILE" ] || { echo "ERROR: $PACKAGES_FILE not found" >&2; exit 1; }

echo "==> Ubuntu ${VERSION_ID:-?} -> IME=$IME"

# ---------- apt パッケージ ----------
echo "==> apt update + install packages"
sudo apt update
xargs -a "$PACKAGES_FILE" sudo apt install -y

# ---------- /etc/default/keyboard (system-wide) ----------
echo "==> Apply /etc/default/keyboard (CapsLock -> Ctrl, JP layout)"
sudo install -m 0644 "$DOTFILES_DIR/system/default-keyboard" /etc/default/keyboard
sudo dpkg-reconfigure -f noninteractive keyboard-configuration
sudo udevadm trigger --subsystem-match=input --action=change

# ---------- 入力フレームワーク切り替え ----------
echo "==> Set input method framework to $IME"
im-config -n "$IME"

# ---------- fcitx5 profile (JIS layout + mozc) ----------
# fcitx5 は終了時に in-memory 設定を profile に書き戻すため、走行中に書き換えても
# 上書きされてしまう。停止 → 配置の順で行う。次回ログイン時に新 profile で起動する。
if [ "$IME" = fcitx5 ]; then
  echo "==> Seed ~/.config/fcitx5/profile"
  pkill -x fcitx5 2>/dev/null || true
  mkdir -p "$HOME/.config/fcitx5"
  install -m 0644 "$DOTFILES_DIR/fcitx5/profile" "$HOME/.config/fcitx5/profile"
fi

# ---------- GNOME ユーザ設定 (CapsLock のみ) ----------
echo "==> Apply GNOME user settings"
"$DOTFILES_DIR/gnome/apply.sh"

if [ "$IME" = fcitx5 ]; then
  IME_NEXT_STEP="Ctrl+Space toggles Mozc on/off (keyboard-jp + mozc preseeded in profile)"
else
  IME_NEXT_STEP="Ctrl+Space toggles Mozc on/off (preconfigured via gsettings)"
fi

cat <<EOF

Done. Log out and log back in (or reboot) to fully apply.

Verify:
  - CapsLock behaves as Ctrl
  - $IME-mozc available
  - ${IME_NEXT_STEP}
  - Dictionary tool: /usr/lib/mozc/mozc_tool --mode=dictionary_tool

For migrating the user dictionary from the old machine, see mozc/README.md.
EOF
