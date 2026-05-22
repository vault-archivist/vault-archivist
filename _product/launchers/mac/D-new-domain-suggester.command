#!/bin/bash
#
# D-new-domain-suggester.command — Mac 版 D-new-domain-suggester ランチャー
# Target: _product/modules/atomic-to-systemic/scripts/new-domain-suggester.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== D-new-domain-suggester manual run (Mac) ==="
echo "Running: _product/modules/atomic-to-systemic/scripts/new-domain-suggester.sh"
echo ""

bash "$VAULT/_product/modules/atomic-to-systemic/scripts/new-domain-suggester.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
