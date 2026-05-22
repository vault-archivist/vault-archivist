#!/bin/bash
#
# F-tags-backfill.command — Mac 版 tags 遡及付与ランチャー (BL-29)
#
# Usage examples:
#   ./F-tags-backfill.command                    # all candidates
#   ./F-tags-backfill.command --whatif           # dry-run
#   ./F-tags-backfill.command --limit 5          # max 5 notes
#   ./F-tags-backfill.command --class insights   # insights only
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== F-tags-backfill manual run (Mac) ==="
echo "Running: _product/modules/ingest/scripts/tags-backfill.sh"
echo ""

bash "$VAULT/_product/modules/ingest/scripts/tags-backfill.sh" "$@"
RC=$?

echo ""
echo "=== Done (exit code: $RC) ==="
echo ""
echo "Press Enter to close..."
read -r _
