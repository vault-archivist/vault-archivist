#!/bin/bash
#
# apply-sub-mode.sh — このマシン (Mac/Linux) をサブ環境として設定
#
# Description:
#   - actions/*.bat / .command を全削除
#   - operations-menu-sub.{md,ja.md} を actions/operations-menu.{md,ja.md} に配置（英日両方、bilingual switcher リンクを書換）
#   - _instance/master.json は変更しない
#
# Author: Vault Archivist Project
# Created: 2026-05-12
#

set -u
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LAUNCHERS_COMMON="$VAULT/_product/launchers/common"
ACTIONS="$VAULT/actions"

echo "=== apply-sub-mode.sh (Mac/Linux) ==="
echo "VAULT: $VAULT"
echo ""

# 1. actions/ クリア
echo "[1/2] Clearing actions/ launchers..."
mkdir -p "$ACTIONS"
removed=0
for f in "$ACTIONS"/*.bat "$ACTIONS"/*.command; do
    [ -f "$f" ] || continue
    rm -f "$f"
    removed=$((removed + 1))
done
# 既存の operations-menu.{md,ja.md} もクリア（モード切替の冪等性のため）
rm -f "$ACTIONS/operations-menu.ja.md" "$ACTIONS/operations-menu.md" 2>/dev/null || true
echo "      removed $removed launcher files"

# 2. operations-menu-sub.{md,ja.md} を配置（英日両方、bilingual switcher リンクを書換）
echo "[2/2] Installing operations-menu-sub.{md,ja.md} as actions/operations-menu.{md,ja.md}..."
# 日本語版: bilingual switcher の英語版リンクを actions/ 内ファイル名に書換
sed -e 's|(operations-menu-sub\.md)|(operations-menu.md)|g' \
    "$LAUNCHERS_COMMON/operations-menu-sub.ja.md" \
    > "$ACTIONS/operations-menu.ja.md"
# 英語版: bilingual switcher の日本語版リンクを actions/ 内ファイル名に書換
sed -e 's|(operations-menu-sub\.ja\.md)|(operations-menu.ja.md)|g' \
    "$LAUNCHERS_COMMON/operations-menu-sub.md" \
    > "$ACTIONS/operations-menu.md"
echo "      installed: operations-menu.ja.md (Japanese) + operations-menu.md (English)"

echo ""
echo "=== Sub mode applied ==="
echo ""
echo "Note: _instance/master.json は変更されていません。"
echo "      実際のマスターは他デバイス（あるいは未指定）です。"
exit 0
