#!/bin/bash
#
# E2-quarantine-review.command — Mac 版 E2-quarantine-review ランチャー
# Target: _product/modules/quarantine-review/scripts/quarantine-review.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== E2-quarantine-review manual run (Mac) ==="
echo "Running: _product/modules/quarantine-review/scripts/quarantine-review.sh"
echo ""

bash "$VAULT/_product/modules/quarantine-review/scripts/quarantine-review.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
