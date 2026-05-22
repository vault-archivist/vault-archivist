#!/bin/bash
#
# atomic-to-systemic-batch.sh — Mac 版 atomic → systemic 統合提案 (v6.0 仕様)
#
# Description:
#   wiki/atomic/{analysis,decisions,insights}/ の md ノートを 4 ドメイン
#   (ai / project-management / career-development / core-skills) に分類し、
#   信頼度 >= 0.8 のみ章割当を確定 (案 A、spec _planning/specs/01-overview.md §4.2.3)。
#
#   出力:
#     wiki/systemic/{domain}/.proposals/_assignment.json  (per-atomic 決定記録)
#     wiki/systemic/{domain}/.proposals/_MOC.md.suggested (Map of Content 提案)
#     evolution/patterns/{YYYY-MM}_新ドメイン候補.md       (未分類 atomic 集約)
#
#   Win 版 atomic-to-systemic-batch.ps1 と機能等価 (v6.0 仕様準拠)。
#   ASCII スクリプト + 外部 UTF-8 BOM なし辞書 (keywords/atomic-to-systemic-keywords.txt)
#   による B 方式で、PowerShell 5.1 ja-JP 環境とのハッシュ等価性を担保。
#
#   bash 3.2 互換 (macOS デフォルト)。連想配列は使わず、辞書は KW_FILE から
#   都度 grep で取得する。
#
# Options:
#   --domain D       特定ドメイン (ai / project-management / career-development / core-skills / all)
#                    default: all
#   --dry-run        提案ファイル書込なし、stdout のみ
#   --only-moc       MOC + _assignment.json のみ生成、章スタブはスキップ
#   --no-claude      Claude CLI フォールバック無効 (KW 一次判定のみ)
#
# Author: Vault Archivist project
# Created: 2026-05-12 (BL-9 Mac 対応 MVP)
# Updated: 2026-05-16 (v6.0 仕様準拠: 信頼度 0.8 閾値 + _assignment.json 完全実装、bash 3.2 互換)
# Dependencies: bash 3.2+, jq, claude CLI in PATH
#

set -u
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
WIKI_ATOMIC="$VAULT/wiki/atomic"
WIKI_SYSTEMIC="$VAULT/wiki/systemic"
LOG_FILE="$VAULT/log.md"
# v6.0: ドメイン定義は _instance/ 側に移行 (採用者が編集する Markdown ファイル)
DOMAINS_FILE="$VAULT/_instance/modules/atomic-to-systemic/systemic-domains.md"
# msg は配布物として _product/ 配下を維持 (採用者は触らない内部 i18n リソース)
MSG_FILE="$VAULT/_product/modules/atomic-to-systemic/messages/new-domain-messages.txt"
EVO_PATTERNS="$VAULT/evolution/patterns"
SHARED_DIR="$VAULT/_product/scripts"

# --- 自動採用閾値 (案 A、spec §4.2.3) ---
AUTO_ADOPT_THRESHOLD="0.8"

# KNOWN_DOMAINS は systemic-domains.md から動的に生成 (初期値空)
KNOWN_DOMAINS=()

# Source helpers
# shellcheck source=../../../scripts/Invoke-ClaudeCli.sh
source "$SHARED_DIR/Invoke-ClaudeCli.sh"

# jq check
if ! command -v jq >/dev/null 2>&1; then
    echo "ERROR: jq is required. Install via 'brew install jq'." >&2
    exit 2
fi

# --- Markdown parser: systemic-domains.md → internal kind:id:val format ---
# 出力 (stdout) は旧 keywords.txt と同形式の "kind:id:val" 行群。
# 既存の get_kw_value / list_chapter_ids 等は本出力を temp ファイルに保存して読む。
parse_systemic_domains_md() {
    local md_file="$1"
    awk '
        /^##[[:space:]]*ドメイン:[[:space:]]*/ {
            domain = $0
            sub(/^##[[:space:]]*ドメイン:[[:space:]]*/, "", domain)
            sub(/[[:space:]]*$/, "", domain)
            in_chapters = 0
            next
        }
        /^-[[:space:]]*\*\*分類キーワード\*\*:/ {
            if (domain == "") next
            kws = $0
            sub(/^-[[:space:]]*\*\*分類キーワード\*\*:[[:space:]]*/, "", kws)
            sub(/[[:space:]]*$/, "", kws)
            gsub(/[[:space:]]*,[[:space:]]*/, "|", kws)
            print "domain:" domain ":" kws
            next
        }
        /^-[[:space:]]*\*\*除外キーワード\*\*:/ {
            if (domain == "") next
            kws = $0
            sub(/^-[[:space:]]*\*\*除外キーワード\*\*:[[:space:]]*/, "", kws)
            sub(/[[:space:]]*$/, "", kws)
            gsub(/[[:space:]]*,[[:space:]]*/, "|", kws)
            print "domain-exclude:" domain ":" kws
            next
        }
        /^###[[:space:]]*章構成/ { in_chapters = 1; next }
        /^##[[:space:]]/ { in_chapters = 0 }
        in_chapters && /^\|[[:space:]]*[0-9]+[[:space:]]*\|/ {
            line = $0
            n = split(line, cols, "|")
            num = cols[2]; gsub(/^[[:space:]]+|[[:space:]]+$/, "", num)
            name = cols[3]; gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
            kws = cols[4]; gsub(/^[[:space:]]+|[[:space:]]+$/, "", kws)
            gsub(/[[:space:]]*,[[:space:]]*/, "|", kws)
            print "chaptername:" domain "/" num ":" name
            print "chapter:" domain "/" num ":" kws
        }
    ' "$md_file"
}

# --- Parameter parsing ---
DOMAIN="all"
DRY_RUN=false
ONLY_MOC=false
NO_CLAUDE=false

while [ $# -gt 0 ]; do
    case "$1" in
        --domain) DOMAIN="$2"; shift 2 ;;
        --dry-run) DRY_RUN=true; shift ;;
        --only-moc) ONLY_MOC=true; shift ;;
        --no-claude) NO_CLAUDE=true; shift ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
done

NOW=$(date '+%Y-%m-%d %H:%M')
TODAY=$(date '+%Y-%m-%d')
YYYYMM=$(date '+%Y-%m')

echo "=== atomic-to-systemic-batch.sh (v6.0) ==="
echo "Domain: $DOMAIN  DryRun: $DRY_RUN  OnlyMOC: $ONLY_MOC  NoClaude: $NO_CLAUDE"
echo "AutoAdoptThreshold: $AUTO_ADOPT_THRESHOLD"
echo ""

if [ ! -f "$DOMAINS_FILE" ]; then
    echo "WARNING: Domain definitions file not found: $DOMAINS_FILE" >&2
    echo "ドメイン未定義です。'D-new-domain-suggester' でドメイン候補を提案・採用してください。" >&2
    echo "atomic-to-systemic-batch: nothing to do (no domains defined)"
    exit 0
fi

# Parse Markdown to internal kind:id:val format (cached in temp file).
# This temp file replaces the legacy KW_FILE for downstream lookup helpers.
KW_FILE=$(mktemp)
trap 'rm -f "$KW_FILE"' EXIT
parse_systemic_domains_md "$DOMAINS_FILE" > "$KW_FILE"
# Append messages
if [ -f "$MSG_FILE" ]; then
    cat "$MSG_FILE" >> "$KW_FILE"
fi

# Build KNOWN_DOMAINS from parsed result
KNOWN_DOMAINS=()
while IFS= read -r d; do
    [ -n "$d" ] && KNOWN_DOMAINS+=("$d")
done < <(awk -F':' '$1 == "domain" { print $2 }' "$KW_FILE" | sort -u)

if [ "${#KNOWN_DOMAINS[@]}" -eq 0 ]; then
    echo "WARNING: No domains defined in $DOMAINS_FILE" >&2
    echo "ドメイン定義が 0 件です。'D-new-domain-suggester' でドメイン候補を提案・採用してください。" >&2
    echo "atomic-to-systemic-batch: nothing to do (no domains defined)"
    exit 0
fi

echo "loaded domains: ${KNOWN_DOMAINS[*]}"

# --- Lookup helpers against KW_FILE (bash 3.2 compatible, no associative arrays) ---

# get_kw_value <kind> <id>  → echo value (or empty)
get_kw_value() {
    local kind="$1"; local id="$2"
    # Match line "kind:id:..." exactly
    awk -F':' -v k="$kind" -v i="$id" '
        $0 ~ /^[[:space:]]*#/ { next }
        $1 == k && $2 == i {
            # Print everything after the second colon
            n = index($0, ":")
            rest = substr($0, n + 1)
            m = index(rest, ":")
            print substr(rest, m + 1)
            exit
        }
    ' "$KW_FILE"
}

# list_chapter_ids <domain>  → echo lines "NN" sorted
list_chapter_ids() {
    local dom="$1"
    awk -F':' -v d="$dom" '
        $0 ~ /^[[:space:]]*#/ { next }
        $1 == "chapter" {
            split($2, a, "/")
            if (a[1] == d) print a[2]
        }
    ' "$KW_FILE" | sort
}

# get_chapter_name <domain> <num>
get_chapter_name() {
    local dom="$1"; local num="$2"
    get_kw_value "chaptername" "${dom}/${num}"
}

# get_chapter_keywords <domain> <num>
get_chapter_keywords() {
    local dom="$1"; local num="$2"
    get_kw_value "chapter" "${dom}/${num}"
}

# --- KW counting: ASCII KW with word boundary, non-ASCII KW plain substring ---
count_kw_hits() {
    local haystack_file="$1"; local kw_list="$2"
    [ -z "$kw_list" ] && { echo 0; return; }
    local total=0
    local OLD_IFS="$IFS"; IFS='|'
    set -- $kw_list
    IFS="$OLD_IFS"
    local kw count
    for kw in "$@"; do
        [ -z "$kw" ] && continue
        # Check if KW is pure ASCII (alphanumeric + _ . -)
        case "$kw" in
            *[!A-Za-z0-9_.-]*)
                # Non-ASCII / contains special char: plain literal substring count
                count=$(grep -oF -- "$kw" "$haystack_file" 2>/dev/null | wc -l | tr -d ' ')
                ;;
            *)
                # ASCII: word boundary (POSIX [^A-Za-z0-9_] surrounds)
                local escaped
                escaped=$(printf '%s' "$kw" | sed -e 's/[][\\.^$*+?(){}|]/\\&/g')
                count=$(grep -oiE "(^|[^A-Za-z0-9_])${escaped}([^A-Za-z0-9_]|$)" "$haystack_file" 2>/dev/null | wc -l | tr -d ' ')
                ;;
        esac
        total=$((total + count))
    done
    echo "$total"
}

# --- Extract frontmatter field (simple scalar) ---
fm_get() {
    local file="$1"; local field="$2"
    awk -v f="$field" '
        BEGIN { in_fm = 0 }
        /^---$/ { if (!in_fm) { in_fm = 1; next } else { exit } }
        in_fm && $0 ~ "^" f ":" {
            sub("^" f ":[[:space:]]*", "")
            sub("[[:space:]]+$", "")
            print
            exit
        }
    ' "$file"
}

# --- Extract frontmatter tags as comma-separated list ---
fm_get_tags() {
    local file="$1"
    awk '
        BEGIN { in_fm = 0 }
        /^---$/ { if (!in_fm) { in_fm = 1; next } else { exit } }
        in_fm && /^tags:[[:space:]]*\[.*\]/ {
            line = $0
            sub(/^tags:[[:space:]]*\[/, "", line)
            sub(/\][[:space:]]*$/, "", line)
            n = split(line, arr, ",")
            for (i = 1; i <= n; i++) {
                gsub(/^[[:space:]"\x27]+|[[:space:]"\x27]+$/, "", arr[i])
                if (length(arr[i]) > 0) print arr[i]
            }
            exit
        }
    ' "$file" | tr '\n' ',' | sed 's/,$//'
}

# --- Get title (frontmatter > # H1 > filename stem) ---
get_title() {
    local file="$1"; local t
    t=$(fm_get "$file" "title")
    if [ -n "$t" ]; then
        echo "$t" | sed 's/^"//;s/"$//'
        return
    fi
    t=$(awk '/^# / { sub(/^# /, ""); print; exit }' "$file")
    if [ -n "$t" ]; then echo "$t"; return; fi
    basename "$file" .md | sed 's/^[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}_//'
}

# --- Body excerpt (no frontmatter, first 800 chars) ---
body_excerpt() {
    local file="$1"
    awk '
        BEGIN { in_fm = 0; fm_done = 0 }
        /^---$/ {
            if (!in_fm && !fm_done) { in_fm = 1; next }
            else if (in_fm) { in_fm = 0; fm_done = 1; next }
        }
        !in_fm { print }
    ' "$file" | head -c 800
}

# --- KW-based domain first-pass classification ---
# Inputs: fulltext_file, fm_domain
# Outputs (TSV one line): "domains_csv<TAB>method<TAB>reason<TAB>confidence"
classify_by_kw() {
    local fulltext_file="$1"; local fm_domain="$2"

    # Frontmatter domain priority
    if [ -n "$fm_domain" ] && [ "$fm_domain" != "null" ]; then
        local fm_kws
        fm_kws=$(get_kw_value "domain" "$fm_domain")
        if [ -n "$fm_kws" ]; then
            printf '%s\t%s\t%s\t%s\n' "$fm_domain" "fm" "frontmatter domain=$fm_domain" "1.0"
            return
        fi
    fi

    # Build sortable hit list: each line = "<padded_count>\t<domain>\t<raw_count>\t<exc_count>"
    local hit_lines=""
    local d count exc_count net
    for d in "${KNOWN_DOMAINS[@]}"; do
        local kws excs
        kws=$(get_kw_value "domain" "$d")
        excs=$(get_kw_value "domain-exclude" "$d")
        count=$(count_kw_hits "$fulltext_file" "$kws")
        if [ -n "$excs" ]; then
            exc_count=$(count_kw_hits "$fulltext_file" "$excs")
        else
            exc_count=0
        fi
        net=$((count - exc_count * 2))
        if [ "$net" -gt 0 ]; then
            local padded
            padded=$(printf '%010d' "$net")
            hit_lines="${hit_lines}${padded}|${d}|${count}|${exc_count}|${net}\n"
        fi
    done

    if [ -z "$hit_lines" ]; then
        printf '%s\t%s\t%s\t%s\n' "" "unknown" "no keyword hit (or all excluded)" "0.0"
        return
    fi

    # Sort desc by padded count
    local sorted
    sorted=$(printf '%b' "$hit_lines" | grep -v '^$' | sort -r)
    local n
    n=$(printf '%s\n' "$sorted" | wc -l | tr -d ' ')

    local top_line top_dom top_net
    top_line=$(printf '%s\n' "$sorted" | head -1)
    top_dom=$(echo "$top_line" | awk -F'|' '{print $2}')
    top_net=$(echo "$top_line" | awk -F'|' '{print $5}')

    if [ "$n" -eq 1 ]; then
        printf '%s\t%s\t%s\t%s\n' "$top_dom" "kw" "kw hits: $top_dom=$top_net" "0.85"
        return
    fi

    local second_line second_net
    second_line=$(printf '%s\n' "$sorted" | sed -n '2p')
    second_net=$(echo "$second_line" | awk -F'|' '{print $5}')

    if [ "$top_net" -ge "$((second_net * 2))" ]; then
        printf '%s\t%s\t%s\t%s\n' "$top_dom" "kw" "kw dominant: $top_dom=$top_net > others" "0.8"
        return
    fi

    # Ambiguous: top 3
    local candidates="" detail=""
    local i=0
    local line dom net
    while IFS= read -r line; do
        i=$((i + 1))
        [ "$i" -gt 3 ] && break
        dom=$(echo "$line" | awk -F'|' '{print $2}')
        net=$(echo "$line" | awk -F'|' '{print $5}')
        if [ -z "$candidates" ]; then
            candidates="$dom"
            detail="$dom=$net"
        else
            candidates="$candidates,$dom"
            detail="$detail, $dom=$net"
        fi
    done <<< "$sorted"

    printf '%s\t%s\t%s\t%s\n' "$candidates" "kw-ambiguous" "kw tied: $detail" "0.5"
}

# --- Claude CLI fallback domain classifier ---
classify_by_claude() {
    local title="$1"; local tags="$2"; local excerpt_file="$3"

    local sys_prompt='You are an expert that classifies knowledge notes into domains. Classify the given note into one of the four domains:
- ai: AI, LLM, ChatGPT, Claude, machine learning, prompt, RAG, agent
- career-development: career, job change, skill-up, interview, market value, growth
- core-skills: documentation, presentation, learning method, thinking method, problem solving, framework
- project-management: project, agile, scrum, waterfall, program management, PMP
If the note is about Japanese corporate setup, tax, kyosai (small-business mutual aid), invoice (consumption tax), incorporation, etc., DO NOT classify as ai - return an empty array (none of the four domains fit).
If the note spans multiple domains, return multiple candidates.'

    local user_prompt="Note title: $title
Note tags: ${tags:-(none)}

Return domain candidates as a JSON array (no code fence):
[{\"domain\":\"<name>\",\"confidence\":<0.0-1.0>,\"reason\":\"<one line>\"}, ...]
If none of the four domains fit, return: []"

    local excerpt; excerpt=$(cat "$excerpt_file")

    local resp
    resp=$(invoke_claude_cli "$user_prompt" "$sys_prompt" "$excerpt" 90 true 2>/dev/null)
    if [ -z "$resp" ]; then
        printf '%s\t%s\t%s\t%s\n' "" "claude-failed" "Claude CLI returned null" "0.0"
        return
    fi

    local json
    json=$(echo "$resp" | grep -oE '\[.*\]' | head -1)
    if [ -z "$json" ]; then
        printf '%s\t%s\t%s\t%s\n' "" "claude-parse-failed" "no JSON array found" "0.0"
        return
    fi

    local parsed_count
    parsed_count=$(echo "$json" | jq 'length' 2>/dev/null || echo "0")
    if [ "$parsed_count" -eq 0 ]; then
        printf '%s\t%s\t%s\t%s\n' "" "claude-empty" "empty array" "0.0"
        return
    fi

    local known_re
    known_re=$(printf '%s|' "${KNOWN_DOMAINS[@]}" | sed 's/|$//')

    local domains
    domains=$(echo "$json" | jq -r --arg known "$known_re" '
        [.[] | select(.domain | test("^(" + $known + ")$"))]
        | map(.domain) | join(",")
    ' 2>/dev/null)
    if [ -z "$domains" ]; then
        printf '%s\t%s\t%s\t%s\n' "" "claude-empty" "no valid domain in response" "0.0"
        return
    fi

    local max_conf
    max_conf=$(echo "$json" | jq -r --arg known "$known_re" '
        [.[] | select(.domain | test("^(" + $known + ")$")) | .confidence // 0] | max // 0
    ' 2>/dev/null)

    local reasons
    reasons=$(echo "$json" | jq -r --arg known "$known_re" '
        [.[] | select(.domain | test("^(" + $known + ")$"))
        | "\(.domain)(\(.confidence // 0)): \(.reason // "")"] | join(" | ")
    ' 2>/dev/null)

    printf '%s\t%s\t%s\t%s\n' "$domains" "claude" "$reasons" "$max_conf"
}

# --- Chapter assignment (returns "NN_name" or empty) ---
get_chapter_for_note() {
    local fulltext_file="$1"; local dom="$2"
    local chapter_ids
    chapter_ids=$(list_chapter_ids "$dom")
    [ -z "$chapter_ids" ] && { echo ""; return; }

    local best_num="" best_name="" best_hits=0
    local first_num="" first_name=""
    local num name kws hits
    while IFS= read -r num; do
        [ -z "$num" ] && continue
        name=$(get_chapter_name "$dom" "$num")
        [ -z "$name" ] && name="ch${num}"
        if [ -z "$first_num" ]; then first_num="$num"; first_name="$name"; fi
        kws=$(get_chapter_keywords "$dom" "$num")
        hits=$(count_kw_hits "$fulltext_file" "$kws")
        if [ "$hits" -gt "$best_hits" ]; then
            best_hits="$hits"; best_num="$num"; best_name="$name"
        fi
    done <<< "$chapter_ids"

    if [ -z "$best_num" ]; then
        echo "${first_num}_${first_name}"
    else
        echo "${best_num}_${best_name}"
    fi
}

# --- Float comparison: returns 0 if $1 >= $2 ---
ge_threshold() {
    awk -v a="$1" -v b="$2" 'BEGIN { exit !(a + 0 >= b + 0) }'
}

# --- Enumerate atomic notes and classify each ---
echo "[1/3] Enumerating atomic notes..."
ASSIGNMENTS_TSV=$(mktemp)
trap 'rm -f "$ASSIGNMENTS_TSV"' EXIT

n_notes=0; n_fm=0; n_kw=0; n_claude=0; n_unknown=0

for sub in analysis decisions insights; do
    dir="$WIKI_ATOMIC/$sub"
    [ ! -d "$dir" ] && continue
    while IFS= read -r -d '' f; do
        n_notes=$((n_notes + 1))
        stem=$(basename "$f" .md)
        title=$(get_title "$f")
        fm_dom=$(fm_get "$f" "domain")
        tags=$(fm_get_tags "$f")

        # Build fulltext file for KW counting (title + body)
        ft_file=$(mktemp)
        {
            echo "$title"
            awk 'BEGIN { in_fm = 0; fm_done = 0 } /^---$/ { if (!in_fm && !fm_done) { in_fm = 1; next } else if (in_fm) { in_fm = 0; fm_done = 1; next } } !in_fm { print }' "$f"
        } > "$ft_file"

        # KW classification
        kw_result=$(classify_by_kw "$ft_file" "$fm_dom")
        IFS=$'\t' read -r kw_domains kw_method kw_reason kw_conf <<< "$kw_result"

        final_domains="$kw_domains"
        final_method="$kw_method"
        final_reason="$kw_reason"
        final_conf="$kw_conf"

        needs_claude=false
        case "$kw_method" in
            kw-ambiguous|unknown) needs_claude=true ;;
        esac

        if [ "$needs_claude" = "true" ] && [ "$NO_CLAUDE" = "false" ]; then
            echo "  [Claude] $stem -- $kw_reason"
            excerpt_file=$(mktemp)
            body_excerpt "$f" > "$excerpt_file"
            cl_result=$(classify_by_claude "$title" "$tags" "$excerpt_file")
            rm -f "$excerpt_file"
            IFS=$'\t' read -r cl_domains cl_method cl_reason cl_conf <<< "$cl_result"
            if [ -n "$cl_domains" ]; then
                final_domains="$cl_domains"
                final_method="$cl_method"
                final_reason="$kw_reason -> $cl_reason"
                final_conf="$cl_conf"
                n_claude=$((n_claude + 1))
            else
                final_reason="$kw_reason -> claude failed/empty: $cl_reason"
                final_domains=""
                final_method="claude-empty"
                final_conf="0.0"
            fi
        else
            case "$kw_method" in
                fm) n_fm=$((n_fm + 1)) ;;
                kw) n_kw=$((n_kw + 1)) ;;
                unknown) n_unknown=$((n_unknown + 1)) ;;
            esac
        fi

        # Chapter assignment with confidence threshold (案 A)
        chapter=""
        if [ -n "$final_domains" ] && ge_threshold "$final_conf" "$AUTO_ADOPT_THRESHOLD"; then
            primary_dom="${final_domains%%,*}"
            chapter=$(get_chapter_for_note "$ft_file" "$primary_dom")
        fi

        rm -f "$ft_file"

        # TSV: path<TAB>sub<TAB>stem<TAB>title<TAB>tags<TAB>domains<TAB>chapter<TAB>method<TAB>conf<TAB>reason
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
            "$f" "$sub" "$stem" "$title" "$tags" "$final_domains" "$chapter" "$final_method" "$final_conf" "$final_reason" \
            >> "$ASSIGNMENTS_TSV"
    done < <(find "$dir" -maxdepth 1 -type f -name "*.md" -print0 2>/dev/null)
done

echo ""
echo "atomic notes loaded: $n_notes"
echo "decision summary: fm=$n_fm  kw=$n_kw  claude=$n_claude  unknown=$n_unknown"
echo ""

# --- Resolve target domains ---
if [ "$DOMAIN" = "all" ]; then
    TARGET_DOMAINS=(ai career-development core-skills project-management)
else
    TARGET_DOMAINS=("$DOMAIN")
fi

# --- Generate proposals per target domain ---
echo "[2/3] Generating proposals per domain..."

for td in "${TARGET_DOMAINS[@]}"; do
    proposals_dir="$WIKI_SYSTEMIC/$td/.proposals"

    n_target=$(awk -F'\t' -v d="$td" '$6 ~ ("(^|,)" d "(,|$)")' "$ASSIGNMENTS_TSV" | wc -l | tr -d ' ')

    echo ""
    echo "[$td] atomic notes assigned: $n_target"

    if [ "$DRY_RUN" = "true" ]; then
        echo "  --- DryRun: would propose ---"
        awk -F'\t' -v d="$td" '$6 ~ ("(^|,)" d "(,|$)")' "$ASSIGNMENTS_TSV" | \
            awk -F'\t' '{ printf "  [chapter=%s] %s [conf=%s method=%s]\n", ($7 == "" ? "(unassigned)" : $7), $4, $9, $8 }'
        continue
    fi

    mkdir -p "$proposals_dir"

    # --- _assignment.json ---
    json_path="$proposals_dir/_assignment.json"
    awk -F'\t' -v d="$td" '$6 ~ ("(^|,)" d "(,|$)") || $6 == ""' "$ASSIGNMENTS_TSV" | \
        jq -Rs --arg dom "$td" --arg now "$NOW" --arg total "$n_notes" --arg target "$n_target" \
               --arg fm "$n_fm" --arg kw "$n_kw" --arg cl "$n_claude" --arg unk "$n_unknown" '
        split("\n") | map(select(length > 0)) | map(split("\t")) |
        {
            generated_at: $now,
            domain: $dom,
            atomic_total: ($total | tonumber),
            target_count: ($target | tonumber),
            summary: { fm: ($fm | tonumber), kw: ($kw | tonumber), claude: ($cl | tonumber), unknown: ($unk | tonumber) },
            assignments: map({
                stem: .[2],
                title: .[3],
                sub: .[1],
                domains: (if .[5] == "" then [] else (.[5] | split(",")) end),
                chapter: (if .[6] == "" then null else .[6] end),
                method: .[7],
                confidence: (.[8] | tonumber),
                reason: .[9],
                tags: (if .[4] == "" then [] else (.[4] | split(",")) end)
            })
        }
        ' > "$json_path"
    echo "  wrote: $json_path"

    # --- _MOC.md.suggested ---
    moc_path="$proposals_dir/_MOC.md.suggested"
    chapter_ids=$(list_chapter_ids "$td")

    {
        echo "---"
        echo "title: \"$td - Map of Content\""
        echo "type: moc"
        echo "domain: $td"
        echo "generated_at: \"$NOW\""
        echo "generator: atomic-to-systemic-batch"
        echo "review_status: needs_review"
        echo "---"
        echo ""
        echo "# $td - Map of Content (suggested)"
        echo ""
        echo "> v6.0 仕様: 信頼度 $AUTO_ADOPT_THRESHOLD 以上の atomic のみ章割当を確定 (案 A)。"
        echo "> Detailed reasons: see \`_assignment.json\`"
        echo ""

        while IFS= read -r num; do
            [ -z "$num" ] && continue
            name=$(get_chapter_name "$td" "$num")
            [ -z "$name" ] && name="ch${num}"
            ch_key="${num}_${name}"
            echo "## $num $name"
            echo ""
            awk -F'\t' -v d="$td" -v ck="$ch_key" '
                $6 ~ ("(^|,)" d "(,|$)") && $7 == ck { printf "- [[%s]] - %s *(conf: %s)*\n", $3, $4, $9 }
            ' "$ASSIGNMENTS_TSV"
            echo ""
        done <<< "$chapter_ids"

        echo "## _unsorted_atomic (confidence < $AUTO_ADOPT_THRESHOLD or no domain hit)"
        echo ""
        echo "> 信頼度 $AUTO_ADOPT_THRESHOLD 未満で章割当を実施しなかった atomic (案 A: 「判断に困るものは作業しない」)。"
        echo ""
        awk -F'\t' -v d="$td" -v thr="$AUTO_ADOPT_THRESHOLD" '
            $6 ~ ("(^|,)" d "(,|$)") && ($7 == "" || ($9 + 0 < thr + 0)) {
                printf "- [[%s]] - %s *(domains: %s, conf: %s)*\n", $3, $4, ($6 == "" ? "(none)" : $6), $9
            }
        ' "$ASSIGNMENTS_TSV"
    } > "$moc_path"
    echo "  wrote: $moc_path"
done

# --- new-domain candidate file (when running all and not DryRun) ---
echo ""
echo "[3/3] Generating new-domain candidate file..."

if [ "$DOMAIN" = "all" ] && [ "$DRY_RUN" = "false" ]; then
    mkdir -p "$EVO_PATTERNS"
    cand_path="$EVO_PATTERNS/${YYYYMM}_新ドメイン候補.md"
    {
        echo "---"
        echo "title: \"${YYYYMM} 新ドメイン候補\""
        echo "type: new-domain-candidate"
        echo "month: $YYYYMM"
        echo "generated_at: \"$NOW\""
        echo "generator: atomic-to-systemic-batch"
        echo "review_status: needs_review"
        echo "---"
        echo ""
        echo "# ${YYYYMM} 新ドメイン候補 (D-6 / F-C1g)"
        echo ""
        echo "v6.0 仕様: 既存 4 ドメインで信頼度 $AUTO_ADOPT_THRESHOLD 未満となった atomic を集約し、new-domain-suggester バッチの入力とする。"
        echo ""
        echo "## 集約対象"
        echo ""
        awk -F'\t' -v thr="$AUTO_ADOPT_THRESHOLD" '
            ($6 == "" || ($9 + 0 < thr + 0)) {
                printf "- [[%s]] - %s\n", $3, $4
                printf "  - sub: %s, method: %s, confidence: %s\n", $2, $8, $9
                printf "  - domains: %s\n", ($6 == "" ? "(none)" : $6)
                printf "  - reason: %s\n", $10
                print ""
            }
        ' "$ASSIGNMENTS_TSV"
    } > "$cand_path"
    echo "  wrote: $cand_path"
fi

# --- log.md append ---
if [ "$DRY_RUN" = "false" ]; then
    printf '%s | atomic-to-systemic | v6.0 batch: notes=%s fm=%s kw=%s claude=%s unknown=%s threshold=%s domain=%s\n' \
        "$NOW" "$n_notes" "$n_fm" "$n_kw" "$n_claude" "$n_unknown" "$AUTO_ADOPT_THRESHOLD" "$DOMAIN" \
        >> "$LOG_FILE"
fi

echo ""
echo "=== atomic-to-systemic-batch.sh done ==="
exit 0
