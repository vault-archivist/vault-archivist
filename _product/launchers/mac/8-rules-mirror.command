#!/bin/bash
#
# 8-rules-mirror.command — Mac 版 8-rules-mirror ランチャー
# Target: _product/modules/rules-mirror/mac/rules-mirror-pull.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== 8-rules-mirror manual run (Mac) ==="
echo "Running: _product/modules/rules-mirror/mac/rules-mirror-pull.sh"
echo ""

bash "$VAULT/_product/modules/rules-mirror/mac/rules-mirror-pull.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
