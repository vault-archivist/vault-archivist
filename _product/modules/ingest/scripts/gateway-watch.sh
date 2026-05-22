#!/bin/bash
# gateway-watch.sh -- ~/Obsidian-Inbox/ のファイルを raw/inbox/ に移動する (Mac/Linux)
#
# Description:
#   Win 版 gateway-watch.ps1 と等価の単発実行版 (2026-05-13 設計統一)。
#   呼出元 (1-ingest.command, C-gateway.command) は本スクリプトを 1 回実行して即終了させる。
#   常駐動作は launchd の StartInterval (com.obsidian.gateway-watch.plist 参照) で定期実行する設計。
#
# 機能:
#   - ~/Obsidian-Inbox/ 直下のファイル (ディレクトリ除く) を raw/inbox/ へ移動
#   - 移動先で同名ファイルが存在する場合は foo_1.md, foo_2.md... と連番付与で衝突回避
#   - 移動毎に log.md に追記
#   - 終了時に移動件数を stdout に出力
#
# Author: Vault Archivist Project
# Updated: 2026-05-13 (Phase 2 移植時の while ループ常駐型を Win 整合の単発実行型に修整、bash 互換化)

set -u

VAULT="$HOME/Obsidian-Top"
GATEWAY="$HOME/Obsidian-Inbox"
INBOX="$VAULT/raw/inbox"
LOG_FILE="$VAULT/log.md"

# 重複しないファイル名を返す (foo.md が既存なら foo_1.md, foo_2.md...)
unique_dest() {
    local dir="$1"
    local name="$2"
    local p="$dir/$name"
    if [ ! -e "$p" ]; then
        echo "$p"
        return 0
    fi
    local base ext
    if [[ "$name" == *.* ]]; then
        base="${name%.*}"
        ext=".${name##*.}"
    else
        base="$name"
        ext=""
    fi
    local i=1
    while :; do
        p="$dir/${base}_${i}${ext}"
        if [ ! -e "$p" ]; then
            echo "$p"
            return 0
        fi
        i=$((i + 1))
    done
}

# Gateway / Inbox を確保
mkdir -p "$GATEWAY" "$INBOX"

# 空マッチを許容 (zsh の `*(N)` 相当)
shopt -s nullglob

today=$(date "+%Y-%m-%d")
now=$(date "+%H:%M")
count=0

for f in "$GATEWAY"/*; do
    [ -f "$f" ] || continue  # ディレクトリは除外
    basename_f=$(basename "$f")
    dest=$(unique_dest "$INBOX" "$basename_f")
    if mv "$f" "$dest" 2>/dev/null; then
        dest_name=$(basename "$dest")
        echo "$today $now | gateway | $dest_name -> raw/inbox/" >> "$LOG_FILE"
        count=$((count + 1))
    else
        echo "ERROR: failed to move $f -> $dest" >&2
    fi
done

echo "gateway-watch: $count file(s) moved to inbox."
exit 0
