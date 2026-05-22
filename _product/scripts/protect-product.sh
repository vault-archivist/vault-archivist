#!/usr/bin/env bash
# protect-product.sh — Apply or remove read-only on _product/ subtree (Mac/Linux)
# Usage: ./protect-product.sh [--unlock]
# Created: 2026-05-04

set -euo pipefail

VAULT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PRODUCT="$VAULT/_product"

if [ ! -d "$PRODUCT" ]; then
    echo "ERROR: _product/ not found at $PRODUCT" >&2
    exit 1
fi

UNLOCK=0
if [ "${1:-}" = "--unlock" ]; then
    UNLOCK=1
fi

if [ "$UNLOCK" -eq 1 ]; then
    echo "=== protect-product: UNLOCK (remove read-only) ==="
    echo "Target: $PRODUCT"
    find "$PRODUCT" -type f -exec chmod u+w {} \;
    count=$(find "$PRODUCT" -type f | wc -l)
    echo "Processed $count file(s)."
    echo "Read-only removed. _product/ is now editable."
else
    echo "=== protect-product: LOCK (apply read-only) ==="
    echo "Target: $PRODUCT"
    find "$PRODUCT" -type f -exec chmod a-w {} \;
    count=$(find "$PRODUCT" -type f | wc -l)
    echo "Processed $count file(s)."
    echo "Read-only applied. _product/ is now write-protected at OS level."
    echo "To allow manufacturer updates: ./protect-product.sh --unlock"
fi
