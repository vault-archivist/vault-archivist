#!/bin/bash
#
# detect-and-patch-claudemd.sh — Mac/Linux 版 グローバル CLAUDE.md 検出 + パッチ
#
# Description:
#   ~/.claude/CLAUDE.md に Vault 関連ルールが含まれているか検出し、
#   不足しているなら追記する。PowerShell 版 detect-and-patch-claudemd.ps1 と同等。
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
#

set -u

CLAUDE_MD="$HOME/.claude/CLAUDE.md"
# Vault Path はスクリプト自身の位置から逆算（Vault 名に依存しない）
# 配置: <vault>/_product/scripts/detect-and-patch-claudemd.sh
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT_PATH="$(cd "$SCRIPT_DIR/../.." && pwd)"
MARKER="## 知識基盤: Vault Archivist (LLM-Wiki)"

echo "=== detect-and-patch-claudemd.sh (Mac) ==="

if [ ! -f "$CLAUDE_MD" ]; then
    echo "  $CLAUDE_MD not found. Creating..."
    mkdir -p "$(dirname "$CLAUDE_MD")"
    touch "$CLAUDE_MD"
fi

if grep -qF "$MARKER" "$CLAUDE_MD"; then
    echo "  Vault rules already present in $CLAUDE_MD"
    exit 0
fi

echo "  Vault rules missing, appending..."

cat >> "$CLAUDE_MD" <<EOF

$MARKER

- **Vault Path**: \`$VAULT_PATH\`
- 質問時はまず Vault の \`index.md\` を参照すること
- 詳細ルール: \`$VAULT_PATH/CLAUDE.md\`
- 正式仕様書: \`$VAULT_PATH/_planning/specs/README.md\`

### Vault 作業時の必読ファイル（セッション開始時）

Vault 内で Claude Code セッションを開始したら、以下を必ず参照する:
- 各モジュールの \`_product/modules/{module}/README.md\` — 機能仕様
- \`_product/policies/master-operation-policy.ja.md\` — マスター/サブ運用方針

EOF

echo "  Patched: $CLAUDE_MD"
exit 0
