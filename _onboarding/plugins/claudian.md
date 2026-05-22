# Vault Archivist — Claudian Setup (with BRAT)

**Purpose**: Install and configure the recommended Claudian plugin (including the prerequisite BRAT setup)

> Claudian is the primary integration plugin for invoking Claude Code from inside Obsidian. It powers Vault Archivist's "talk to AI and recall past knowledge" experience.

**Audience**: Users who want to use Claude Code inside Obsidian
**Created**: 2026-05-09

---

## What it does

Claudian is a full-agent plugin that launches Claude Code CLI from inside Obsidian. It embeds the Claude Code SDK so file operations, bash commands, search, and multi-step work run autonomously from the plugin UI. Ideal for users who want to reference and edit wiki knowledge without leaving Obsidian.

Claudian is a beta plugin not listed in Obsidian Community Plugins, so it is installed via **BRAT (Beta Reviewer's Auto-update Tool)**. This guide includes the BRAT setup. BRAT is treated as a prerequisite for Claudian, not as an independent recommended plugin.

## Prerequisites

- This vault is up and running (core modules installed)
- Claude Code CLI installed (verify with `claude --version`)
- Claude Code CLI signed in with Max-plan OAuth (in Terminal: launch `claude` → `/login`). API-key usage is out of scope.

## Procedure

### Step 1: Install BRAT

1. Obsidian Settings → Community plugins → Browse
2. Search for `BRAT`
3. Click **Obsidian42 - BRAT** by `TfTHacker`
4. Install → Enable

### Step 2: Add Claudian via BRAT

1. Settings → open **BRAT** in the left sidebar
2. In the `Beta Plugin List` section, click **Add Beta Plugin**
3. Enter `YishenTu/claudian` in the input
4. Click **Add Plugin** → download and install proceed automatically
5. After install, go back to Settings → Community plugins and toggle Claudian's Enable to ON

### Step 3: Initial Claudian settings

Settings → open **Claudian** in the left sidebar. Three tabs: "General / Claude / Codex". The Codex tab is for OpenAI Codex CLI and is not used in this guide.

In the **Claude** tab, set:

| Section | Item | Recommended |
|---|---|---|
| Setup | Language | Japanese (or English) |
| Setup | Claude CLI path | empty (auto-detect via `which claude` / `where claude`) |
| Security | Safe mode | `acceptEdits` |
| Security | Load user Claude settings (`~/.claude/settings.json`) | ON |
| Models | Opus 1M context window | OFF |
| Models | Sonnet 1M context window | OFF |
| Models | Custom models | `claude-opus-4-6`, `claude-opus-4-6[1m]`, `claude-opus-4-5-20251101` (add as needed) |

Details in `_instance/プラグイン定義書.md` §6.

### Step 4: Smoke test

1. Open the chat panel via the Claudian ribbon icon (or `Ctrl+P` → `Claudian: Open chat`)
2. Send a test message and verify a response
3. If you see `authentication_failed Not logged in · Please run /login`: launch `claude` in Terminal → `/login` → re-authenticate with Max plan OAuth

## Key settings (summary)

Keep these aligned with `_instance/プラグイン定義書.md` §6. Both devices should hold the same settings (that ledger is the single source of truth).

## Cross-device sync behavior

| Device | Behavior |
|---|---|
| Windows | Plugin body (`.obsidian/plugins/claudian/`) synced via Remotely Save. `data.json` is transient UI state. |
| Mac | Same as Windows. Due to PATH differences between Obsidian's GUI shell environment, Claude CLI auto-detection can fail. If so, specify the full path in the Claude CLI path field. |
| iOS | Not supported (`isDesktopOnly: true`, desktop-only feature) |

**Operation rule**: If you use Claudian on one device immediately after another, the vault state may be stale (Remotely Save syncs at 5-min intervals). Wait for sync completion before operating. Note this is an exception to the single-master-write principle.

## References

- Planning doc: `_planning/specs/05-operations.md` §5.6 recommended plugins
- Plugin ledger: `_instance/プラグイン定義書.md` §6 Claudian, §7 obsidian42-brat
- Related rules: `.claude/rules/wikilink.md` (wikilink-batch is implemented as a PowerShell batch, not via Claudian)
