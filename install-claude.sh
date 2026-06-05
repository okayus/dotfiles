#!/usr/bin/env bash
# Install the portable parts of ~/.claude from dotfiles/claude/.
#
# この public dotfiles には個人/業務固有の claude 設定は含めていない
# (commands / skills / CLAUDE.md は別の private repo 管理)。
# そのため claude/ ディレクトリが無い場合は何もせずスキップする。
# 自分用の claude/ を置けば、その中身を ~/.claude に展開する。
#
# 既存ファイルは上書きするので、ローカル未push の変更がある時は先に commit すること。
# .credentials.json / history.jsonl / projects/ などランタイム・秘匿は触らない。
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$DOTFILES_DIR/claude"
DEST="$HOME/.claude"

if [ ! -d "$SRC" ]; then
  echo "==> $SRC が無いので ~/.claude config の展開はスキップ"
  exit 0
fi

mkdir -p "$DEST/commands" "$DEST/skills"
cp -f  "$SRC/CLAUDE.md"           "$DEST/"
cp -f  "$SRC/settings.json"       "$DEST/"
# settings.local.json はマシン固有の permissions を持つため移植しない。
cp -rf "$SRC/commands/."          "$DEST/commands/"
cp -rf "$SRC/skills/."            "$DEST/skills/"

echo "==> ~/.claude config installed from $SRC"
