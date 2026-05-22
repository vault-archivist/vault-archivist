#!/bin/bash
#
# C-gateway.command — Mac/Linux 版 gateway 単独実行ランチャー
#
# Description:
#   Win 版 C-gateway.bat と等価。~/Obsidian-Inbox/ から raw/inbox/ への転送のみ実行。
#   通常運用は 1-ingest.command が自動実行するため、本ランチャーは inbox 経路の
#   動作確認用。
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== C-gateway manual run (Mac) ==="
echo "Running: _product/modules/ingest/scripts/gateway-watch.sh"
echo ""

bash "$VAULT/_product/modules/ingest/scripts/gateway-watch.sh"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
