#!/bin/bash
#
# enable-modules.sh — Mac/Linux 版 モジュール有効化 CLI（採用者向け）
#
# Description:
#   採用者がどの任意モジュールを有効化するか選択する対話 CLI。
#   必須モジュール (core / ingest / launchers) は常時 ON。
#   選択結果は _instance/enabled-modules.json に書き込み、
#   有効モジュールについては _instance/modules/{module}/overrides/ を作成する。
#
#   無効化されたモジュールは _product/modules/ にディスク上は残るが、
#   ランチャー類は enabled-modules.json を参照して呼び出さない。
#
# Options:
#   --non-interactive  プロンプトをスキップしてデフォルト（任意モジュール全有効）で実行
#   --vault PATH       Vault ルート（既定: <Vault>/_product/scripts/../..）
#
# Author: Vault Archivist Project
# Created: 2026-05-12 (BL-9 Mac 対応)
# Updated: 2026-05-22 (BL-9 Mac/Win parity: Y/n + --non-interactive + enabled-modules.json)
#

set -u
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VAULT_DEFAULT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# ---- arg parse ----
NON_INTERACTIVE=false
VAULT="$VAULT_DEFAULT"
while [ $# -gt 0 ]; do
    case "$1" in
        --non-interactive) NON_INTERACTIVE=true; shift ;;
        --vault)           VAULT="$2"; shift 2 ;;
        -h|--help)
            sed -n '1,25p' "$0"
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 2
            ;;
    esac
done

MODULES_DIR="$VAULT/_product/modules"
INSTANCE_DIR="$VAULT/_instance"
INSTANCE_MODULES="$INSTANCE_DIR/modules"
CFG_PATH="$INSTANCE_DIR/enabled-modules.json"

# ---- Module definitions (must match enable-modules.ps1) ----
REQUIRED=("core" "ingest" "launchers")

# OPTIONAL entries: "key|label" (default-on for all in v1.0)
OPTIONAL=(
    "wikilink|Auto wikilink construction across atomic notes"
    "atomic-to-systemic|Promote atomic notes to systemic chapters"
    "obsidian-comments|%% @claude:... %% comment-driven updates"
    "periodic-review|Periodic review batch"
    "quarantine-review|Triage raw/.quarantine/ confidential-candidate items"
    "output-mgmt|Output state-management with meta.md"
    "handoff|Multi-device Claude task handoff via shared templates"
    "rules-mirror|.claude/rules <-> _product/rules SSoT mirror"
)

echo "=== enable-modules (Mac/Linux) ==="
echo "Vault: $VAULT"
echo ""

# ---- Dependency check ----
echo "--- Dependency check ---"
for tool in claude jq pandoc; do
    if command -v "$tool" >/dev/null 2>&1; then
        echo "  [OK] $tool: $(command -v "$tool")"
    else
        echo "  [MISSING] $tool"
    fi
done
echo ""

# ---- Required listing ----
echo "Required modules (always enabled):"
SELECTED=()
for r in "${REQUIRED[@]}"; do
    echo "  [*] $r"
    SELECTED+=("$r")
done
echo ""

# ---- Optional selection ----
if [ "$NON_INTERACTIVE" = "true" ]; then
    echo "Non-interactive mode: enabling all optional modules (default policy)."
    for entry in "${OPTIONAL[@]}"; do
        key="${entry%%|*}"
        SELECTED+=("$key")
    done
else
    echo "Optional modules - answer Y/N (Enter accepts default in [brackets]):"
    echo ""
    for entry in "${OPTIONAL[@]}"; do
        key="${entry%%|*}"
        label="${entry#*|}"
        # v1.0 default = Y for all
        printf "  %s - %s  [Y/n] " "$key" "$label"
        read -r ans
        ans="$(printf '%s' "$ans" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
        if [ -z "$ans" ] || [ "$ans" = "y" ] || [ "$ans" = "yes" ]; then
            SELECTED+=("$key")
        fi
    done
fi

echo ""
echo "Selected modules:"
for s in "${SELECTED[@]}"; do
    echo "  + $s"
done
echo ""

# ---- Persist to _instance/enabled-modules.json ----
mkdir -p "$INSTANCE_DIR"
# Build JSON manually (avoid jq hard dep)
TS="$(date '+%Y-%m-%dT%H:%M:%S')"
{
    printf '{\n'
    printf '  "_comment": "Module enablement registry. See _product/scripts/enable-modules.sh.",\n'
    printf '  "schema_version": "1.0",\n'
    printf '  "updated": "%s",\n' "$TS"
    printf '  "required": ['
    first=1
    for r in "${REQUIRED[@]}"; do
        if [ $first -eq 1 ]; then first=0; else printf ', '; fi
        printf '"%s"' "$r"
    done
    printf '],\n'
    printf '  "enabled": ['
    first=1
    for s in "${SELECTED[@]}"; do
        if [ $first -eq 1 ]; then first=0; else printf ', '; fi
        printf '"%s"' "$s"
    done
    printf ']\n'
    printf '}\n'
} > "$CFG_PATH"
echo "Wrote: $CFG_PATH"

# ---- Seed _instance/modules/{module}/overrides/ for enabled modules ----
mkdir -p "$INSTANCE_MODULES"
for m in "${SELECTED[@]}"; do
    # core is shared infra, not a per-instance module dir
    if [ "$m" = "core" ]; then continue; fi
    mod_dir="$INSTANCE_MODULES/$m"
    overrides_dir="$mod_dir/overrides"
    mkdir -p "$overrides_dir"
done

# ---- log.md append ----
LOG_PATH="$VAULT/log.md"
if [ -f "$LOG_PATH" ]; then
    stamp="$(date '+%Y-%m-%d %H:%M')"
    line="$stamp | enable-modules | enabled=$(IFS=','; echo "${SELECTED[*]}")"
    echo "$line" >> "$LOG_PATH"
fi

echo ""
echo "Done. Disabled modules remain in _product/modules/ but are not invoked."
exit 0
