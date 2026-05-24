#!/bin/bash
#
# D-new-domain-suggester-adopt.command — Mac 版 D-new-domain-suggester (Adopt モード) ランチャー
# Target: _product/modules/atomic-to-systemic/scripts/new-domain-suggester.sh --adopt
#
# 提案ファイル `evolution/patterns/{YYYY-MM}_新ドメイン提案.md` 内で
# 「採用: true」に編集された候補のみを `_instance/.../systemic-domains.md` に追記し、
# `wiki/systemic/{newdomain}/_MOC.md` 雛形を作成します。
#
# 前提: 先に D-new-domain-suggester.command (提案モード) を実行し、提案ファイルを
# Obsidian で編集して採用候補に「採用: true」を設定しておくこと。
#
set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== D-new-domain-suggester (Adopt mode) manual run (Mac) ==="
echo "Running: _product/modules/atomic-to-systemic/scripts/new-domain-suggester.sh --adopt"
echo ""

bash "$VAULT/_product/modules/atomic-to-systemic/scripts/new-domain-suggester.sh" --adopt "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
