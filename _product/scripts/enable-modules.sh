#!/bin/bash
#
# enable-modules.sh — Mac/Linux 版 モジュール有効化（採用者向け）
#
# Description:
#   _product/modules/ 配下のモジュールを採用者環境で有効化する。
#   各モジュールの README.md を読み上げ、依存ツールチェックを実施。
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MODULES_DIR="$VAULT/_product/modules"
INSTANCE_MODULES="$VAULT/_instance/modules"

echo "=== enable-modules.sh (Mac) ==="

if [ ! -d "$MODULES_DIR" ]; then
    echo "  $MODULES_DIR not found."
    exit 1
fi

# Check basic deps
echo "--- Dependency check ---"
for tool in claude jq pandoc; do
    if command -v "$tool" >/dev/null 2>&1; then
        echo "  [OK] $tool: $(command -v "$tool")"
    else
        echo "  [MISSING] $tool"
    fi
done

# Enumerate modules
echo ""
echo "--- Available modules ---"
mkdir -p "$INSTANCE_MODULES"
for mod_dir in "$MODULES_DIR"/*/; do
    [ -d "$mod_dir" ] || continue
    mod_name=$(basename "$mod_dir")
    inst_dir="$INSTANCE_MODULES/$mod_name"

    # Skip if not a real module (has scripts/ or templates/ or README)
    if [ ! -d "$mod_dir/scripts" ] && [ ! -d "$mod_dir/templates" ] && [ ! -f "$mod_dir/README.md" ]; then
        continue
    fi

    # Create instance dir if not exists
    if [ ! -d "$inst_dir" ]; then
        mkdir -p "$inst_dir"
        # Copy initial template if exists
        if [ -f "$mod_dir/README.md" ]; then
            echo "  [NEW] $mod_name: created _instance/modules/$mod_name/"
        fi
    else
        echo "  [OK]  $mod_name: already enabled"
    fi
done

echo ""
echo "=== enable-modules.sh done ==="
exit 0
