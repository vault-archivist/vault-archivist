#!/bin/bash
#
# periodic-review.sh — Mac/Linux 版 定期レビュー支援バッチ (BL-19/27/35)
#
# Description:
#   月次定期レビュー支援。needs_review 一覧、evolution/feedback パターン抽出、
#   lint-check、Git スナップショット、auto-review/quarantine-review state の
#   統合を実施し、summary.md / details.md を生成する。
#
#   PowerShell 版 periodic-review.ps1 の MVP（核機能）実装。
#
# Options:
#   --month YYYY-MM   対象月
#   --skip-claude     Claude スキップ
#   --skip-lint       lint-check スキップ
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
# Dependencies: bash 3.2+, claude CLI, jq, git
#

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
WIKI_ATOMIC="$VAULT/wiki/atomic"
FEEDBACK_DIR="$VAULT/evolution/feedback"
PATTERNS_DIR="$VAULT/evolution/patterns"
REVIEWS_DIR="$VAULT/evolution/reviews"
LOG_FILE="$VAULT/log.md"
SHARED_DIR="$VAULT/_product/scripts"
LINT_SCRIPT="$SHARED_DIR/lint-check.sh"

# shellcheck source=../../../../_product/scripts/Invoke-ClaudeCli.sh
source "$SHARED_DIR/Invoke-ClaudeCli.sh"
# shellcheck source=../../../../_product/scripts/frontmatter-helpers.sh
source "$SHARED_DIR/frontmatter-helpers.sh"

MONTH=$(date '+%Y-%m')
SKIP_CLAUDE=false
SKIP_LINT=false

while [ $# -gt 0 ]; do
    case "$1" in
        --month) MONTH="$2"; shift 2 ;;
        --skip-claude) SKIP_CLAUDE=true; shift ;;
        --skip-lint) SKIP_LINT=true; shift ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
done

NOW=$(date '+%Y-%m-%d %H:%M')
REVIEW_MONTH_DIR="$REVIEWS_DIR/$MONTH"
SUMMARY_OUT="$REVIEW_MONTH_DIR/summary.md"
DETAILS_OUT="$REVIEW_MONTH_DIR/details.md"
AUTO_STATE="$REVIEW_MONTH_DIR/.auto-review-state.json"
QR_STATE="$REVIEW_MONTH_DIR/.quarantine-review-state.json"
PATTERNS_OUT="$PATTERNS_DIR/${MONTH}_候補.md"

mkdir -p "$REVIEW_MONTH_DIR" "$PATTERNS_DIR"

echo "=== periodic-review.sh (target month: $MONTH) ==="

# ---- Step 1: needs_review listing ----
echo "--- Step 1: needs_review listing ---"
needs_review_count=0
needs_review_table=$(mktemp -t pr_nr.XXXXXX)
{
    printf '| # | Cat | Conf | Created | Title | Path |\n'
    printf '|---|---|---|---|---|---|\n'
} > "$needs_review_table"

idx=0
while IFS= read -r -d '' f; do
    rs=$(get_fm_field "$f" "review_status" 2>/dev/null)
    [ "$rs" = "needs_review" ] || continue
    idx=$((idx + 1))
    title=$(get_fm_field "$f" "title" 2>/dev/null || echo "")
    [ -z "$title" ] && title=$(basename "$f" .md)
    conf=$(get_fm_field "$f" "confidence" 2>/dev/null || echo "")
    created=$(get_fm_field "$f" "created" 2>/dev/null || echo "")
    rel="${f#$VAULT/}"
    cat_dir=$(echo "$rel" | awk -F/ '{print $3}')
    title_esc=$(printf '%s' "$title" | sed 's/|/\\|/g')
    printf '| %d | %s | %s | %s | %s | %s |\n' "$idx" "$cat_dir" "$conf" "$created" "$title_esc" "$rel" >> "$needs_review_table"
done < <(find "$WIKI_ATOMIC" -type f -name '*.md' -print0 2>/dev/null)

needs_review_count=$idx
echo "  needs_review files: $needs_review_count"

# ---- Step 2: feedback pattern extraction (simplified) ----
echo "--- Step 2: feedback pattern extraction ---"
fb_count=0
if [ -d "$FEEDBACK_DIR" ]; then
    fb_count=$(find "$FEEDBACK_DIR" -name "${MONTH}-*.md" -type f 2>/dev/null | wc -l | tr -d ' ')
fi
echo "  feedback files: $fb_count (Mac: pattern matching略式)"

# Write patterns 候補 file (placeholder)
{
    printf '# 定期レビュー — feedback パターン抽出 (%s)\n\n' "$MONTH"
    printf '**生成**: %s (periodic-review.sh 自動生成)\n\n' "$NOW"
    if [ "$fb_count" -eq 0 ]; then
        printf '（今月は 3 回以上繰り返される同パターンが検出されませんでした。）\n'
    else
        printf '## 検出された feedback ファイル (%s)\n\n' "$fb_count"
        find "$FEEDBACK_DIR" -name "${MONTH}-*.md" -type f 2>/dev/null | while read -r fb; do
            printf -- '- %s\n' "$(basename "$fb")"
        done
        printf '\n（Mac: 詳細なパターン抽出は Win 版で実施）\n'
    fi
} > "$PATTERNS_OUT"

# ---- Step 3: lint-check ----
echo "--- Step 3: lint-check ---"
lint_output=""
if [ "$SKIP_LINT" = "true" ]; then
    lint_output="SkipLint モードのため、lint-check.sh はスキップしました。"
    echo "  lint-check: skipped"
elif [ ! -f "$LINT_SCRIPT" ]; then
    lint_output="lint-check.sh not found at $LINT_SCRIPT"
    echo "  lint-check: not found"
else
    lint_output=$(bash "$LINT_SCRIPT" 2>&1 || echo "lint-check failed")
    echo "  lint-check: completed"
fi

# ---- Step 4: git snapshot ----
echo "--- Step 4: git snapshot ---"
git_log=$(cd "$VAULT" && git log --oneline -5 2>&1 || echo "git log failed")
git_status=$(cd "$VAULT" && git status --short 2>&1 || echo "git status failed")

# ---- Step 5: read state sidecars ----
auto_review_exists=false
auto_total=0; auto_appr=0; auto_uns=0; auto_ur=0; auto_skip=0
if [ -f "$AUTO_STATE" ] && command -v jq >/dev/null 2>&1; then
    auto_review_exists=true
    auto_total=$(jq -r '.total // 0' "$AUTO_STATE")
    auto_appr=$(jq -r '.approved_count // 0' "$AUTO_STATE")
    auto_uns=$(jq -r '.unsorted_count // 0' "$AUTO_STATE")
    auto_ur=$(jq -r '.user_review_count // 0' "$AUTO_STATE")
    auto_skip=$(jq -r '.skipped_count // 0' "$AUTO_STATE")
fi

qr_exists=false
qr_total=0; qr_ri=0; qr_sen=0; qr_ur=0; qr_skip=0
if [ -f "$QR_STATE" ] && command -v jq >/dev/null 2>&1; then
    qr_exists=true
    qr_total=$(jq -r '.total // 0' "$QR_STATE")
    qr_ri=$(jq -r '.re_ingest_count // 0' "$QR_STATE")
    qr_sen=$(jq -r '.sensitive_count // 0' "$QR_STATE")
    qr_ur=$(jq -r '.user_review_count // 0' "$QR_STATE")
    qr_skip=$(jq -r '.skipped_count // 0' "$QR_STATE")
fi

# ---- Step 6: build summary.md (user-facing) ----
echo "--- Step 6: build summary.md ---"
{
    printf '# 定期レビュー サマリ — %s\n\n' "$MONTH"
    printf '**生成**: %s (periodic-review.sh 自動生成)\n\n' "$NOW"
    printf -- '---\n'

    # auto-review user_review_required list
    if [ "$auto_review_exists" = "true" ] && [ "$auto_ur" -gt 0 ]; then
        printf '## ユーザー確認待ち一覧\n\n'
        printf '| # | Cat | Title | Reason | Path |\n'
        printf '|---|---|---|---|---|\n'
        jq -r '.user_review_required[] | "| | \(.cat) | \(.title) | \(.reason) | \(.relpath) |"' "$AUTO_STATE" | awk 'BEGIN{i=0} {i++; sub(/^\|/, "| "i); print}'
        printf '\n'
    fi

    # quarantine user_review_required list
    if [ "$qr_exists" = "true" ] && [ "$qr_ur" -gt 0 ]; then
        printf '## quarantine ユーザー確認待ち一覧\n\n'
        printf '| # | Detected | FileName | Reason | Path |\n'
        printf '|---|---|---|---|---|\n'
        jq -r '.user_review_required[] | "| | \(.detected) | \(.filename) | \(.reason) | \(.relpath) |"' "$QR_STATE" | awk 'BEGIN{i=0} {i++; sub(/^\|/, "| "i); print}'
        printf '\n'
    fi

    # execution results
    printf '## 実行結果\n\n'
    printf -- '- needs_review files: %s\n' "$needs_review_count"
    printf -- '- feedback files: %s\n' "$fb_count"
    printf -- '- lint-check: %s\n' "$([ "$SKIP_LINT" = "true" ] && echo "skipped" || echo "completed")"
    printf -- '- git: snapshot captured\n'
    if [ "$auto_review_exists" = "true" ]; then
        printf -- '- auto-review: total %s (approved %s / unsorted %s / user_review %s / skipped %s)\n' \
            "$auto_total" "$auto_appr" "$auto_uns" "$auto_ur" "$auto_skip"
    fi
    if [ "$qr_exists" = "true" ]; then
        printf -- '- quarantine-review (BL-37): total %s (re_ingest %s / sensitive %s / user_review %s / skipped %s)\n' \
            "$qr_total" "$qr_ri" "$qr_sen" "$qr_ur" "$qr_skip"
    fi
    printf '\n## 生成ファイル\n\n'
    printf -- '- details (証跡): `evolution/reviews/%s/details.md`\n' "$MONTH"
    printf -- '- patterns 候補: `evolution/patterns/%s_候補.md`\n' "$MONTH"
    if [ "$auto_review_exists" = "true" ]; then
        printf -- '- auto-review state (JSON): `evolution/reviews/%s/.auto-review-state.json`\n' "$MONTH"
    fi
    if [ "$qr_exists" = "true" ]; then
        printf -- '- quarantine-review state (JSON, BL-37): `evolution/reviews/%s/.quarantine-review-state.json`\n' "$MONTH"
    fi
    printf '\n---\n\n'
    printf '次のアクションは `_instance/modules/periodic-review/定期レビュー手順.md` を参照。\n'
} > "$SUMMARY_OUT"
echo "  Summary: $SUMMARY_OUT"

# ---- Step 7: build details.md (audit trail) ----
echo "--- Step 7: build details.md ---"
{
    printf '# 定期レビュー 詳細（証跡） — %s\n\n' "$MONTH"
    printf '**生成**: %s (periodic-review.sh 自動生成)\n' "$NOW"
    printf '**目的**: 自動処理の全件証跡。\n\n'
    printf -- '---\n'

    if [ "$auto_review_exists" = "true" ]; then
        printf '## auto-review 全件証跡\n\n'
        printf -- '- needs_review 総数: %s\n' "$auto_total"
        printf -- '- 自動承認（approved）: %s\n' "$auto_appr"
        printf -- '- unsorted 隔離: %s\n' "$auto_uns"
        printf -- '- ユーザー確認待ち: %s\n' "$auto_ur"
        printf -- '- 判定スキップ: %s\n\n' "$auto_skip"

        printf '### 自動承認したノート\n\n'
        if [ "$auto_appr" -eq 0 ]; then
            printf '(none)\n\n'
        else
            printf '| # | Cat | Title | Reason | Path |\n|---|---|---|---|---|\n'
            jq -r '.approved[] | "| | \(.cat) | \(.title) | \(.reason) | \(.relpath) |"' "$AUTO_STATE" | awk 'BEGIN{i=0} {i++; sub(/^\|/, "| "i); print}'
            printf '\n'
        fi

        printf '### unsorted 隔離したノート\n\n'
        if [ "$auto_uns" -eq 0 ]; then
            printf '(none)\n\n'
        else
            printf '| # | Cat | Title | Reason | Path |\n|---|---|---|---|---|\n'
            jq -r '.unsorted[] | "| | \(.cat) | \(.title) | \(.reason) | \(.relpath) |"' "$AUTO_STATE" | awk 'BEGIN{i=0} {i++; sub(/^\|/, "| "i); print}'
            printf '\n'
        fi
    fi

    if [ "$qr_exists" = "true" ]; then
        printf '## quarantine-review 全件証跡 (BL-37)\n\n'
        printf -- '- quarantine 総数: %s\n' "$qr_total"
        printf -- '- 再 ingest 推奨: %s\n' "$qr_ri"
        printf -- '- 機密確定: %s\n' "$qr_sen"
        printf -- '- ユーザー確認待ち: %s\n' "$qr_ur"
        printf -- '- スキップ: %s\n\n' "$qr_skip"

        printf '### 再 ingest 推奨ファイル\n\n'
        if [ "$qr_ri" -eq 0 ]; then
            printf '(none)\n\n'
        else
            printf '| # | Detected | FileName | Reason |\n|---|---|---|---|\n'
            jq -r '.re_ingest_recommended[] | "| | \(.detected) | \(.filename) | \(.reason) |"' "$QR_STATE" | awk 'BEGIN{i=0} {i++; sub(/^\|/, "| "i); print}'
            printf '\n'
        fi

        printf '### 機密確定ファイル\n\n'
        if [ "$qr_sen" -eq 0 ]; then
            printf '(none)\n\n'
        else
            printf '| # | Detected | FileName | Reason |\n|---|---|---|---|\n'
            jq -r '.confirmed_sensitive[] | "| | \(.detected) | \(.filename) | \(.reason) |"' "$QR_STATE" | awk 'BEGIN{i=0} {i++; sub(/^\|/, "| "i); print}'
            printf '\n'
        fi
    fi

    printf '## needs_review 一覧 (%s, %s 件)\n\n' "$MONTH" "$needs_review_count"
    cat "$needs_review_table"
    printf '\n'

    printf '## lint-check 出力\n\n'
    printf '```\n%s\n```\n\n' "$lint_output"

    printf '## git log --oneline -5\n\n'
    printf '```\n%s\n```\n\n' "$git_log"

    printf '## git status --short\n\n'
    printf '```\n%s\n```\n' "$git_status"
} > "$DETAILS_OUT"
echo "  Details: $DETAILS_OUT"

rm -f "$needs_review_table"

# ---- log.md append ----
printf '%s | periodic-review | %s 定期レビュー支援バッチ実行 (needs_review: %s, feedback: %s)\n' \
    "$NOW" "$MONTH" "$needs_review_count" "$fb_count" >> "$LOG_FILE"

echo ""
echo "=== periodic-review.sh done ==="
exit 0
