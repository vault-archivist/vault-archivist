#!/bin/bash
#
# setup-new-device.sh — Mac/Linux 版 新デバイス初期セットアップ
#
# Description:
#   Mac で Vault を新規セットアップする際に必要なディレクトリ作成、
#   実行権限付与、グローバル CLAUDE.md パッチを一括実施。
#   PowerShell 版 setup-new-device.ps1 と同等。
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応、既存最小版を機能拡張で置換)
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo "=== setup-new-device.sh (Mac) ==="
echo "VAULT: $VAULT"

# 1. Create essential dirs
echo ""
echo "[1/5] Creating essential directories..."
for d in raw/inbox raw/archive raw/dialogue raw/.quarantine raw/.quarantine-archive raw/.processed wiki/atomic/analysis wiki/atomic/decisions wiki/atomic/insights wiki/_unsorted wiki/assets wiki/systemic/ai wiki/systemic/project-management wiki/systemic/career-development wiki/systemic/core-skills output evolution/feedback evolution/patterns evolution/promoted evolution/reviews workspace/memos/daily workspace/memos/scratch workspace/files workspace/projects; do
    mkdir -p "$VAULT/$d"
done
echo "      done"

# 2. Init hashes.txt
echo "[2/5] Init raw/.processed/hashes.txt..."
[ -f "$VAULT/raw/.processed/hashes.txt" ] || touch "$VAULT/raw/.processed/hashes.txt"
echo "      done"

# 3. chmod +x for all .sh and .command
echo "[3/5] chmod +x for scripts and launchers..."
find "$VAULT/_product" -type f -name '*.sh' -exec chmod +x {} \; 2>/dev/null
find "$VAULT/actions" -type f \( -name '*.command' -o -name '*.sh' \) -exec chmod +x {} \; 2>/dev/null
[ -f "$VAULT/setup-mac.command" ] && chmod +x "$VAULT/setup-mac.command"
echo "      done"

# 4. ~/Obsidian-Inbox
echo "[4/5] Create ~/Obsidian-Inbox/..."
mkdir -p "$HOME/Obsidian-Inbox"
echo "      done"

# 5. Initialize _instance/ from template
echo "[5/6] Initialize _instance/ from template..."
INSTANCE_INIT="$VAULT/_product/templates/_instance-init"
INSTANCE_DIR="$VAULT/_instance"
if [ ! -d "$INSTANCE_DIR" ]; then
    if [ -d "$INSTANCE_INIT" ]; then
        cp -r "$INSTANCE_INIT/." "$INSTANCE_DIR/"
        echo "      _instance/ initialized from template (6 files、含む atomic-to-systemic/systemic-domains.md)"
    else
        echo "      [WARN] _product/templates/_instance-init/ not found, skipping _instance/ init"
    fi
else
    echo "      _instance/ already exists, skipping init (safe for existing users)"
fi

# 6. Patch global CLAUDE.md
echo "[6/6] Patch global ~/.claude/CLAUDE.md..."
if [ -f "$VAULT/_product/scripts/detect-and-patch-claudemd.sh" ]; then
    bash "$VAULT/_product/scripts/detect-and-patch-claudemd.sh"
else
    echo "      detect-and-patch-claudemd.sh not found, skipping"
fi

echo ""
echo "=== Done ==="
echo ""
echo "Next steps:"
echo "  1. Install dependencies: brew install jq coreutils pandoc shellcheck"
echo "  2. Install claude CLI (see https://docs.claude.com/en/docs/claude-code/setup)"
echo "  3. Authenticate: claude /login"
echo "  4. Test: ~/Obsidian-Top/actions/1-ingest.command"
echo "  5. Read: _onboarding/setup-mac-メイン環境.md for details"
exit 0
