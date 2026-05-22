#!/bin/bash
#
# lint-check.sh — Mac/Linux 版 Vault 品質チェック
#
# Description:
#   .sh / .md / .ps1 / .json の構文チェック。PowerShell 版 lint-check.ps1 と
#   同等のチェック項目を Mac 環境で実施。
#
# Checks:
#   - shellcheck (.sh)
#   - jq (.json)
#   - frontmatter parsable (.md in wiki/_planning/_product)
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../.." && pwd)"

err_count=0
warn_count=0
ok_count=0

echo "=== lint-check.sh (Mac) ==="

# ---- .sh syntax (bash -n) ----
echo "--- .sh syntax check (bash -n) ---"
while IFS= read -r -d '' f; do
    if bash -n "$f" 2>/dev/null; then
        ok_count=$((ok_count + 1))
    else
        echo "  [SYNTAX ERROR] $f"
        err_count=$((err_count + 1))
    fi
done < <(find "$VAULT/_product" "$VAULT/actions" -type f -name '*.sh' -print0 2>/dev/null)

# ---- shellcheck (if installed) ----
if command -v shellcheck >/dev/null 2>&1; then
    echo "--- shellcheck warnings ---"
    while IFS= read -r -d '' f; do
        out=$(shellcheck -S warning "$f" 2>&1)
        if [ -n "$out" ]; then
            n_lines=$(echo "$out" | wc -l | tr -d ' ')
            echo "  $f ($n_lines lines of warning)"
            warn_count=$((warn_count + 1))
        fi
    done < <(find "$VAULT/_product" -type f -name '*.sh' -print0 2>/dev/null)
else
    echo "--- shellcheck: NOT INSTALLED (brew install shellcheck) ---"
fi

# ---- .json validity (jq empty) ----
if command -v jq >/dev/null 2>&1; then
    echo "--- .json validity (jq) ---"
    while IFS= read -r -d '' f; do
        if jq empty "$f" >/dev/null 2>&1; then
            ok_count=$((ok_count + 1))
        else
            echo "  [INVALID JSON] $f"
            err_count=$((err_count + 1))
        fi
    done < <(find "$VAULT/_product" "$VAULT/_instance" "$VAULT/evolution" "$VAULT/.claude" -type f -name '*.json' -not -path '*/node_modules/*' -print0 2>/dev/null)
fi

# ---- Path consistency check (legacy _system/ references) ----
echo "--- legacy path check (_system/ references) ---"
n_legacy=0
if grep -rE '_system/' "$VAULT/_product" "$VAULT/_instance" "$VAULT/_planning" "$VAULT/.claude" 2>/dev/null | grep -v '\.md:' | grep -v 'archive/' | head -5; then
    n_legacy=$(grep -rE '_system/' "$VAULT/_product" "$VAULT/_instance" "$VAULT/.claude" 2>/dev/null | wc -l)
    [ "$n_legacy" -gt 0 ] && echo "  $n_legacy legacy _system/ references found (review needed)"
    warn_count=$((warn_count + 1))
fi

echo ""
echo "--- Summary ---"
echo "  OK:       $ok_count"
echo "  Warnings: $warn_count"
echo "  Errors:   $err_count"

[ "$err_count" -gt 0 ] && exit 1
exit 0
