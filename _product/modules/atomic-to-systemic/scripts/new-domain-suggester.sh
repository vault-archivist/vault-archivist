#!/bin/bash
#
# new-domain-suggester.sh — Mac 版 新ドメイン候補抽出 + 採用バッチ (v6.0 仕様準拠)
#
# Description:
#   atomic-to-systemic-batch.sh が信頼度 < 0.8 で集約した evolution/patterns/
#   {YYYY-MM}_新ドメイン候補.md を入力に、Claude CLI で新ドメイン候補を提案する
#   (提案モード)。提案ファイルは {YYYY-MM}_新ドメイン提案.md として出力。
#
#   採用モード (--adopt): ユーザーが提案ファイルで「採用: false」を「採用: true」
#   に編集した候補のみを自動採用:
#     - _instance/modules/atomic-to-systemic/systemic-domains.md に新ドメイン
#       セクションを追記 (Markdown 形式)
#     - wiki/systemic/{newdomain}/ フォルダ作成
#     - wiki/systemic/{newdomain}/_MOC.md 雛形作成
#     - 提案ファイルを _新ドメイン採用済_{YYYY-MM-DD}.md にリネーム
#
#   Win 版 new-domain-suggester.ps1 と機能等価 (v6.0 仕様準拠)。
#   bash 3.2 互換 (macOS デフォルト)、jq + claude CLI 依存のみ。
#
# Options:
#   --dry-run         提案/採用ファイル書込なし、stdout のみ
#   --month YYYY-MM   対象月 (default: 現在月)
#   --adopt           採用モード (提案ファイル内 "採用: true" 候補を採用)
#
# Author: Vault Archivist project
# Created: 2026-05-12 (BL-9 Mac 対応 MVP)
# Updated: 2026-05-17 (v6.0 仕様準拠: 提案モード本格実装 + --adopt モード)
# Dependencies: bash 3.2+, jq, claude CLI in PATH
#

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
WIKI_SYSTEMIC="$VAULT/wiki/systemic"
LOG_FILE="$VAULT/log.md"
SHARED_DIR="$VAULT/_product/scripts"
PROMPTS_FILE="$VAULT/_product/modules/atomic-to-systemic/prompts/new-domain-prompts.txt"
MSG_FILE="$VAULT/_product/modules/atomic-to-systemic/messages/new-domain-messages.txt"
DOMAINS_FILE="$VAULT/_instance/modules/atomic-to-systemic/systemic-domains.md"
EVO_PATTERNS="$VAULT/evolution/patterns"

# v6.0 仕様準拠の信頼度閾値 (提案出力に含める候補)
CONF_THRESHOLD="0.7"

# shellcheck source=../../../../_product/scripts/Invoke-ClaudeCli.sh
source "$SHARED_DIR/Invoke-ClaudeCli.sh"

# jq check
if ! command -v jq >/dev/null 2>&1; then
    echo "ERROR: jq is required. Install via 'brew install jq'." >&2
    exit 2
fi

# --- Parameter parsing ---
DRY_RUN=false
MONTH=$(date '+%Y-%m')
ADOPT=false

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run)    DRY_RUN=true; shift ;;
        --month)      MONTH="$2"; shift 2 ;;
        --adopt)      ADOPT=true; shift ;;
        --skip-claude) shift ;;  # legacy no-op
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
done

NOW=$(date '+%Y-%m-%d %H:%M')
TODAY=$(date '+%Y-%m-%d')

if [ "$ADOPT" = "true" ]; then
    echo "=== new-domain-suggester.sh (Mode: ADOPT, Month: $MONTH, DryRun: $DRY_RUN) ==="
else
    echo "=== new-domain-suggester.sh (Mode: PROPOSE, Month: $MONTH, DryRun: $DRY_RUN) ==="
fi
echo ""

# --- Load prompts dictionary (B-method, @@<key> sections) ---
get_prompt() {
    local key="$1"
    awk -v k="@@$key" '
        $0 == k { capture=1; next }
        /^@@/ && capture { exit }
        capture { print }
    ' "$PROMPTS_FILE"
}

# --- Get a message by id from messages file (msg:<id>:<text>) ---
get_msg() {
    local id="$1"
    awk -F':' -v i="$id" '
        $0 ~ /^[[:space:]]*#/ { next }
        $1 == "msg" && $2 == i {
            n = index($0, ":")
            rest = substr($0, n + 1)
            m = index(rest, ":")
            print substr(rest, m + 1)
            exit
        }
    ' "$MSG_FILE"
}

if [ ! -f "$PROMPTS_FILE" ]; then
    echo "ERROR: Prompts file not found: $PROMPTS_FILE" >&2
    exit 1
fi

OUT_TITLE_SUFFIX=$(get_prompt "out_title_suffix")
CANDIDATE_HEADING=$(get_msg "newdomain/heading")
if [ -z "$CANDIDATE_HEADING" ]; then CANDIDATE_HEADING="新ドメイン候補"; fi
if [ -z "$OUT_TITLE_SUFFIX" ]; then OUT_TITLE_SUFFIX="新ドメイン提案"; fi

INPUT_FILE="$EVO_PATTERNS/${MONTH}_${CANDIDATE_HEADING}.md"
OUTPUT_FILE="$EVO_PATTERNS/${MONTH}_${OUT_TITLE_SUFFIX}.md"

# ============================================================================
# ADOPT MODE
# ============================================================================
if [ "$ADOPT" = "true" ]; then
    echo "Proposal file: $OUTPUT_FILE"
    echo ""

    if [ ! -f "$OUTPUT_FILE" ]; then
        msg_no=$(get_prompt "msg_no_proposal_file")
        echo "WARNING: $msg_no $OUTPUT_FILE" >&2
        exit 1
    fi

    # --- Parse proposal file into temp TSV ---
    # Each line: name<TAB>label<TAB>confidence<TAB>rationale<TAB>keywords<TAB>exclude_keywords<TAB>adopt<TAB>chapters_json
    # chapters_json is a JSON array string: [{"num":"01","name":"...","keywords":["..."]}]
    PARSED_TSV=$(mktemp)
    trap 'rm -f "$PARSED_TSV"' EXIT

    awk '
        function flush() {
            if (name != "") {
                # Encode chapters as JSON
                chJson = "["
                for (i = 1; i <= nch; i++) {
                    if (i > 1) chJson = chJson ","
                    # build keywords json array
                    kwArr = chKws[i]
                    nkw = split(kwArr, kws, /,[[:space:]]*/)
                    kwJson = "["
                    for (k = 1; k <= nkw; k++) {
                        kw = kws[k]
                        gsub(/^[[:space:]]+|[[:space:]]+$/, "", kw)
                        if (length(kw) > 0) {
                            if (kwJson != "[") kwJson = kwJson ","
                            gsub(/"/, "\\\"", kw)
                            kwJson = kwJson "\"" kw "\""
                        }
                    }
                    kwJson = kwJson "]"
                    chName = chNames[i]
                    gsub(/"/, "\\\"", chName)
                    chJson = chJson "{\"num\":\"" chNums[i] "\",\"name\":\"" chName "\",\"keywords\":" kwJson "}"
                }
                chJson = chJson "]"
                printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", name, label, confidence, rationale, keywords, exclude_keywords, adopt, chJson
            }
            name = ""; label = ""; confidence = "0.0"; rationale = ""
            keywords = ""; exclude_keywords = ""; adopt = "false"
            nch = 0
            in_chapter_table = 0
        }
        BEGIN {
            name = ""; label = ""; confidence = "0.0"; rationale = ""
            keywords = ""; exclude_keywords = ""; adopt = "false"
            nch = 0; in_chapter_table = 0
        }
        /^###[[:space:]]*ドメイン名:[[:space:]]*/ {
            flush()
            line = $0
            sub(/^###[[:space:]]*ドメイン名:[[:space:]]*/, "", line)
            sub(/[[:space:]]*$/, "", line)
            name = line
            next
        }
        name == "" { next }
        /^-[[:space:]]*\*\*採用\*\*:[[:space:]]*/ {
            v = $0
            sub(/^-[[:space:]]*\*\*採用\*\*:[[:space:]]*/, "", v)
            sub(/[[:space:]]*$/, "", v)
            adopt = tolower(v)
            next
        }
        /^-[[:space:]]*\*\*日本語ラベル\*\*:[[:space:]]*/ {
            v = $0
            sub(/^-[[:space:]]*\*\*日本語ラベル\*\*:[[:space:]]*/, "", v)
            sub(/[[:space:]]*$/, "", v)
            label = v
            next
        }
        /^-[[:space:]]*\*\*信頼度\*\*:[[:space:]]*/ {
            v = $0
            sub(/^-[[:space:]]*\*\*信頼度\*\*:[[:space:]]*/, "", v)
            sub(/[[:space:]]*$/, "", v)
            confidence = v
            next
        }
        /^-[[:space:]]*\*\*根拠\*\*:[[:space:]]*/ {
            v = $0
            sub(/^-[[:space:]]*\*\*根拠\*\*:[[:space:]]*/, "", v)
            sub(/[[:space:]]*$/, "", v)
            rationale = v
            next
        }
        /^-[[:space:]]*\*\*分類キーワード\*\*:[[:space:]]*/ {
            v = $0
            sub(/^-[[:space:]]*\*\*分類キーワード\*\*:[[:space:]]*/, "", v)
            sub(/[[:space:]]*$/, "", v)
            keywords = v
            next
        }
        /^-[[:space:]]*\*\*除外キーワード\*\*:[[:space:]]*/ {
            v = $0
            sub(/^-[[:space:]]*\*\*除外キーワード\*\*:[[:space:]]*/, "", v)
            sub(/[[:space:]]*$/, "", v)
            exclude_keywords = v
            next
        }
        /^####[[:space:]]*章構成/ { in_chapter_table = 1; next }
        /^---[[:space:]]*$/ || /^##[[:space:]]/ || /^###[[:space:]]/ { in_chapter_table = 0 }
        in_chapter_table && /^\|[[:space:]]*[0-9]+[[:space:]]*\|/ {
            line = $0
            n = split(line, cols, "|")
            num = cols[2]; gsub(/^[[:space:]]+|[[:space:]]+$/, "", num)
            cname = cols[3]; gsub(/^[[:space:]]+|[[:space:]]+$/, "", cname)
            ckws = cols[4]; gsub(/^[[:space:]]+|[[:space:]]+$/, "", ckws)
            nch++
            chNums[nch] = num
            chNames[nch] = cname
            chKws[nch] = ckws
        }
        END { flush() }
    ' "$OUTPUT_FILE" > "$PARSED_TSV"

    n_cands=$(wc -l < "$PARSED_TSV" | tr -d ' ')
    n_adopt=$(awk -F'\t' '$7 == "true"' "$PARSED_TSV" | wc -l | tr -d ' ')
    echo "Parsed candidates: $n_cands (adopt=true: $n_adopt)"
    echo ""

    if [ "$n_adopt" -eq 0 ]; then
        msg_no_adopt=$(get_prompt "msg_no_adoptable")
        echo "WARNING: $msg_no_adopt $OUTPUT_FILE" >&2
        exit 0
    fi

    msg_adopting=$(get_prompt "msg_adopting")
    msg_done=$(get_prompt "msg_adopt_done")
    msg_skip=$(get_prompt "msg_adopt_skip_existing")

    adopted=0; skipped=0

    # Process each adopt: true candidate
    while IFS=$'\t' read -r d_name d_label d_conf d_rationale d_kws d_exckws d_adopt d_chapters_json; do
        [ "$d_adopt" != "true" ] && continue

        # collision check: is "## ドメイン: <name>" already in DOMAINS_FILE?
        if [ -f "$DOMAINS_FILE" ] && grep -qE "^##[[:space:]]*ドメイン:[[:space:]]*${d_name}[[:space:]]*$" "$DOMAINS_FILE"; then
            echo "$msg_skip $d_name"
            skipped=$((skipped + 1))
            continue
        fi

        n_chapters=$(echo "$d_chapters_json" | jq 'length' 2>/dev/null || echo 0)
        n_kws=$(echo "$d_kws" | awk -F',' '{print NF}')
        echo "$msg_adopting $d_name  (chapters=$n_chapters, keywords=$n_kws)"

        if [ "$DRY_RUN" = "true" ]; then
            echo "  (dry-run) would adopt: $d_name -> systemic-domains.md + wiki/systemic/$d_name/_MOC.md"
            adopted=$((adopted + 1))
            continue
        fi

        # Append new domain section to systemic-domains.md
        mkdir -p "$(dirname "$DOMAINS_FILE")"
        {
            echo ""
            echo "---"
            echo ""
            echo "## ドメイン: $d_name"
            echo ""
            echo "- **分類キーワード**: $d_kws"
            echo "- **除外キーワード**: $d_exckws"
            echo ""
            echo "### 章構成"
            echo ""
            echo "| NN | 章名 | キーワード |"
            echo "|---|---|---|"
            echo "$d_chapters_json" | jq -r '.[] | "| \(.num) | \(.name) | \(.keywords | join(", ")) |"'
        } >> "$DOMAINS_FILE"

        # Create wiki/systemic/{name}/ folder + _MOC.md
        domain_dir="$WIKI_SYSTEMIC/$d_name"
        mkdir -p "$domain_dir"
        moc_path="$domain_dir/_MOC.md"
        if [ ! -f "$moc_path" ]; then
            {
                echo "---"
                echo "title: \"$d_name - Map of Content\""
                echo "type: moc"
                echo "domain: $d_name"
                echo "created: $TODAY"
                echo "generator: new-domain-suggester --adopt"
                echo "tags: [systemic, $d_name, moc]"
                echo "---"
                echo ""
                echo "# $d_name - Map of Content"
                echo ""
                if [ -n "$d_label" ]; then echo "**$d_label**"; fi
                if [ -n "$d_rationale" ]; then
                    echo ""
                    echo "> $d_rationale"
                fi
                echo ""
                echo "$d_chapters_json" | jq -r '.[] | "## \(.num) \(.name)\n\n(次回 `atomic-to-systemic-batch` 実行時に章にアサインされた atomic が自動的にここへリンクされる)\n"'
            } > "$moc_path"
        fi

        echo "  $msg_done $d_name"
        adopted=$((adopted + 1))
    done < "$PARSED_TSV"

    echo ""
    msg_summary=$(get_prompt "msg_adopt_summary")
    echo "$msg_summary" | sed "s|{adopted}|$adopted|g" | sed "s|{skipped}|$skipped|g"

    # Rename proposal file (only if at least one adopted and not dry-run)
    if [ "$DRY_RUN" = "false" ] && [ "$adopted" -gt 0 ]; then
        new_name="${MONTH}_新ドメイン採用済_${TODAY}.md"
        new_path="$EVO_PATTERNS/$new_name"
        mv "$OUTPUT_FILE" "$new_path"
        echo ""
        msg_renamed=$(get_prompt "msg_renamed_to")
        echo "$msg_renamed $new_path"

        # log.md append
        printf '%s | new-domain-suggester | adopted: month=%s adopted=%s skipped=%s\n' \
            "$NOW" "$MONTH" "$adopted" "$skipped" >> "$LOG_FILE"
    fi

    echo ""
    echo "=== adopt done ==="
    exit 0
fi

# ============================================================================
# PROPOSE MODE (default)
# ============================================================================

echo "Input : $INPUT_FILE"
echo "Output: $OUTPUT_FILE"
echo ""

if [ ! -f "$INPUT_FILE" ]; then
    msg_no_in=$(get_prompt "msg_no_input")
    echo "WARNING: $msg_no_in" >&2
    echo "missing: $INPUT_FILE" >&2
    exit 1
fi

# --- Parse "### [[stem]]" sections from input file ---
# Each section has: title, sub, domains, tags, reason
# Output TSV: stem<TAB>title<TAB>sub<TAB>domains<TAB>tags<TAB>reason
ITEMS_TSV=$(mktemp)
trap 'rm -f "$PARSED_TSV" "$ITEMS_TSV"' EXIT

awk '
    function flush() {
        if (stem != "") {
            printf "%s\t%s\t%s\t%s\t%s\t%s\n", stem, title, sub_, domains, tags, reason
        }
        stem = ""; title = ""; sub_ = ""; domains = ""; tags = ""; reason = ""
    }
    BEGIN { stem=""; title=""; sub_=""; domains=""; tags=""; reason="" }
    /^###[[:space:]]+\[\[/ {
        flush()
        line = $0
        sub(/^###[[:space:]]+\[\[/, "", line)
        n = index(line, "]]")
        if (n > 0) stem = substr(line, 1, n - 1)
        next
    }
    /^-[[:space:]]*title:[[:space:]]*/ {
        v = $0; sub(/^-[[:space:]]*title:[[:space:]]*/, "", v); sub(/[[:space:]]*$/, "", v)
        title = v
        next
    }
    /^-[[:space:]]*sub:[[:space:]]*/ {
        v = $0; sub(/^-[[:space:]]*sub:[[:space:]]*/, "", v); sub(/[[:space:]]*$/, "", v)
        sub_ = v
        next
    }
    /^-[[:space:]]*domains:[[:space:]]*/ {
        v = $0; sub(/^-[[:space:]]*domains:[[:space:]]*/, "", v); sub(/[[:space:]]*$/, "", v)
        domains = v
        next
    }
    /^-[[:space:]]*tags:[[:space:]]*/ {
        v = $0; sub(/^-[[:space:]]*tags:[[:space:]]*/, "", v); sub(/[[:space:]]*$/, "", v)
        tags = v
        next
    }
    /^-[[:space:]]*reason:[[:space:]]*/ {
        v = $0; sub(/^-[[:space:]]*reason:[[:space:]]*/, "", v); sub(/[[:space:]]*$/, "", v)
        reason = v
        next
    }
    /^##[[:space:]]/ {
        # Next ## section starts (tag freq table, etc.) — stop parsing
        flush()
        # set a flag to stop
        stop = 1
    }
    stop == 1 { next }
    END { flush() }
' "$INPUT_FILE" > "$ITEMS_TSV"

n_items=$(awk 'NF>0' "$ITEMS_TSV" | wc -l | tr -d ' ')
echo "Unsorted atomics parsed: $n_items"

if [ "$n_items" -eq 0 ]; then
    msg_nu=$(get_prompt "msg_no_unsorted")
    echo "$msg_nu"
    exit 0
fi

# Build Claude payload (YAML-like list)
PAYLOAD=$(mktemp)
trap 'rm -f "$PARSED_TSV" "$ITEMS_TSV" "$PAYLOAD"' EXIT
awk -F'\t' 'NF>0 {
    printf "- title: %s\n  stem: %s\n  sub: %s\n  tags: %s\n\n", $2, $1, $3, $5
}' "$ITEMS_TSV" > "$PAYLOAD"

SYS_PROMPT=$(get_prompt "system_prompt")
USER_PROMPT=$(get_prompt "user_prompt")

echo ""
echo "Invoking Claude CLI..."
RESP=$(invoke_claude_cli "$USER_PROMPT" "$SYS_PROMPT" "$(cat "$PAYLOAD")" 180 true)
RC=$?

if [ "$RC" -ne 0 ] || [ -z "$RESP" ]; then
    msg_fail=$(get_prompt "msg_claude_call_failed")
    echo "ERROR: $msg_fail" >&2
    exit 2
fi

# Extract first JSON object from response
JSON=$(echo "$RESP" | grep -oE '\{.*\}' | head -1 || true)
if [ -z "$JSON" ]; then
    # Try multi-line approach
    JSON=$(echo "$RESP" | sed -n '/^{/,/^}/p')
fi

if [ -z "$JSON" ]; then
    msg_parse=$(get_prompt "msg_claude_json_parse_failed")
    echo "ERROR: $msg_parse" >&2
    echo "--- raw response ---"
    echo "$RESP"
    exit 3
fi

# Validate with jq
if ! echo "$JSON" | jq -e '.candidates' >/dev/null 2>&1; then
    msg_parse=$(get_prompt "msg_claude_json_parse_failed")
    echo "ERROR: $msg_parse" >&2
    echo "--- raw response ---"
    echo "$RESP"
    exit 3
fi

n_all=$(echo "$JSON" | jq '.candidates | length')
HIGH_CANDS=$(echo "$JSON" | jq --argjson thr "$CONF_THRESHOLD" '[.candidates[] | select((.confidence // 0) >= $thr)]')
n_high=$(echo "$HIGH_CANDS" | jq 'length')

echo ""
echo "Candidates returned: $n_all  (high-conf >= $CONF_THRESHOLD : $n_high)"

if [ "$DRY_RUN" = "true" ]; then
    echo ""
    echo "--- DryRun: Claude proposal JSON ---"
    echo "$JSON" | jq '.'
    echo ""
    echo "--- DryRun: high-conf summary ---"
    echo "$HIGH_CANDS" | jq -r '.[] | "  - \(.domain_name)  (\(.domain_label // ""))  conf=\(.confidence)  chapters=\(.chapters | length)"'
    echo ""
    echo "=== done (DryRun) ==="
    exit 0
fi

if [ "$n_high" -eq 0 ]; then
    msg_no_hi=$(get_prompt "msg_no_high_conf")
    echo "$msg_no_hi"
    exit 0
fi

# --- Write proposal output file ---
mkdir -p "$EVO_PATTERNS"

OUT_INTRO=$(get_prompt "out_intro")
OUT_USAGE=$(get_prompt "out_usage")
OUT_INPUT_LABEL=$(get_prompt "out_input_label")
OUT_GEN_AT=$(get_prompt "out_gen_at")
OUT_UNSORTED_COUNT=$(get_prompt "out_unsorted_count")
OUT_CANDIDATE_COUNT=$(get_prompt "out_candidate_count")
OUT_CANDIDATES_HEADING=$(get_prompt "out_candidates_heading")
OUT_FIELD_ADOPT=$(get_prompt "out_field_adopt")
OUT_FIELD_LABEL=$(get_prompt "out_field_label")
OUT_FIELD_CONFIDENCE=$(get_prompt "out_field_confidence")
OUT_FIELD_RATIONALE=$(get_prompt "out_field_rationale")
OUT_FIELD_KEYWORDS=$(get_prompt "out_field_keywords")
OUT_FIELD_EXCLUDE_KEYWORDS=$(get_prompt "out_field_exclude_keywords")
OUT_FIELD_CHAPTERS=$(get_prompt "out_field_chapters")
OUT_FIELD_CHAPTER_ATOMICS=$(get_prompt "out_field_chapter_atomics")
OUT_TABLE_HEADER=$(get_prompt "out_chapter_table_header")
OUT_TABLE_SEPARATOR=$(get_prompt "out_chapter_table_separator")

{
    echo "---"
    echo "title: \"$MONTH $OUT_TITLE_SUFFIX\""
    echo "type: pattern"
    echo "created: $TODAY"
    echo "updated: $TODAY"
    echo "tags: [evolution, pattern, new-domain-suggestion, atomic-to-systemic]"
    echo "generator: new-domain-suggester (F-C1g)"
    echo "input: $(basename "$INPUT_FILE")"
    echo "---"
    echo ""
    echo "# $MONTH $OUT_TITLE_SUFFIX"
    echo ""
    echo "$OUT_INTRO"
    echo ""
    echo "$OUT_USAGE"
    echo ""
    echo "- $OUT_INPUT_LABEL: \`$(basename "$INPUT_FILE")\`"
    echo "- $OUT_GEN_AT: $NOW"
    echo "- $OUT_UNSORTED_COUNT: $n_items"
    echo "- $OUT_CANDIDATE_COUNT: $n_high / $n_all"
    echo ""
    echo "---"
    echo ""
    echo "## $OUT_CANDIDATES_HEADING"
    echo ""

    # Iterate candidates (need to handle nested data carefully via jq)
    n=$(echo "$HIGH_CANDS" | jq 'length')
    for i in $(seq 0 $((n - 1))); do
        c=$(echo "$HIGH_CANDS" | jq ".[$i]")
        name=$(echo "$c" | jq -r '.domain_name')
        label=$(echo "$c" | jq -r '.domain_label // ""')
        conf=$(echo "$c" | jq -r '.confidence // 0')
        rationale=$(echo "$c" | jq -r '.rationale // ""')
        kws=$(echo "$c" | jq -r '(.keywords // []) | join(", ")')
        exckws=$(echo "$c" | jq -r '(.exclude_keywords // []) | join(", ")')

        echo "### ドメイン名: $name"
        echo ""
        echo "- **$OUT_FIELD_ADOPT**: false"
        echo "- **$OUT_FIELD_LABEL**: $label"
        echo "- **$OUT_FIELD_CONFIDENCE**: $conf"
        echo "- **$OUT_FIELD_RATIONALE**: $rationale"
        echo "- **$OUT_FIELD_KEYWORDS**: $kws"
        echo "- **$OUT_FIELD_EXCLUDE_KEYWORDS**: $exckws"
        echo ""
        echo "#### $OUT_FIELD_CHAPTERS"
        echo ""
        echo "$OUT_TABLE_HEADER"
        echo "$OUT_TABLE_SEPARATOR"
        echo "$c" | jq -r '.chapters[]? | "| \(.chapter_id) | \(.chapter_name) | \((.keywords // []) | join(", ")) |"'
        echo ""

        # Atomic titles (collapsed details)
        has_atomics=$(echo "$c" | jq -r '[.chapters[]? | (.atomic_titles // []) | length] | add // 0')
        if [ "$has_atomics" -gt 0 ]; then
            echo "<details><summary>$OUT_FIELD_CHAPTER_ATOMICS</summary>"
            echo ""
            echo "$c" | jq -r '.chapters[]? | "- **\(.chapter_id) \(.chapter_name)**:\n" + ((.atomic_titles // [])[] | "  - \(.)")'
            echo ""
            echo "</details>"
            echo ""
        fi
        echo "---"
        echo ""
    done
} > "$OUTPUT_FILE"

echo ""
echo "wrote: $OUTPUT_FILE"

# log.md append
printf '%s | new-domain-suggester | proposed: month=%s candidates=%s/%s\n' \
    "$NOW" "$MONTH" "$n_high" "$n_all" >> "$LOG_FILE"

echo ""
echo "=== done ==="
exit 0
