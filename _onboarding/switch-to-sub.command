#!/bin/bash
# switch-to-sub.command - このマシン (Mac) をサブ環境に切替
# 配置: _onboarding/switch-to-sub.command (Vault root から見て 1 階層下)
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== switch-to-sub (Mac) ==="
echo "This machine: $(hostname)"
echo ""
echo "This will:"
echo "  1. Remove all launchers (.bat / .command) from actions/"
echo "  2. Install sub version of operations-menu.ja.md"
echo "  3. _instance/master.json is NOT changed"
echo ""
echo "After this, batches cannot be launched from Obsidian on this machine."
echo ""
read -p "Continue? (y/N): " CONFIRM
case "$CONFIRM" in
    y|Y|yes|YES) ;;
    *) echo "Cancelled."; read -p "Press Enter to close..." _; exit 0 ;;
esac

bash "$VAULT_DIR/_product/scripts/apply-sub-mode.sh"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
read -p "Press Enter to close..." _
