#!/bin/zsh
# send-to-inbox.sh -- Copy selected files to Obsidian inbox
# Used by Finder Quick Action (Automator)
#
# Vault root is auto-detected from the script's own path:
#   <vault>/_product/scripts/send-to-inbox.sh
# so this script works regardless of the vault folder name (no hardcoded "Obsidian-Top").

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/../.." && pwd)"
INBOX="$VAULT/raw/inbox"

if [ ! -d "$VAULT/_product" ]; then
    osascript -e "display notification \"Vault root not found (expected at $VAULT). Aborting.\" with title \"Obsidian Inbox\""
    exit 1
fi

mkdir -p "$INBOX"

if [ "$#" -eq 0 ]; then
    osascript -e "display notification \"No files passed in. Right-click a file in Finder and choose 'Send to Obsidian Inbox'.\" with title \"Obsidian Inbox\""
    exit 1
fi

count=0
for f in "$@"; do
    if [ ! -e "$f" ]; then
        continue
    fi
    basename=$(basename "$f")
    dest="$INBOX/$basename"
    cp "$f" "$dest"
    count=$((count + 1))
done

if [ "$count" -gt 0 ]; then
    osascript -e "display notification \"Saved $count file(s) to $INBOX\" with title \"Obsidian Inbox\""
else
    osascript -e "display notification \"No files copied (input did not contain valid file paths).\" with title \"Obsidian Inbox\""
fi
