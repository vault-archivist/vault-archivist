#!/bin/bash
#
# quarantine-review.sh — Mac/Linux 版 quarantine 自動振り分け (BL-37)
#
# Description:
#   raw/.quarantine/ のファイルを Claude CLI で判定し、
#   re_ingest_recommended / confirmed_sensitive / user_review_required の
#   3 区分に自動振り分け。再 ingest は .skip-sensitivity-scan サイドカー付き
#   で raw/inbox/ に戻し、機密確定は raw/.quarantine-archive/{YYYY-MM}/ へ。
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
# Dependencies: bash 3.2+, claude CLI, jq
#

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
QUARANTINE="$VAULT/raw/.quarantine"
QUARANTINE_ARCH="$VAULT/raw/.quarantine-archive"
INBOX="$VAULT/raw/inbox"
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
BATCH_SIZE=10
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

NOW=$(date '+%Y-%m-%d %H:%M')
REVIEW_MONTH_DIR="$REVIEWS_DIR/$MONTH"
mkdir -p "$REVIEW_MONTH_DIR" "$INBOX" "$QUARANTINE"
STATE_OUT="$REVIEW_MONTH_DIR/.quarantine-review-state.json"

echo "=== quarantine-review.sh (target month: $MONTH) ==="
[ "$WHATIF" = "true" ] && echo "[DRY-RUN]"

# ---- Sensitive patterns (mirror of policy) ----
declare -a SP_NAMES
declare -a SP_RX
SP_NAMES=("email" "phone_jp" "credit_card" "my_number" "employee_id")
SP_RX=(
    '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'
    '0[0-9]{1,4}-[0-9]{1,4}-[0-9]{4}'
    '[0-9]{4}[- ]?[0-9]{4}[- ]?[0-9]{4}[- ]?[0-9]{4}'
    '[0-9]{4}[[:space:]]?[0-9]{4}[[:space:]]?[0-9]{4}'
    'EMP-[0-9]{6}'
)

detect_patterns() {
    local file="$1"
    local hits=""
    for i in "${!SP_NAMES[@]}"; do
        if grep -E -q "${SP_RX[$i]}" "$file" 2>/dev/null; then
            [ -z "$hits" ] && hits="${SP_NAMES[$i]}" || hits="${hits},${SP_NAMES[$i]}"
        fi
    done
    printf '%s' "$hits"
}

# ---- Step 1: scan ----
echo "--- Step 1: scan raw/.quarantine/ ---"
candidates=()
if [ -d "$QUARANTINE" ]; then
    while IFS= read -r -d '' f; do
        candidates+=("$f")
    done < <(find "$QUARANTINE" -maxdepth 1 -type f -name '*.md' -print0 2>/dev/null)
fi

total=${#candidates[@]}
echo "  quarantine files: $total"

if [ "$LIMIT_FILES" -gt 0 ] && [ "$total" -gt "$LIMIT_FILES" ]; then
    candidates=("${candidates[@]:0:$LIMIT_FILES}")
    total="$LIMIT_FILES"
fi

if [ "$total" -eq 0 ]; then
    if [ "$WHATIF" = "false" ]; then
        jq -n --arg m "$MONTH" --arg g "$NOW" '{month:$m, generated_at:$g, total:0, re_ingest_count:0, sensitive_count:0, user_review_count:0, skipped_count:0, re_ingest_recommended:[], confirmed_sensitive:[], user_review_required:[], skipped:[], message:"no quarantine files"}' > "$STATE_OUT"
    fi
    echo "  No quarantine files. Done."
    exit 0
fi

# ---- Step 2: classify via Claude ----
echo "--- Step 2: classify via Claude (batch=$BATCH_SIZE) ---"

declare -A DECISION_MAP
declare -A REASON_MAP

sys_prompt='You analyze quarantined files to detect false positives. Classify each "--- file ---" into: "re_ingest_recommended" (public/business content, low sensitivity, false positive), "confirmed_sensitive" (clearly contains personal/internal/confidential), "user_review_required" (ambiguous). Output JSON array only: [{"filename":"<name>","decision":"...","reason":"<1 line>"}]. No code fence.'
user_prompt='Classify each quarantined file. Output JSON array only.'

if [ "$SKIP_CLAUDE" = "true" ]; then
    for f in "${candidates[@]}"; do
        fname=$(basename "$f")
        DECISION_MAP["$fname"]="skipped"
        REASON_MAP["$fname"]="SkipClaude"
    done
else
    i=0
    while [ $i -lt $total ]; do
        bend=$((i + BATCH_SIZE))
        [ $bend -gt $total ] && bend=$total
        echo "  Batch $((i/BATCH_SIZE + 1)): $((bend - i)) files"

        ext=$(mktemp -t q_rev.XXXXXX)
        for ((j=i; j<bend; j++)); do
            f="${candidates[$j]}"
            fname=$(basename "$f")
            rel="${f#$VAULT/}"
            patterns=$(detect_patterns "$f")
            body=$(head -c 600 "$f")
            {
                printf -- '--- file ---\n'
                printf 'filename: %s\n' "$fname"
                printf 'relpath: %s\n' "$rel"
                printf 'detected_patterns: %s\n' "$patterns"
                printf 'body_excerpt:\n%s\n\n' "$body"
            } >> "$ext"
        done

        resp=$(invoke_claude_cli "$user_prompt" "$sys_prompt" "$(cat "$ext")" 240 true)
        rc=$?
        rm -f "$ext"

        if [ $rc -ne 0 ] || [ -z "$resp" ]; then
            for ((j=i; j<bend; j++)); do
                fname=$(basename "${candidates[$j]}")
                DECISION_MAP["$fname"]="skipped"
                REASON_MAP["$fname"]="claude no response"
            done
            i=$bend; continue
        fi

        json=$(printf '%s' "$resp" | sed -E 's/^```(json)?//; s/```$//')
        json=$(printf '%s' "$json" | awk '/\[/,/\]/' | head -c 100000)
        if ! command -v jq >/dev/null 2>&1 || ! printf '%s' "$json" | jq empty >/dev/null 2>&1; then
            for ((j=i; j<bend; j++)); do
                fname=$(basename "${candidates[$j]}")
                DECISION_MAP["$fname"]="skipped"
                REASON_MAP["$fname"]="json parse failed"
            done
            i=$bend; continue
        fi

        n_items=$(printf '%s' "$json" | jq 'length')
        for ((k=0; k<n_items; k++)); do
            entry=$(printf '%s' "$json" | jq -c ".[$k]")
            fn=$(printf '%s' "$entry" | jq -r '.filename // ""')
            dec=$(printf '%s' "$entry" | jq -r '.decision // ""')
            rsn=$(printf '%s' "$entry" | jq -r '.reason // ""')
            [ -z "$fn" ] && continue
            case "$dec" in
                re_ingest_recommended|confirmed_sensitive|user_review_required)
                    DECISION_MAP["$fn"]="$dec"
                    REASON_MAP["$fn"]="$rsn"
                    ;;
                *)
                    DECISION_MAP["$fn"]="skipped"
                    REASON_MAP["$fn"]="invalid decision: $dec"
                    ;;
            esac
        done

        for ((j=i; j<bend; j++)); do
            fn=$(basename "${candidates[$j]}")
            if [ -z "${DECISION_MAP[$fn]:-}" ]; then
                DECISION_MAP["$fn"]="skipped"
                REASON_MAP["$fn"]="no entry in response"
            fi
        done
        i=$bend
    done
fi

# ---- Step 3: apply ----
echo "--- Step 3: apply decisions ---"
arch_dir="$QUARANTINE_ARCH/$MONTH"
re_ingest_json="[]"
sensitive_json="[]"
user_review_json="[]"
skipped_json="[]"
n_ri=0; n_sen=0; n_ur=0; n_sk=0

build_entry() {
    jq -nc --arg fn "$1" --arg rp "$2" --arg dt "$3" --arg rs "$4" \
        '{filename:$fn, relpath:$rp, detected:$dt, reason:$rs}'
}

for f in "${candidates[@]}"; do
    fname=$(basename "$f")
    dec="${DECISION_MAP[$fname]:-skipped}"
    rsn="${REASON_MAP[$fname]:-}"
    rel="${f#$VAULT/}"
    patterns=$(detect_patterns "$f")
    entry=$(build_entry "$fname" "$rel" "$patterns" "$rsn")

    case "$dec" in
        re_ingest_recommended)
            re_ingest_json=$(printf '%s' "$re_ingest_json" | jq -c --argjson e "$entry" '. + [$e]')
            n_ri=$((n_ri + 1))
            if [ "$WHATIF" = "false" ]; then
                dest="$INBOX/$fname"
                idx=1
                while [ -f "$dest" ]; do
                    dest="$INBOX/$(basename "$fname" .md)_reingest_${idx}.md"
                    idx=$((idx + 1))
                done
                mv -f "$f" "$dest"
                printf 'reason: %s\nrestored_at: %s\nfrom: raw/.quarantine/%s\n' "$rsn" "$NOW" "$fname" > "${dest}.skip-sensitivity-scan"
                printf '%s | quarantine-review | re_ingest_recommended: %s -> raw/inbox/ (reason: %s)\n' "$NOW" "$fname" "$rsn" >> "$LOG_FILE"
            fi
            ;;
        confirmed_sensitive)
            sensitive_json=$(printf '%s' "$sensitive_json" | jq -c --argjson e "$entry" '. + [$e]')
            n_sen=$((n_sen + 1))
            if [ "$WHATIF" = "false" ]; then
                mkdir -p "$arch_dir"
                dest="$arch_dir/$fname"
                idx=1
                while [ -f "$dest" ]; do
                    dest="$arch_dir/$(basename "$fname" .md)_${idx}.md"
                    idx=$((idx + 1))
                done
                mv -f "$f" "$dest"
                printf '%s | quarantine-review | confirmed_sensitive: %s -> raw/.quarantine-archive/%s/ (reason: %s)\n' "$NOW" "$fname" "$MONTH" "$rsn" >> "$LOG_FILE"
            fi
            ;;
        user_review_required)
            user_review_json=$(printf '%s' "$user_review_json" | jq -c --argjson e "$entry" '. + [$e]')
            n_ur=$((n_ur + 1))
            ;;
        *)
            skipped_json=$(printf '%s' "$skipped_json" | jq -c --argjson e "$entry" '. + [$e]')
            n_sk=$((n_sk + 1))
            ;;
    esac
done

echo "  re_ingest: $n_ri / sensitive: $n_sen / user_review: $n_ur / skipped: $n_sk"

# ---- Step 4: sidecar ----
if [ "$WHATIF" = "false" ]; then
    jq -n \
        --arg month "$MONTH" \
        --arg gen "$NOW" \
        --argjson dry false \
        --argjson total "$total" \
        --argjson ri "$n_ri" --argjson sen "$n_sen" --argjson ur "$n_ur" --argjson sk "$n_sk" \
        --argjson rij "$re_ingest_json" \
        --argjson senj "$sensitive_json" \
        --argjson urj "$user_review_json" \
        --argjson skj "$skipped_json" \
        '{
            month: $month,
            generated_at: $gen,
            dry_run: $dry,
            total: $total,
            re_ingest_count: $ri,
            sensitive_count: $sen,
            user_review_count: $ur,
            skipped_count: $sk,
            re_ingest_recommended: $rij,
            confirmed_sensitive: $senj,
            user_review_required: $urj,
            skipped: $skj
        }' > "$STATE_OUT"
    echo "  State sidecar: $STATE_OUT"

    printf '%s | quarantine-review | %s 自動振り分け実行 (total: %s, re_ingest: %s, sensitive: %s, user_review: %s, skipped: %s)\n' \
        "$NOW" "$MONTH" "$total" "$n_ri" "$n_sen" "$n_ur" "$n_sk" >> "$LOG_FILE"
fi

echo ""
echo "=== quarantine-review.sh done ==="
exit 0
