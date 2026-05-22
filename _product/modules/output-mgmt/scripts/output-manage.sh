#!/bin/bash
#
# output-manage.sh — Mac/Linux 版 output 配下メタデータ整理 (MVP)
#
# Description:
#   output/{YYYY-MM}/ 配下の成果物に対し、meta.md サイドカーの存在確認、
#   不在ファイルへのテンプレ生成を実施。PowerShell 版 output-manage.ps1 MVP。
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
OUTPUT_DIR="$VAULT/output"
LOG_FILE="$VAULT/log.md"

NOW=$(date '+%Y-%m-%d %H:%M')

echo "=== output-manage.sh (Mac) ==="

if [ ! -d "$OUTPUT_DIR" ]; then
    echo "No output/ dir."
    exit 0
fi

n_files=0
n_missing_meta=0
n_created=0

while IFS= read -r -d '' f; do
    [ -f "$f" ] || continue
    fname=$(basename "$f")
    # Skip meta files themselves
    case "$fname" in
        *_meta.md|meta.md) continue ;;
    esac
    n_files=$((n_files + 1))

    dir=$(dirname "$f")
    stem="${fname%.*}"
    meta="$dir/${stem}_meta.md"

    if [ ! -f "$meta" ]; then
        n_missing_meta=$((n_missing_meta + 1))
        # Create template
        cat > "$meta" <<EOF
---
title: ${stem}
artifact: ${fname}
created: $(date '+%Y-%m-%d')
status: draft
tags: []
---

# ${stem} — メタ

## 用途
（成果物の用途を記載）

## 関連
- 元データ:
- 元議論:
EOF
        n_created=$((n_created + 1))
        echo "  created meta: $meta"
    fi
done < <(find "$OUTPUT_DIR" -type f \( -name '*.pdf' -o -name '*.zip' -o -name '*.docx' -o -name '*.pptx' -o -name '*.xlsx' \) -print0 2>/dev/null)

echo ""
echo "  files: $n_files / missing_meta: $n_missing_meta / created: $n_created"

if [ "$n_created" -gt 0 ]; then
    printf '%s | output-manage | meta templates created: %s\n' "$NOW" "$n_created" >> "$LOG_FILE"
fi

echo "=== output-manage.sh done ==="
exit 0
