#!/bin/bash
#
# 3a-atomic-to-systemic-synthesize.command — Mac 版 章本文 AI 統合執筆ランチャー
# Target: _product/modules/atomic-to-systemic/scripts/atomic-to-systemic-synthesize.sh
#
# Prerequisite:
#   先に 3-atomic-to-systemic を実行し、wiki/systemic/{domain}/.proposals/_assignment.json を生成しておくこと。
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== 3a-atomic-to-systemic-synthesize manual run (Mac) ==="
echo "Running: _product/modules/atomic-to-systemic/scripts/atomic-to-systemic-synthesize.sh"
echo ""

bash "$VAULT/_product/modules/atomic-to-systemic/scripts/atomic-to-systemic-synthesize.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
