#!/bin/zsh
# rules-mirror-pull.sh -- _product/modules/rules-mirror/source/ -> .claude/rules/ unidirectional pull (§4.5.8)
# Mirrors _product/modules/rules-mirror/source/*.md to .claude/rules/*.md (hash-diff only)
# Mac/iOS read-only consumer; Master PC (Win) writes via rules-mirror-push.ps1
#
# Usage:
#   /bin/zsh $HOME/Obsidian-Top/_product/modules/rules-mirror/mac/rules-mirror-pull.sh
#
# Exit codes:
#   0 = success (copied 0..N files)
#   1 = source dir missing (rules-mirror/ not synced yet)

set -euo pipefail

VAULT="$HOME/Obsidian-Top"
SRC="${VAULT}/_product/modules/rules-mirror/source"
DST="${VAULT}/.claude/rules"
LOG="${VAULT}/log.md"

sha256_of() {
  # macOS shasum returns "<hash>  <path>"; print uppercase hash to align with PowerShell Get-FileHash output style
  if [[ ! -f "$1" ]]; then
    echo ""
    return 0
  fi
  shasum -a 256 "$1" | awk '{print toupper($1)}'
}

# Ensure destination exists
if [[ ! -d "$DST" ]]; then
  mkdir -p "$DST"
fi

# Validate source
if [[ ! -d "$SRC" ]]; then
  echo "Warning: Source rules-mirror dir not found: $SRC" >&2
  echo "  (Remotely Save may not have synced yet, or master PC has not run push)" >&2
  exit 1
fi

copied=0
skipped=0
now="$(date '+%Y-%m-%d %H:%M')"

# Iterate over *.md in SRC (no subdirectories, mirrors Win-side spec)
# Use null-delimited find for safety against unusual filenames
while IFS= read -r -d '' src_file; do
  fname="$(basename "$src_file")"
  dst_file="${DST}/${fname}"

  src_hash="$(sha256_of "$src_file")"
  dst_hash="$(sha256_of "$dst_file")"

  if [[ "$src_hash" != "$dst_hash" ]]; then
    cp -f "$src_file" "$dst_file"
    echo "  [PULL] ${fname}  (sha256: ${src_hash:0:12}...)"
    # Append to log.md only on change (matches Win-side behavior)
    printf '%s | rules-mirror | pull: _product/modules/rules-mirror/source/%s -> .claude/rules/%s\n' "$now" "$fname" "$fname" >> "$LOG"
    copied=$((copied + 1))
  else
    skipped=$((skipped + 1))
  fi
done < <(find "$SRC" -maxdepth 1 -type f -name '*.md' -print0)

echo ""
echo "rules-mirror-pull: copied=${copied} skipped=${skipped} (src=${SRC}, dst=${DST})"
