#!/bin/bash
#
# 7-output.command — Mac 版 7-output ランチャー
# Target: _product/modules/output-mgmt/scripts/output-manage.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== 7-output manual run (Mac) ==="
echo "Running: _product/modules/output-mgmt/scripts/output-manage.sh"
echo ""

bash "$VAULT/_product/modules/output-mgmt/scripts/output-manage.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
