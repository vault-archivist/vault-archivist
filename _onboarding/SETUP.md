---
title: Vault Archivist Setup Menu
last-updated: 2026-05-15
---

# Vault Archivist Setup Menu

> [🇬🇧 English](SETUP.md) | [🇯🇵 日本語](SETUP.ja.md)

Adopter entry-point hub. Follow in order and you'll be running in as little as 30 minutes.

## 🚀 First-time users (essential)

1. [Quickstart (30 minutes)](quickstart.md) — start here
2. [Troubleshooting FAQ](troubleshooting.md) — when you're stuck

## 🖥 OS-specific detailed setup

- [Mac main environment](platform/setup-mac-main.md)
- [Windows initial setup](platform/windows-initial-setup.md)
- [iOS sync setup](platform/ios-initial-setup.md)

## 🔌 Recommended plugins

- [Claudian (Claude inside Obsidian)](plugins/claudian.md) ⭐ recommended
- [Dataview (queries & tables)](plugins/dataview.md)
- [Obsidian Git (auto-commit, master only)](plugins/obsidian-git.md)
- [Mindmap Nextgen (visualize hierarchy)](plugins/mindmap-nextgen.md)

## 🤖 Per-AI-tool guides

- [Claude Code (CLI)](ai-tools/claude-cli.md)
- [Claude Desktop Projects](ai-tools/claude-desktop-projects.md)
- [Claude Mobile](ai-tools/claude-mobile.md)
- [Automated new-user setup (paste into Claude Code)](ai-tools/new-user-setup.md)

## 🔧 Daily operation

- [Operations manual](operations-manual.md) (batch operation)
- [`actions/operations-menu.ja.md`](../actions/operations-menu.ja.md) — In-Obsidian batch hub (generated at runtime by `switch-to-master`)

## 💼 Master/Sub switching

When using multiple devices:
- Promote to master: double-click `_onboarding/switch-to-master.command` (Mac) / `_onboarding/switch-to-master.bat` (Win)
- Demote to sub: `_onboarding/switch-to-sub.command` / `_onboarding/switch-to-sub.bat`

Details: [Master Operation Policy](../_product/policies/master-operation-policy.md)

## 📂 Setup scripts (for reference)

Located in this folder:
- `setup-mac.command` — first-time Mac setup launcher
- `setup-windows.bat` — first-time Windows setup launcher
- `switch-to-master.command` / `switch-to-master.bat` — promote this machine to master
- `switch-to-sub.command` / `switch-to-sub.bat` — demote this machine to sub

> **Tip**: To make these scripts visible in Obsidian, enable Settings → Files & Links → "Detect all file extensions". Otherwise launch them from Finder / File Explorer.
