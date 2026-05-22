#!/bin/bash
#
# 3-atomic-to-systemic.command — Mac 版 3-atomic-to-systemic ランチャー
# Target: _product/modules/atomic-to-systemic/scripts/atomic-to-systemic-batch.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== 3-atomic-to-systemic manual run (Mac) ==="
echo "Running: _product/modules/atomic-to-systemic/scripts/atomic-to-systemic-batch.sh"
echo ""

bash "$VAULT/_product/modules/atomic-to-systemic/scripts/atomic-to-systemic-batch.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
