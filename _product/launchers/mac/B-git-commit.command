#!/bin/bash
#
# B-git-commit.command — Mac 版 B-git-commit ランチャー
# Target: _product/scripts/git-daily-commit.sh
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== B-git-commit manual run (Mac) ==="
echo "Running: _product/scripts/git-daily-commit.sh"
echo ""

bash "$VAULT/_product/scripts/git-daily-commit.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
