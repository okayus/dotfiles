#!/usr/bin/env bash
set -euo pipefail

# CapsLock -> Ctrl (user-session level; system-wide is /etc/default/keyboard)
gsettings set org.gnome.desktop.input-sources xkb-options "['ctrl:nocaps']"

# NOTE: IME (mozc) の入力ソース登録・ホットキー設定は意図的にここで行わない。
# - ibus:   ibus-mozc を入れると ibus-setup / GNOME Region & Language から設定
# - fcitx5: install.sh が ../fcitx5/profile を ~/.config/fcitx5/profile に seed
#           (JIS layout + mozc)。微調整は fcitx5-configtool。
