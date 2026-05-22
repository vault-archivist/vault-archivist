#!/bin/bash
#
# git-daily-commit.sh — Mac/Linux 版 日次自動コミット
#
# Description:
#   Vault 配下の変更を 1 件にまとめて自動コミット（開発元のみ使用）。
#   PowerShell 版 git-daily-commit.ps1 と同等。
#
# Options:
#   --message MSG    コミットメッセージ（default: "Daily auto-commit (YYYY-MM-DD)"）
#   --push           push まで実行（default: しない）
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../.." && pwd)"

TODAY=$(date '+%Y-%m-%d')
MSG="Daily auto-commit ($TODAY)"
DO_PUSH=false

while [ $# -gt 0 ]; do
    case "$1" in
        --message) MSG="$2"; shift 2 ;;
        --push) DO_PUSH=true; shift ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
done

cd "$VAULT"

echo "=== git-daily-commit.sh (Mac) ==="

if [ -z "$(git status --short)" ]; then
    echo "  No changes."
    exit 0
fi

git status --short | head -20

echo ""
echo "Staging all changes..."
git add -A

echo "Committing..."
git commit -m "$MSG" 2>&1 | tail -3

if [ "$DO_PUSH" = "true" ]; then
    echo ""
    echo "Pushing..."
    git push 2>&1 | tail -3
fi

echo "=== git-daily-commit.sh done ==="
exit 0
