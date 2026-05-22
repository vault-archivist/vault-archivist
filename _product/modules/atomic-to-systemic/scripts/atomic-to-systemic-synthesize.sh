#!/bin/bash
#
# atomic-to-systemic-synthesize.sh — atomic notes を統合して章本文を AI 生成
#
# Description:
#   前段の atomic-to-systemic-batch が生成した wiki/systemic/{domain}/.proposals/_assignment.json を
#   読み込み、各章にアサインされた atomic notes を Claude CLI に渡して章本文を統合生成する。
#   出力は wiki/systemic/{domain}/.proposals/{NN}_{name}.md.synthesized に保存される。
#   既存の {NN}_{name}.md.suggested (atomic-to-systemic-batch 出力、章スタブ) とは別ファイル。
#
# Usage:
#   atomic-to-systemic-synthesize.sh [OPTIONS]
#
# Options:
#   --domain D       特定ドメイン (ai / project-management / career-development / core-skills / all)
#                    default: all
#   --chapter ID     特定章のみ実行（例: 01）。指定なし時は全章
#   --dry-run        Claude を呼ばずに「何を生成するか」だけ表示
#   --max-chars N    1 章あたりに渡す atomic 本文の合計最大文字数 (default: 12000)
#
# Author: Vault Archivist project
# Created: 2026-05-16
#

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
WIKI_ATOMIC="$VAULT/wiki/atomic"
WIKI_SYSTEMIC="$VAULT/wiki/systemic"
PROMPTS_FILE="$SCRIPT_DIR/../prompts/chapter-synthesis.txt"
LOG_FILE="$VAULT/log.md"
SHARED_DIR="$VAULT/_product/scripts"

# shellcheck source=../../../scripts/Invoke-ClaudeCli.sh
source "$SHARED_DIR/Invoke-ClaudeCli.sh"

DOMAIN="all"
CHAPTER_FILTER=""
DRY_RUN=false
MAX_CHARS=12000

while [ $# -gt 0 ]; do
    case "$1" in
        --domain) DOMAIN="$2"; shift 2 ;;
        --chapter) CHAPTER_FILTER="$2"; shift 2 ;;
        --dry-run) DRY_RUN=true; shift ;;
        --max-chars) MAX_CHARS="$2"; shift 2 ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
done

NOW=$(date '+%Y-%m-%d %H:%M')
TODAY=$(date '+%Y-%m-%d')

# Load prompt dictionary (B 方式)
# Reads @@key sections from the prompts file
get_prompt() {
    local key="$1"
    awk -v k="@@$key" '
        $0 == k { capture=1; next }
        /^@@/ && capture { exit }
        capture { print }
    ' "$PROMPTS_FILE"
}

SYSTEM_PROMPT=$(get_prompt "system_prompt")
USER_PROMPT_TEMPLATE=$(get_prompt "user_prompt")
MSG_NO_ASSIGNMENT=$(get_prompt "msg_no_assignment")
MSG_NO_ATOMIC=$(get_prompt "msg_no_atomic_for_chapter")
MSG_CLAUDE_FAIL=$(get_prompt "msg_claude_call_failed")
MSG_DONE=$(get_prompt "msg_synthesis_done")
MSG_SUMMARY=$(get_prompt "msg_summary")

# Determine target domains
if [ "$DOMAIN" = "all" ]; then
    TARGET_DOMAINS=(ai project-management career-development core-skills)
else
    TARGET_DOMAINS=("$DOMAIN")
fi

echo "=== atomic-to-systemic-synthesize.sh ==="
echo "Domain: $DOMAIN"
[ -n "$CHAPTER_FILTER" ] && echo "Chapter filter: $CHAPTER_FILTER"
[ "$DRY_RUN" = "true" ] && echo "(dry-run mode)"
echo ""

total_chapters=0
failed_chapters=0

for dom in "${TARGET_DOMAINS[@]}"; do
    DOMAIN_DIR="$WIKI_SYSTEMIC/$dom"
    PROPOSALS_DIR="$DOMAIN_DIR/.proposals"
    ASSIGNMENT_JSON="$PROPOSALS_DIR/_assignment.json"

    if [ ! -f "$ASSIGNMENT_JSON" ]; then
        echo "[$dom] $MSG_NO_ASSIGNMENT"
        continue
    fi

    echo "[$dom] processing _assignment.json ..."

    # Extract unique chapters with assigned atomic stems
    # jq is required (Mac prerequisite from setup-mac-main.md)
    if ! command -v jq >/dev/null 2>&1; then
        echo "  ERROR: jq is required. Install via 'brew install jq'." >&2
        exit 1
    fi

    # Build map of chapter -> [atomic stems]
    # Filter: only entries where domains contains current dom
    CHAPTERS_JSON=$(jq -r --arg dom "$dom" '
        [.assignments[]
         | select(.domains | index($dom))
         | select(.chapter != null and .chapter != "")
         | {chapter: .chapter, stem: .stem}]
        | group_by(.chapter)
        | map({chapter: .[0].chapter, stems: [.[].stem]})
    ' "$ASSIGNMENT_JSON")

    # Iterate chapters
    CHAPTER_COUNT=$(echo "$CHAPTERS_JSON" | jq 'length')
    if [ "$CHAPTER_COUNT" -eq 0 ]; then
        echo "  no chapter assignments for domain $dom"
        continue
    fi

    for i in $(seq 0 $((CHAPTER_COUNT - 1))); do
        ch_key=$(echo "$CHAPTERS_JSON" | jq -r ".[$i].chapter")  # e.g. "01_intro"
        ch_stems=$(echo "$CHAPTERS_JSON" | jq -r ".[$i].stems[]")

        # Parse chapter NN and name
        ch_num=$(echo "$ch_key" | sed -E 's/^([0-9]+)_.*/\1/')
        ch_name=$(echo "$ch_key" | sed -E 's/^[0-9]+_//')

        # Chapter filter
        if [ -n "$CHAPTER_FILTER" ] && [ "$ch_num" != "$CHAPTER_FILTER" ]; then
            continue
        fi

        total_chapters=$((total_chapters + 1))

        echo ""
        echo "  [$dom/$ch_key] gathering atomic notes..."

        # Gather atomic note bodies
        ATOMIC_CONTENT=""
        n_atomic=0
        accumulated=0
        while IFS= read -r stem; do
            [ -z "$stem" ] && continue
            # Find the atomic note by stem (search wiki/atomic recursively)
            atomic_path=$(find "$WIKI_ATOMIC" -type f -name "${stem}.md" 2>/dev/null | head -1)
            if [ -z "$atomic_path" ]; then
                echo "    WARN: atomic note not found for stem: $stem"
                continue
            fi
            body=$(cat "$atomic_path")
            # Truncate cumulatively
            current_len=${#ATOMIC_CONTENT}
            available=$((MAX_CHARS - current_len))
            if [ "$available" -le 100 ]; then
                echo "    (max-chars reached, skipping remaining atomic notes)"
                break
            fi
            body_len=${#body}
            if [ "$body_len" -gt "$available" ]; then
                body="${body:0:$available}"
                body="${body}... (truncated)"
            fi
            ATOMIC_CONTENT="${ATOMIC_CONTENT}

---

## Atomic note: ${stem}

${body}"
            n_atomic=$((n_atomic + 1))
        done <<< "$ch_stems"

        if [ "$n_atomic" -eq 0 ]; then
            msg_no_atomic_resolved=$(printf '%s' "$MSG_NO_ATOMIC" | sed "s|{chapter_name}|$ch_name|g")
            echo "    $msg_no_atomic_resolved"
            continue
        fi

        echo "    atomic notes: $n_atomic, content length: ${#ATOMIC_CONTENT}"

        # v6.0 仕様 (案 A): 直接 wiki/systemic/{domain}/{NN}_{name}.md に配置
        OUTPUT_PATH="$DOMAIN_DIR/${ch_key}.md"
        if [ -f "$OUTPUT_PATH" ]; then
            ACTION_LABEL="updated"
        else
            ACTION_LABEL="created"
        fi

        if [ "$DRY_RUN" = "true" ]; then
            echo "    (dry-run) would $ACTION_LABEL: $OUTPUT_PATH"
            continue
        fi

        # Build prompt by template substitution
        USER_PROMPT=$(printf '%s' "$USER_PROMPT_TEMPLATE" \
            | sed "s|{domain_name}|$dom|g" \
            | sed "s|{chapter_name}|$ch_name|g" \
            | sed "s|{chapter_number}|$ch_num|g")

        # Call Claude CLI
        # Signature: invoke_claude_cli <prompt> [system_prompt] [external_content] [timeout] [no_throw]
        echo "    calling Claude CLI..."
        CLAUDE_OUTPUT=$(invoke_claude_cli "$USER_PROMPT" "$SYSTEM_PROMPT" "$ATOMIC_CONTENT" 120 2>&1)
        CLAUDE_RC=$?

        if [ "$CLAUDE_RC" -ne 0 ] || [ -z "$CLAUDE_OUTPUT" ]; then
            echo "    $MSG_CLAUDE_FAIL rc=$CLAUDE_RC"
            failed_chapters=$((failed_chapters + 1))
            continue
        fi

        # Write output with frontmatter (直接 wiki/systemic/{domain}/ に配置、案 A)
        # 既存ファイルがあれば上書き (v1.0.0 launch では単純上書き、洗練されたマージは BL-39 案 B 検討)
        mkdir -p "$DOMAIN_DIR"
        {
            echo "---"
            echo "title: \"$ch_num $ch_name\""
            echo "type: chapter"
            echo "domain: $dom"
            echo "chapter: $ch_key"
            echo "atomic_count: $n_atomic"
            echo "generated_at: \"$NOW\""
            echo "generator: atomic-to-systemic-synthesize"
            echo "review_status: auto-adopted"
            echo "tags: [systemic, $dom, synthesis, ai-generated]"
            echo "---"
            echo ""
            echo "> **Auto-adopted chapter synthesis** (AI 統合執筆、案 A 自動採用)。信頼度 >= 0.8 の atomic 群から生成。問題箇所は本ファイルを直接修正または削除。変更サマリは \`.proposals/_change-log_*.md\` を参照。"
            echo ""
            echo "$CLAUDE_OUTPUT"
        } > "$OUTPUT_PATH"

        echo "    $MSG_DONE $OUTPUT_PATH ($ACTION_LABEL)"

        # Append to _change-log_{YYYY-MM-DD}.md (案 A: 月次事後確認用)
        mkdir -p "$PROPOSALS_DIR"
        CHANGE_LOG_PATH="$PROPOSALS_DIR/_change-log_${TODAY}.md"
        if [ ! -f "$CHANGE_LOG_PATH" ]; then
            {
                echo "---"
                echo "title: \"Change log $TODAY ($dom)\""
                echo "type: change-log"
                echo "domain: $dom"
                echo "date: $TODAY"
                echo "---"
                echo ""
                echo "# Change log $TODAY — $dom"
                echo ""
                echo "atomic-to-systemic-synthesize の実行で \`wiki/systemic/${dom}/\` 配下に追加・更新された章の一覧 (案 A 自動採用、月次事後確認用)。"
                echo ""
                echo "## Changes"
                echo ""
            } > "$CHANGE_LOG_PATH"
        fi
        {
            echo "- **$ACTION_LABEL**: [[$ch_key]] (atomic_count: $n_atomic, generated_at: $NOW)"
            if [ "$ACTION_LABEL" = "updated" ]; then
                echo "  - 既存ファイルを上書き。問題があれば git history から rollback または手動修正。"
            fi
        } >> "$CHANGE_LOG_PATH"
    done
done

echo ""
echo "$MSG_SUMMARY" | sed "s|{chapter_count}|$total_chapters|g" | sed "s|{failed_count}|$failed_chapters|g"

# Append to log.md
printf '%s | atomic-to-systemic-synthesize | total=%s failed=%s domain=%s\n' \
    "$NOW" "$total_chapters" "$failed_chapters" "$DOMAIN" >> "$LOG_FILE"

if [ "$failed_chapters" -gt 0 ]; then
    exit 1
fi
exit 0
