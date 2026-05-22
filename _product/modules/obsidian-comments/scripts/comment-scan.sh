#!/bin/bash
#
# comment-scan.sh — Mac/Linux 版 Obsidian コメント駆動スキャン (MVP)
#
# Description:
#   wiki/ 配下の `%% @claude:<command> 〜 %%` コメントを検出し、log.md に
#   一覧化する。PowerShell 版 comment-scan.ps1 の MVP 実装。
#
#   コメント形式:
#     %% @claude:update 該当箇所を更新 %%
#     %% @claude:review レビューコメント返却 %%
#     %% @claude:question 質問に回答 %%
#     %% @claude:link 関連リンク提案 %%
#
#   実処理（コマンド実行）は Win 版で対応。Mac 版は検出のみ。
#
# Options:
#   --apply           検出コメントを Claude CLI で実処理（未実装、Win に委譲）
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
WIKI_DIR="$VAULT/wiki"
LOG_FILE="$VAULT/log.md"

APPLY=false
while [ $# -gt 0 ]; do
    case "$1" in
        --apply) APPLY=true; shift ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
done

NOW=$(date '+%Y-%m-%d %H:%M')

echo "=== comment-scan.sh (Mac) ==="
[ "$APPLY" = "true" ] && echo "[NOTE] --apply は Mac では未対応、検出のみ実施"

n_found=0
while IFS= read -r line; do
    [ -n "$line" ] || continue
    n_found=$((n_found + 1))
    echo "  $line"
done < <(grep -rEn '%%[[:space:]]*@claude:[a-z]+' "$WIKI_DIR" --include='*.md' 2>/dev/null | head -200)

echo ""
echo "  comments found: $n_found"

if [ "$n_found" -gt 0 ]; then
    printf '%s | comment-scan | %s @claude:* comments detected (apply: %s)\n' \
        "$NOW" "$n_found" "$APPLY" >> "$LOG_FILE"
fi

echo "=== comment-scan.sh done ==="
exit 0
