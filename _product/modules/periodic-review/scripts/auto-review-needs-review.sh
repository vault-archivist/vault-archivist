#!/bin/bash
#
# auto-review-needs-review.sh — Mac/Linux 版 needs_review 自動振り分け (BL-19)
#
# Description:
#   wiki/atomic/ の review_status: needs_review ノートを Claude CLI で判定し、
#   approved / unsorted / user_review_required の 3 区分に自動振り分け。
#   PowerShell 版 auto-review-needs-review.ps1 と機能等価。
#
#   Output: evolution/reviews/{Month}/.auto-review-state.json (サイドカー)
#
# Options:
#   --month YYYY-MM   対象月（デフォルト: 当月）
#   --skip-claude     Claude スキップ（sanity check）
#   --whatif          dry-run
#   --batch-size N    Claude バッチサイズ（デフォルト 15）
#   --limit N         処理ファイル数上限
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
# Dependencies: bash 3.2+, claude CLI, jq
#

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
WIKI_ATOMIC="$VAULT/wiki/atomic"
WIKI_UNSORTED="$VAULT/wiki/_unsorted"
REVIEWS_DIR="$VAULT/evolution/reviews"
LOG_FILE="$VAULT/log.md"
SHARED_DIR="$VAULT/_product/scripts"

# shellcheck source=../../../../_product/scripts/Invoke-ClaudeCli.sh
source "$SHARED_DIR/Invoke-ClaudeCli.sh"
# shellcheck source=../../../../_product/scripts/frontmatter-helpers.sh
source "$SHARED_DIR/frontmatter-helpers.sh"

# ---- Options ----
MONTH=$(date '+%Y-%m')
SKIP_CLAUDE=false
WHATIF=false
BATCH_SIZE=15
LIMIT_FILES=0

while [ $# -gt 0 ]; do
    case "$1" in
        --month) MONTH="$2"; shift 2 ;;
        --skip-claude) SKIP_CLAUDE=true; shift ;;
        --whatif) WHATIF=true; shift ;;
        --batch-size) BATCH_SIZE="$2"; shift 2 ;;
        --limit) LIMIT_FILES="$2"; shift 2 ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
done

if ! echo "$MONTH" | grep -qE '^[0-9]{4}-[0-9]{2}$'; then
    echo "Invalid --month: $MONTH" >&2
    exit 2
fi

NOW=$(date '+%Y-%m-%d %H:%M')
TODAY=$(date '+%Y-%m-%d')
REVIEW_MONTH_DIR="$REVIEWS_DIR/$MONTH"
mkdir -p "$REVIEW_MONTH_DIR" "$WIKI_UNSORTED"
STATE_OUT="$REVIEW_MONTH_DIR/.auto-review-state.json"

echo "=== auto-review-needs-review.sh (target month: $MONTH) ==="
[ "$WHATIF" = "true" ] && echo "[DRY-RUN] No files will be moved."

# ---- Step 1: scan ----
echo "--- Step 1: scan wiki/atomic/ for needs_review ---"
candidates=()
while IFS= read -r -d '' f; do
    rs=$(get_fm_field "$f" "review_status" 2>/dev/null)
    [ "$rs" = "needs_review" ] || continue
    candidates+=("$f")
done < <(find "$WIKI_ATOMIC" -type f -name '*.md' -print0)

total=${#candidates[@]}
echo "  needs_review files found: $total"

if [ "$LIMIT_FILES" -gt 0 ] && [ "$total" -gt "$LIMIT_FILES" ]; then
    candidates=("${candidates[@]:0:$LIMIT_FILES}")
    total="$LIMIT_FILES"
fi

if [ "$total" -eq 0 ]; then
    if [ "$WHATIF" = "false" ]; then
        cat > "$STATE_OUT" <<EOF
{
  "month": "$MONTH",
  "generated_at": "$NOW",
  "total": 0,
  "approved_count": 0,
  "unsorted_count": 0,
  "user_review_count": 0,
  "skipped_count": 0,
  "approved": [],
  "unsorted": [],
  "user_review_required": [],
  "skipped": [],
  "message": "no needs_review files"
}
EOF
    fi
    echo "  No needs_review files. Done."
    exit 0
fi

# ---- Step 2: batch classify via Claude ----
echo "--- Step 2: classify via Claude CLI (BatchSize: $BATCH_SIZE) ---"

declare -A DECISION_MAP
declare -A REASON_MAP

sys_prompt='You are a Vault quality analyst. Read each "--- note ---" block and classify into one of: "approved" (specific content with meaningful info, source present, conf>=0.7), "unsorted" (fragmented, unclear, low quality), "user_review_required" (sensitive or ambiguous). Output ONLY a JSON array, one entry per note in order, format: [{"relpath":"<rel>","decision":"approved|unsorted|user_review_required","reason":"<1 line>"}]. No code fence, no preface.'
user_prompt='Classify each note. Output JSON array only.'

if [ "$SKIP_CLAUDE" = "true" ]; then
    echo "  SkipClaude: marking all as skipped"
    for f in "${candidates[@]}"; do
        rel="${f#$VAULT/}"
        DECISION_MAP["$rel"]="skipped"
        REASON_MAP["$rel"]="SkipClaude mode"
    done
else
    # Build batches
    i=0
    batch_num=0
    while [ $i -lt $total ]; do
        batch_num=$((batch_num + 1))
        batch_end=$((i + BATCH_SIZE))
        [ $batch_end -gt $total ] && batch_end=$total
        echo "  Batch $batch_num: $((batch_end - i)) notes..."

        ext_content=$(mktemp -t auto_rev.XXXXXX)
        for ((j=i; j<batch_end; j++)); do
            f="${candidates[$j]}"
            rel="${f#$VAULT/}"
            title=$(get_fm_field "$f" "title" 2>/dev/null || echo "")
            [ -z "$title" ] && title=$(basename "$f" .md)
            cat_dir=$(echo "$rel" | awk -F/ '{print $3}')
            conf=$(get_fm_field "$f" "confidence" 2>/dev/null || echo "")
            src=$(get_fm_field "$f" "source" 2>/dev/null || echo "")
            body_excerpt=$(strip_frontmatter < "$f" | head -c 600)

            {
                printf -- '--- note ---\n'
                printf 'relpath: %s\n' "$rel"
                printf 'title: %s\n' "$title"
                printf 'category: %s\n' "$cat_dir"
                printf 'confidence: %s\n' "$conf"
                printf 'source: %s\n' "$src"
                printf 'body_excerpt:\n%s\n\n' "$body_excerpt"
            } >> "$ext_content"
        done

        resp=$(invoke_claude_cli "$user_prompt" "$sys_prompt" "$(cat "$ext_content")" 240 true)
        rc=$?
        rm -f "$ext_content"

        if [ $rc -ne 0 ] || [ -z "$resp" ]; then
            echo "  Batch $batch_num: no response, skipping"
            for ((j=i; j<batch_end; j++)); do
                rel="${candidates[$j]#$VAULT/}"
                DECISION_MAP["$rel"]="skipped"
                REASON_MAP["$rel"]="claude no response"
            done
            i=$batch_end
            continue
        fi

        json=$(printf '%s' "$resp" | sed -E 's/^```(json)?//; s/```$//' | grep -ozE '\[[\s\S]*\]' | tr -d '\0' | head -1)
        [ -z "$json" ] && json=$(printf '%s' "$resp" | awk '/\[/,/\]/')

        if ! command -v jq >/dev/null 2>&1 || ! printf '%s' "$json" | jq empty >/dev/null 2>&1; then
            echo "  Batch $batch_num: JSON parse failed"
            for ((j=i; j<batch_end; j++)); do
                rel="${candidates[$j]#$VAULT/}"
                DECISION_MAP["$rel"]="skipped"
                REASON_MAP["$rel"]="json parse failed"
            done
            i=$batch_end
            continue
        fi

        # Process each item
        n_items=$(printf '%s' "$json" | jq 'length' 2>/dev/null || echo 0)
        for ((k=0; k<n_items; k++)); do
            entry=$(printf '%s' "$json" | jq -c ".[$k]")
            rel=$(printf '%s' "$entry" | jq -r '.relpath // ""')
            dec=$(printf '%s' "$entry" | jq -r '.decision // ""')
            rsn=$(printf '%s' "$entry" | jq -r '.reason // ""')
            [ -z "$rel" ] && continue
            case "$dec" in
                approved|unsorted|user_review_required)
                    DECISION_MAP["$rel"]="$dec"
                    REASON_MAP["$rel"]="$rsn"
                    ;;
                *)
                    DECISION_MAP["$rel"]="skipped"
                    REASON_MAP["$rel"]="invalid decision: $dec"
                    ;;
            esac
        done

        # Mark any unassigned as skipped
        for ((j=i; j<batch_end; j++)); do
            rel="${candidates[$j]#$VAULT/}"
            if [ -z "${DECISION_MAP[$rel]:-}" ]; then
                DECISION_MAP["$rel"]="skipped"
                REASON_MAP["$rel"]="no entry in response"
            fi
        done
        i=$batch_end
    done
fi

# ---- Step 3: apply decisions ----
echo "--- Step 3: apply decisions ---"
approved_json="[]"
unsorted_json="[]"
user_review_json="[]"
skipped_json="[]"
approved_n=0
unsorted_n=0
user_review_n=0
skipped_n=0

# Build entry-add helper
build_entry() {
    local rel="$1"
    local title="$2"
    local cat="$3"
    local reason="$4"
    jq -nc --arg r "$rel" --arg t "$title" --arg c "$cat" --arg s "$reason" \
        '{relpath:$r,title:$t,cat:$c,reason:$s}'
}

for f in "${candidates[@]}"; do
    rel="${f#$VAULT/}"
    dec="${DECISION_MAP[$rel]:-skipped}"
    rsn="${REASON_MAP[$rel]:-}"
    title=$(get_fm_field "$f" "title" 2>/dev/null || echo "")
    [ -z "$title" ] && title=$(basename "$f" .md)
    cat_dir=$(echo "$rel" | awk -F/ '{print $3}')

    entry=$(build_entry "$rel" "$title" "$cat_dir" "$rsn")

    case "$dec" in
        approved)
            approved_json=$(printf '%s' "$approved_json" | jq -c --argjson e "$entry" '. + [$e]')
            approved_n=$((approved_n + 1))
            if [ "$WHATIF" = "false" ]; then
                set_fm_field "$f" "review_status" "approved"
                set_fm_field "$f" "auto_reviewed_at" "$NOW"
            fi
            ;;
        unsorted)
            unsorted_json=$(printf '%s' "$unsorted_json" | jq -c --argjson e "$entry" '. + [$e]')
            unsorted_n=$((unsorted_n + 1))
            if [ "$WHATIF" = "false" ]; then
                dest="$WIKI_UNSORTED/$(basename "$f")"
                idx=1
                while [ -f "$dest" ]; do
                    dest="$WIKI_UNSORTED/$(basename "$f" .md)_${idx}.md"
                    idx=$((idx + 1))
                done
                mv -f "$f" "$dest"
                rel_dest="${dest#$VAULT/}"
                printf '%s | auto-review | %s -> %s (reason: %s)\n' "$NOW" "$rel" "$rel_dest" "$rsn" >> "$LOG_FILE"
            fi
            ;;
        user_review_required)
            user_review_json=$(printf '%s' "$user_review_json" | jq -c --argjson e "$entry" '. + [$e]')
            user_review_n=$((user_review_n + 1))
            ;;
        *)
            skipped_json=$(printf '%s' "$skipped_json" | jq -c --argjson e "$entry" '. + [$e]')
            skipped_n=$((skipped_n + 1))
            ;;
    esac
done

echo "  approved: $approved_n"
echo "  unsorted: $unsorted_n"
echo "  user_review_required: $user_review_n"
echo "  skipped: $skipped_n"

# ---- Step 4: write JSON sidecar ----
if [ "$WHATIF" = "false" ]; then
    jq -n \
        --arg month "$MONTH" \
        --arg gen "$NOW" \
        --argjson dry "false" \
        --argjson total "$total" \
        --argjson ac "$approved_n" \
        --argjson uc "$unsorted_n" \
        --argjson urc "$user_review_n" \
        --argjson sc "$skipped_n" \
        --argjson approved "$approved_json" \
        --argjson unsorted "$unsorted_json" \
        --argjson user_review "$user_review_json" \
        --argjson skipped "$skipped_json" \
        '{
            month: $month,
            generated_at: $gen,
            dry_run: $dry,
            total: $total,
            approved_count: $ac,
            unsorted_count: $uc,
            user_review_count: $urc,
            skipped_count: $sc,
            approved: $approved,
            unsorted: $unsorted,
            user_review_required: $user_review,
            skipped: $skipped
        }' > "$STATE_OUT"
    echo "  State sidecar: $STATE_OUT"

    printf '%s | auto-review | %s needs_review 自動振り分け実行 (total: %s, approved: %s, unsorted: %s, user_review: %s, skipped: %s)\n' \
        "$NOW" "$MONTH" "$total" "$approved_n" "$unsorted_n" "$user_review_n" "$skipped_n" >> "$LOG_FILE"
fi

echo ""
echo "=== auto-review-needs-review.sh done ==="
exit 0
