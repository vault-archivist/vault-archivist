#!/usr/bin/env bash
# setup-from-product.sh — Mac/Linux placeholder for BL-9-2.
#
# Win-first policy: the canonical implementation is setup-from-product.ps1.
# This shell script provides a minimal directory scaffold so that adopters
# on Mac/Linux can at least extract the zip and have a usable Vault root.
# Full feature parity (master.json generation, onboarding launch, optional
# protect step) is tracked as a follow-up.
#
# Usage:
#   bash _product/scripts/setup-from-product.sh [VAULT_PATH]
#
# Author: Vault Archivist Project
# Created: 2026-05-05 (BL-9)

set -euo pipefail

if [[ "${1:-}" != "" ]]; then
  VAULT="$1"
else
  SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
  VAULT="$( cd "${SCRIPT_DIR}/../.." && pwd )"
fi

if [[ ! -d "${VAULT}/_product" ]]; then
  echo "ERROR: _product/ not found under ${VAULT}." >&2
  echo "Extract the product zip into your Vault directory first." >&2
  exit 1
fi

echo "=== setup-from-product (sh placeholder) ==="
echo "Vault: ${VAULT}"
echo ""

DIRS=(
  "_instance"
  "_instance/modules/periodic-review"
  "_instance/policies-override"
  "raw/inbox"
  "raw/dialogue"
  "raw/archive/email" "raw/archive/web" "raw/archive/meetings"
  "raw/archive/files" "raw/archive/voice" "raw/archive/misc"
  "raw/.quarantine"
  "workspace/memos/daily" "workspace/memos/scratch"
  "workspace/files" "workspace/projects"
  "wiki/_unsorted"
  "wiki/atomic/analysis" "wiki/atomic/decisions" "wiki/atomic/insights"
  "wiki/systemic/ai" "wiki/systemic/project-management"
  "wiki/systemic/career-development" "wiki/systemic/core-skills"
  "wiki/assets"
  "output/archive" "output/distribution"
  "evolution/feedback" "evolution/patterns" "evolution/promoted"
  ".claude/rules"
  "prompts"
  ".processed"
)

created=0
for d in "${DIRS[@]}"; do
  if [[ ! -d "${VAULT}/${d}" ]]; then
    mkdir -p "${VAULT}/${d}"
    created=$((created + 1))
    echo "  + ${d}"
  fi
done

echo "Directories: ${created} created"
echo ""

# Minimal master.json if missing.
MASTER="${VAULT}/_instance/master.json"
if [[ ! -f "${MASTER}" ]]; then
  HOSTNAME_VAL="$(hostname 2>/dev/null || echo unknown-host)"
  NOW="$(date +%Y-%m-%dT%H:%M:%S)"
  cat > "${MASTER}" <<EOF
{
  "_comment": "Adopter master.json initialized by setup-from-product.sh (BL-9-2 placeholder).",
  "schema_version": "1.0",
  "current_master": {
    "hostname": "${HOSTNAME_VAL}",
    "os": "Mac",
    "claim_time": "${NOW}",
    "last_active": "${NOW}"
  },
  "planned_master": {
    "os": "Mac",
    "note": "First-run device on Mac/Linux. Switch to Windows-master if intended.",
    "planned_date": "$(date +%Y-%m-%d)"
  },
  "history": [
    {
      "event": "vault_initialized_from_product",
      "host": "Mac (${HOSTNAME_VAL})",
      "timestamp": "${NOW}",
      "note": "Initialized via setup-from-product.sh placeholder."
    }
  ]
}
EOF
  echo "  + _instance/master.json"
fi

# Set attachmentFolderPath in .obsidian/app.json (additive, preserves existing keys)
# Vault Archivist default: workspace/attachments/ (so pasted images don't pollute Vault root)
APP_JSON_DIR="${VAULT}/.obsidian"
APP_JSON="${APP_JSON_DIR}/app.json"
mkdir -p "${APP_JSON_DIR}"
if command -v python3 >/dev/null 2>&1; then
    python3 - <<PYEOF
import json, os
path = "${APP_JSON}"
try:
    with open(path) as f: data = json.load(f)
except (FileNotFoundError, json.JSONDecodeError):
    data = {}
if "attachmentFolderPath" not in data:
    data["attachmentFolderPath"] = "workspace/attachments"
    with open(path, "w") as f: json.dump(data, f, indent=2)
    print("  + .obsidian/app.json (attachmentFolderPath set to workspace/attachments)")
else:
    print("  = .obsidian/app.json (attachmentFolderPath already set, left untouched)")
PYEOF
elif [[ ! -f "${APP_JSON}" ]]; then
    printf '{"attachmentFolderPath": "workspace/attachments"}\n' > "${APP_JSON}"
    echo "  + .obsidian/app.json (minimal, python3 not available)"
fi

# Ensure workspace/attachments/ directory exists
mkdir -p "${VAULT}/workspace/attachments"

# Patch CLAUDE.md L11-13 example Vault paths with the actual paths
# (eliminates LLM token waste from Claude guessing wrong Vault paths)
CLAUDE_MD="${VAULT}/CLAUDE.md"
if [[ -f "${CLAUDE_MD}" ]]; then
    USERNAME_VAL="$(whoami 2>/dev/null || echo user)"
    VAULT_NAME="$(basename "${VAULT}")"
    # Mac line: - Mac: `/Users/{username}/Obsidian-Top/`
    # Win line: - Windows: `C:\Users\{username}\Obsidian-Top\`
    # Replace if the placeholder pattern is still present
    if grep -q '`/Users/{username}/' "${CLAUDE_MD}" 2>/dev/null; then
        # Use a different sed delimiter (#) because the path contains slashes
        sed -i.bak \
            -e "s#\`/Users/{username}/[^/]*/\`#\`/Users/${USERNAME_VAL}/${VAULT_NAME}/\`#g" \
            -e "s#\`C:\\\\Users\\\\{username}\\\\[^\\\\]*\\\\\`#\`C:\\\\Users\\\\${USERNAME_VAL}\\\\${VAULT_NAME}\\\\\`#g" \
            "${CLAUDE_MD}"
        rm -f "${CLAUDE_MD}.bak"
        echo "  ~ CLAUDE.md (example Vault paths replaced with actual: ${VAULT_NAME})"
    fi
fi

# Append to log.md
LOG="${VAULT}/log.md"
[[ -f "${LOG}" ]] || printf "# Vault log\n" > "${LOG}"
printf "%s | setup | setup-from-product.sh completed on %s\n" \
  "$(date '+%Y-%m-%d %H:%M')" "${HOSTNAME_VAL:-unknown}" >> "${LOG}"

ONBOARDING="${VAULT}/_onboarding/ai-tools/new-user-setup.ja.md"
echo ""
if [[ -f "${ONBOARDING}" ]]; then
  echo "Onboarding doc: ${ONBOARDING}"
  echo "Open it in Obsidian or your editor to continue."
fi

echo ""
echo "=== Setup complete (sh placeholder) ==="
echo "NOTE: For full feature parity (read-only protection, onboarding"
echo "      launch, automatic Obsidian open), use the Windows version."
