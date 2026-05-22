#!/bin/bash
#
# 9-lint.command — Mac 版 9-lint ランチャー
# Target: _product/scripts/lint-check.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== 9-lint manual run (Mac) ==="
echo "Running: _product/scripts/lint-check.sh"
echo ""

bash "$VAULT/_product/scripts/lint-check.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
