#!/usr/bin/env bash
# 旧マシンから rsync を受け取れるように SSH サーバを有効化する。
# 新マシンで一度だけ実行: ~/dotfiles/enable-sshd.sh
set -euo pipefail

echo "==> apt update & install openssh-server"
sudo apt update
sudo apt install -y openssh-server

echo "==> enable & start ssh"
sudo systemctl enable --now ssh

if command -v ufw >/dev/null 2>&1 && sudo ufw status | grep -q "Status: active"; then
  echo "==> ufw is active -> allow ssh"
  sudo ufw allow ssh
fi

echo ""
echo "==> SSH ready. このマシンの IP:"
ip -4 addr show scope global | awk '/inet / {print "  " $2}' | cut -d/ -f1
echo ""
echo "上記 IP を旧マシン側に伝える -> 旧マシンで ssh-copy-id okayu@<IP>"
