#!/bin/bash
# setup-mac.command — Mac 初回セットアップ + マスター/サブ選択
# 実行: Finder でダブルクリック（事前に chmod +x 実施済み）
# 配置: _onboarding/setup-mac.command (Vault root から見て 1 階層下)

set -u
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
VAULT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "========================================="
echo "Vault Archivist - Mac Setup"
echo "========================================="
echo "This machine: $(hostname)"
echo ""

# Step 1: 基本セットアップ
echo "[1/2] Running base setup-new-device.sh..."
bash "$VAULT_DIR/_product/scripts/setup-new-device.sh"
echo ""

# Step 2: マスター/サブ選択
echo "[2/2] Master/Sub mode selection"
echo ""
echo "This machine can be set up as:"
echo "  M = Master  (run batches here, primary device for ingest/review/etc.)"
echo "  S = Sub     (read-only viewing, no batch launchers)"
echo "  Q = Quit    (skip mode selection, configure later via switch-to-master.command / switch-to-sub.command)"
echo ""
read -p "Choose M/S/Q: " MODE

case "$MODE" in
    M|m)
        echo ""
        echo "Applying MASTER mode..."
        bash "$VAULT_DIR/_product/scripts/apply-master-mode.sh"
        ;;
    S|s)
        echo ""
        echo "Applying SUB mode..."
        bash "$VAULT_DIR/_product/scripts/apply-sub-mode.sh"
        ;;
    *)
        echo "Mode selection skipped. Run switch-to-master.command or switch-to-sub.command later."
        ;;
esac

echo ""
echo "========================================="
echo "Next steps (manual):"
echo "  1. brew install jq coreutils pandoc shellcheck"
echo "  2. Install Claude CLI, then: claude /login"
echo "  3. Obsidian で Vault を開く"
echo "  4. Remotely Save プラグイン導入 + OneDrive 接続"
echo "  5. Remotely Save の 'Regex of paths to ignore' に 'actions/' を追加"
echo "  6. ~/.claude/CLAUDE.md は base setup で patch 済み"
echo ""
echo "See _onboarding/platform/setup-mac-main.ja.md for full details."
echo "========================================="

# Keep terminal open
read -p "Press Enter to close..." _
