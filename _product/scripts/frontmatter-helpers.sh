#!/bin/bash
#
# frontmatter-helpers.sh — Mac/Linux 版 frontmatter 操作共通ヘルパー
#
# Description:
#   YAML frontmatter の読み書きを bash で簡易実装。完全な YAML parser ではなく、
#   このプロジェクトで使われるパターン（scalar / list of strings）に限定。
#
#   PowerShell 版の Parse-Frontmatter / Serialize-Frontmatter / Quote-Yaml と
#   出力互換を目指す。
#
# Usage:
#   source ./frontmatter-helpers.sh
#   strip_frontmatter < input.md > output_body.md
#   extract_frontmatter < input.md > output_fm.yaml
#   quote_yaml_value "title with: colon"   # -> "title with: colon"
#   safe_name "Some Title: With / Special"  # -> "Some Title_ With _ Special"
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
#

set -u

# ---- Strip frontmatter: 入力 (stdin) の先頭 frontmatter (---\n...\n---\n) を除去
#      残りの本文を stdout に出す
strip_frontmatter() {
    awk '
        BEGIN { in_fm = 0; fm_ended = 0; line_num = 0 }
        {
            line_num++
            if (line_num == 1 && $0 == "---") {
                in_fm = 1
                next
            }
            if (in_fm && $0 == "---") {
                in_fm = 0
                fm_ended = 1
                next
            }
            if (in_fm) next
            print
        }
    '
}

# ---- Extract frontmatter: 入力 (stdin) の frontmatter のみを stdout に出す
#      (--- マーカーは含めない、純粋な YAML 部分のみ)
extract_frontmatter() {
    awk '
        BEGIN { in_fm = 0; line_num = 0 }
        {
            line_num++
            if (line_num == 1 && $0 == "---") {
                in_fm = 1
                next
            }
            if (in_fm && $0 == "---") {
                exit
            }
            if (in_fm) print
        }
    '
}

# ---- Has frontmatter: 入力ファイルが frontmatter を持つか判定
#      Args: $1 = file path
#      Returns: 0 = yes, 1 = no
has_frontmatter() {
    local file="$1"
    [ -f "$file" ] || return 1
    head -1 "$file" 2>/dev/null | grep -q '^---$' && \
        awk 'NR > 1 && /^---$/ { found=1; exit } END { exit !found }' "$file"
}

# ---- Quote YAML value: 必要なら "" でクォート + エスケープ
#      Args: $1 = value
#      Output: クォート済みの YAML 値
quote_yaml_value() {
    local s="$1"
    if [ -z "$s" ]; then
        printf '""'
        return
    fi
    # YAML 特殊文字を含む or 空白で始まる/終わる場合は要クォート
    if echo "$s" | grep -qE '[:"\[\]{}#&*>|!%@`,?]' || \
       [ "${s:0:1}" = "-" ] || \
       [ "${s:0:1}" = " " ] || \
       [ "${s: -1}" = " " ]; then
        # バックスラッシュとダブルクォートをエスケープ
        local escaped
        escaped=$(printf '%s' "$s" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')
        printf '"%s"' "$escaped"
    else
        printf '%s' "$s"
    fi
}

# ---- Safe name: ファイル名として安全な形に変換
#      `/` `:` `\` `*` `?` `<` `>` `|` をアンダースコアに置換
#      スペース連続を 1 つに圧縮
#      Args: $1 = title
#      Output: 安全なファイル名
safe_name() {
    local s="$1"
    # 禁止文字を _ に置換
    s=$(printf '%s' "$s" | sed -e 's/[\/:\\*?<>|]/_/g')
    # 連続する _ を 1 つに
    s=$(printf '%s' "$s" | sed -e 's/__\+/_/g')
    # 先頭末尾の _ を除去
    s=$(printf '%s' "$s" | sed -e 's/^_*//' -e 's/_*$//')
    # 40 文字で切る
    if [ "${#s}" -gt 40 ]; then
        s="${s:0:40}"
    fi
    printf '%s' "$s"
}

# ---- Get frontmatter field: frontmatter から指定キーの値を取り出す（scalar のみ）
#      Args: $1 = file path, $2 = key name
#      Output: 値（クォート除去済み）
get_fm_field() {
    local file="$1"
    local key="$2"
    [ -f "$file" ] || return 1
    extract_frontmatter < "$file" | awk -v key="$key" '
        $0 ~ "^" key ":[[:space:]]*" {
            sub("^" key ":[[:space:]]*", "")
            # remove trailing whitespace
            sub(/[[:space:]]+$/, "")
            # remove surrounding double-quotes or single-quotes (apostrophe \047)
            if (match($0, /^".*"$/)) { $0 = substr($0, 2, length($0)-2) }
            else if (match($0, /^\047.*\047$/)) { $0 = substr($0, 2, length($0)-2) }
            print
            exit
        }
    '
}

# ---- Set frontmatter field: frontmatter の指定キーを置換 (scalar のみ)
#      キーが無ければ末尾に追加
#      Args: $1 = file path, $2 = key, $3 = new value (raw, quote_yaml_value を呼ぶ前)
set_fm_field() {
    local file="$1"
    local key="$2"
    local value="$3"
    local quoted
    quoted=$(quote_yaml_value "$value")

    if ! has_frontmatter "$file"; then
        echo "ERROR: $file has no frontmatter" >&2
        return 1
    fi

    local tmp
    tmp=$(mktemp -t fm_set.XXXXXX) || return 1

    awk -v key="$key" -v quoted="$quoted" '
        BEGIN { in_fm = 0; fm_ended = 0; line_num = 0; found = 0 }
        {
            line_num++
            if (line_num == 1 && $0 == "---") {
                in_fm = 1
                print
                next
            }
            if (in_fm && $0 == "---" && !fm_ended) {
                in_fm = 0
                fm_ended = 1
                if (!found) {
                    print key ": " quoted
                }
                print
                next
            }
            if (in_fm && $0 ~ "^" key ":") {
                print key ": " quoted
                found = 1
                next
            }
            print
        }
    ' "$file" > "$tmp"

    mv "$tmp" "$file"
}

# スクリプトを直接実行した場合は使用方法を表示
# shellcheck disable=SC2128
if [ "${BASH_SOURCE[0]:-}" = "${0}" ]; then
    echo "=== frontmatter-helpers.sh ==="
    echo "YAML frontmatter 操作共通ヘルパー（source して使用）"
    echo ""
    echo "使用方法:"
    echo "  source ./frontmatter-helpers.sh"
    echo "  strip_frontmatter < note.md"
    echo "  value=\$(get_fm_field note.md title)"
    echo "  set_fm_field note.md review_status approved"
    echo "  quoted=\$(quote_yaml_value \"title with: colon\")"
    echo "  safe=\$(safe_name \"Some Title: With / Slash\")"
fi
