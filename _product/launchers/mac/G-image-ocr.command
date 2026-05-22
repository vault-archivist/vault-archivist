#!/bin/bash
#
# G-image-ocr.command — Mac 版 画像 OCR / Vision ランチャー (BL-8)
#
# Usage examples:
#   ./G-image-ocr.command                  # process all unprocessed images
#   ./G-image-ocr.command --whatif         # dry-run
#   ./G-image-ocr.command --month 2026-04  # specific month
#   ./G-image-ocr.command --limit 3        # max 3 images
#   ./G-image-ocr.command --force          # reprocess existing
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== G-image-ocr manual run (Mac) ==="
echo "Running: _product/modules/ingest/scripts/image-ocr.sh"
echo ""

bash "$VAULT/_product/modules/ingest/scripts/image-ocr.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
