#!/bin/bash
# switch-to-master.command - このマシン (Mac) をマスター環境に切替
# 配置: _onboarding/switch-to-master.command (Vault root から見て 1 階層下)
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== switch-to-master (Mac) ==="
echo "This machine: $(hostname)"
echo ""
echo "This will:"
echo "  1. Update _instance/master.json to mark this machine as master"
echo "  2. Copy Mac launchers (.command) to actions/ (with chmod +x)"
echo "  3. Install master version of operations-menu.ja.md"
echo ""
read -p "Continue? (y/N): " CONFIRM
case "$CONFIRM" in
    y|Y|yes|YES) ;;
    *) echo "Cancelled."; read -p "Press Enter to close..." _; exit 0 ;;
esac

bash "$VAULT_DIR/_product/scripts/apply-master-mode.sh"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
read -p "Press Enter to close..." _
