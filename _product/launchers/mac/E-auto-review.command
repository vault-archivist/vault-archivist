#!/bin/bash
#
# E-auto-review.command — Mac 版 E-auto-review ランチャー
# Target: _product/modules/periodic-review/scripts/auto-review-needs-review.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== E-auto-review manual run (Mac) ==="
echo "Running: _product/modules/periodic-review/scripts/auto-review-needs-review.sh"
echo ""

bash "$VAULT/_product/modules/periodic-review/scripts/auto-review-needs-review.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
