#!/bin/bash
#
# 2-wikilink.command — Mac 版 2-wikilink ランチャー
# Target: _product/modules/wikilink/scripts/wikilink-batch.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== 2-wikilink manual run (Mac) ==="
echo "Running: _product/modules/wikilink/scripts/wikilink-batch.sh"
echo ""

bash "$VAULT/_product/modules/wikilink/scripts/wikilink-batch.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
