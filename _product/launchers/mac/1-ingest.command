#!/bin/bash
#
# 1-ingest.command — Mac/Linux 版 ingest 一括実行ランチャー
#
# Description:
#   Win 版 1-ingest.bat と等価。ingest パイプラインを順次実行する。
#
#   Stage 1: gateway-watch.sh  (~/Obsidian-Inbox -> raw/inbox)
#   Stage 2: ingest-batch.sh   (raw/inbox -> wiki/atomic / wiki/assets)
#   Stage 3: image-ocr.sh      (wiki/assets -> wiki/atomic/insights)
#
# Usage:
#   Finder からダブルクリック起動、または ./actions/1-ingest.command
#
# Note: 単独実行用は C-gateway.command / G-image-ocr.command。
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== 1-ingest manual run (Mac) ==="
echo "VAULT: $VAULT"
echo ""

echo "--- Stage 1: gateway-watch (~/Obsidian-Inbox -> raw/inbox) ---"
bash "$VAULT/_product/modules/ingest/scripts/gateway-watch.sh"
RC_GW=$?
echo "Stage 1 exit code: $RC_GW"
echo ""

if [ "$RC_GW" -ne 0 ]; then
    echo "[WARN] gateway-watch exited with $RC_GW. Continuing to ingest anyway."
    echo ""
fi

echo "--- Stage 2: ingest-batch (raw/inbox -> wiki/atomic) ---"
bash "$VAULT/_product/modules/ingest/scripts/ingest-batch.sh" "$@"
RC_INGEST=$?
echo "Stage 2 exit code: $RC_INGEST"
echo ""

if [ "$RC_INGEST" -ne 0 ]; then
    echo "[WARN] ingest-batch exited with $RC_INGEST. Continuing to image-ocr anyway."
    echo ""
fi

echo "--- Stage 3: image-ocr (wiki/assets -> wiki/atomic/insights) ---"
bash "$VAULT/_product/modules/ingest/scripts/image-ocr.sh"
RC_OCR=$?
echo "Stage 3 exit code: $RC_OCR"

echo ""
echo "=== Done (gateway: $RC_GW, ingest: $RC_INGEST, image-ocr: $RC_OCR) ==="
echo ""
echo "Press Enter to close..."
read -r _
