#!/bin/bash
#
# notify-toast.sh — Mac/Linux 版 通知トースト
#
# Description:
#   バッチ完了通知などを Mac の Notification Center に出す。osascript 利用。
#   PowerShell 版 notify-toast.ps1 と同等（PS は BurntToast 利用）。
#
# Usage:
#   ./notify-toast.sh "Title" "Message"
#   ./notify-toast.sh --title "Title" --message "Message" [--sound default]
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
#

set -u

TITLE="Obsidian Vault"
MSG=""
SOUND="default"

# Positional args first
if [ $# -ge 2 ] && [ "${1:0:2}" != "--" ]; then
    TITLE="$1"
    MSG="$2"
    shift 2
fi

while [ $# -gt 0 ]; do
    case "$1" in
        --title) TITLE="$2"; shift 2 ;;
        --message) MSG="$2"; shift 2 ;;
        --sound) SOUND="$2"; shift 2 ;;
        *) shift ;;
    esac
done

if [ -z "$MSG" ]; then
    echo "Usage: notify-toast.sh <title> <message>"
    exit 1
fi

# macOS の osascript で通知
if command -v osascript >/dev/null 2>&1; then
    if [ "$SOUND" = "none" ]; then
        osascript -e "display notification \"$MSG\" with title \"$TITLE\""
    else
        osascript -e "display notification \"$MSG\" with title \"$TITLE\" sound name \"$SOUND\""
    fi
elif command -v notify-send >/dev/null 2>&1; then
    # Linux fallback
    notify-send "$TITLE" "$MSG"
else
    # Plain echo fallback
    echo "[$TITLE] $MSG"
fi

exit 0
