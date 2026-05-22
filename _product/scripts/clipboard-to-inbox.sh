#!/bin/zsh
# clipboard-to-inbox.sh -- Save clipboard to raw/inbox/
# Hotkey: Ctrl+Alt+I (set up via Hammerspoon -- see inbox-hotkey-hammerspoon.lua)

VAULT="$HOME/Obsidian-Top"
INBOX="$VAULT/raw/inbox"

mkdir -p "$INBOX"

# Get clipboard content
CONTENT=$(pbpaste)

if [ -z "$(echo "$CONTENT" | tr -d '[:space:]')" ]; then
    osascript -e 'display notification "Clipboard is empty." with title "Obsidian Inbox"'
    exit 1
fi

# Timestamp
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M")

# Extract first non-empty line as title, strip markdown heading markers
FIRST_LINE=$(echo "$CONTENT" | grep -m1 '[^[:space:]]' | sed 's/^#*[[:space:]]*//')

# Sanitize for filename (max 40 chars)
SAFE_TITLE=$(echo "$FIRST_LINE" | tr '/\\:*?"<>|' '_' | sed 's/^_*//;s/_*$//' | cut -c1-40)
if [ -z "$SAFE_TITLE" ]; then
    SAFE_TITLE="untitled"
fi

FILENAME="${TIMESTAMP}_clip_${SAFE_TITLE}.md"
OUTPATH="$INBOX/$FILENAME"

printf '%s' "$CONTENT" > "$OUTPATH"

# macOS notification
osascript -e "display notification \"Saved: raw/inbox/$FILENAME\" with title \"Obsidian Inbox\""
