#!/bin/bash
#
# 5-comment-scan.command — Mac 版 5-comment-scan ランチャー
# Target: _product/modules/obsidian-comments/scripts/comment-scan.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== 5-comment-scan manual run (Mac) ==="
echo "Running: _product/modules/obsidian-comments/scripts/comment-scan.sh"
echo ""

bash "$VAULT/_product/modules/obsidian-comments/scripts/comment-scan.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
