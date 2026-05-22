#!/bin/bash
#
# apply-master-mode.sh — このマシン (Mac/Linux) をマスター環境として設定
#
# Description:
#   - _instance/master.json を自デバイスに更新
#   - _product/launchers/mac/*.command を actions/ にコピー
#   - operations-menu-master-mac.{md,ja.md} を actions/operations-menu.{md,ja.md} に配置（英日両方、bilingual switcher リンクを書換）
#
# Author: Vault Archivist Project
# Created: 2026-05-12
#

set -u
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LAUNCHERS_MAC="$VAULT/_product/launchers/mac"
LAUNCHERS_COMMON="$VAULT/_product/launchers/common"
ACTIONS="$VAULT/actions"
INSTANCE="$VAULT/_instance"
MASTER_JSON="$INSTANCE/master.json"

device=$(hostname)
today=$(date '+%Y-%m-%d')
os_name=$(uname -s | tr '[:upper:]' '[:lower:]')

echo "=== apply-master-mode.sh (Mac/Linux) ==="
echo "Device: $device"
echo "VAULT: $VAULT"
echo ""

# 1. master.json 更新
echo "[1/4] Updating _instance/master.json..."
mkdir -p "$INSTANCE"
if command -v jq >/dev/null 2>&1; then
    jq -n \
        --arg device "$device" \
        --arg os "$os_name" \
        --arg path "$VAULT" \
        --arg date "$today" \
        '{master_device: $device, master_os: $os, vault_path: $path, updated_at: $date}' \
        > "$MASTER_JSON"
else
    # Fallback: write JSON manually
    cat > "$MASTER_JSON" <<EOF
{
  "master_device": "$device",
  "master_os": "$os_name",
  "vault_path": "$VAULT",
  "updated_at": "$today"
}
EOF
fi
echo "      master_device: $device"

# 2. actions/ クリア
echo "[2/4] Clearing actions/ launchers..."
mkdir -p "$ACTIONS"
find "$ACTIONS" -maxdepth 1 -type f \( -name '*.bat' -o -name '*.command' -o -name 'operations-menu.md' -o -name 'operations-menu.ja.md' \) -delete 2>/dev/null || true

# 3. Mac .command コピー
echo "[3/4] Copying Mac .command launchers to actions/..."
n=0
for f in "$LAUNCHERS_MAC"/*.command; do
    [ -f "$f" ] || continue
    cp "$f" "$ACTIONS/$(basename "$f")"
    chmod +x "$ACTIONS/$(basename "$f")"
    n=$((n + 1))
done
echo "      copied $n .command files (chmod +x applied)"

# 4. operations-menu-master-mac.{md,ja.md} を配置（英日両方、bilingual switcher リンクを書換）
echo "[4/4] Installing operations-menu-master-mac.{md,ja.md} as actions/operations-menu.{md,ja.md}..."
# 日本語版: bilingual switcher の英語版リンクを actions/ 内ファイル名に書換
sed -e 's|(operations-menu-master-mac\.md)|(operations-menu.md)|g' \
    "$LAUNCHERS_COMMON/operations-menu-master-mac.ja.md" \
    > "$ACTIONS/operations-menu.ja.md"
# 英語版: bilingual switcher の日本語版リンクを actions/ 内ファイル名に書換
sed -e 's|(operations-menu-master-mac\.ja\.md)|(operations-menu.ja.md)|g' \
    "$LAUNCHERS_COMMON/operations-menu-master-mac.md" \
    > "$ACTIONS/operations-menu.md"
echo "      installed: operations-menu.ja.md (Japanese) + operations-menu.md (English)"

echo ""
echo "=== Master mode applied ==="
echo ""
echo "Next: Obsidian で actions/operations-menu.ja.md (日本語) または actions/operations-menu.md (英語) を開いて運用開始"
exit 0
