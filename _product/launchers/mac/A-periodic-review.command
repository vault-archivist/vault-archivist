#!/bin/bash
#
# A-periodic-review.command — Mac 版 A-periodic-review ランチャー
# Target: _product/modules/periodic-review/scripts/periodic-review.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== A-periodic-review manual run (Mac) ==="
echo "Running: _product/modules/periodic-review/scripts/periodic-review.sh"
echo ""

bash "$VAULT/_product/modules/periodic-review/scripts/periodic-review.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
