# New-User Setup Guide (Claude-Automated)

**Audience**: Users introducing this Second Brain system to a new environment
**Approach**: Minimize manual work; let Claude Code drive the setup interactively
**Estimated time**: ~30 min manual GUI + ~10 min Claude automation

---

## Overview

Setup has two layers.

| Layer | Content | Who does it |
|---|---|---|
| **Manual GUI** | App installation, OAuth, Obsidian plugin operations | The user |
| **Automation** | Config file generation, CLAUDE.md placement, smoke test (MCP optional) | Claude Code |

> **About MCP filesystem connection**: Claude Code (CLI) and Claudian (Obsidian plugin) read/write the vault directly via built-in tools, so MCP is unnecessary. MCP setup (advanced) is only required when you want to write to the vault from **Claude Desktop App's Cowork / Chat** features. Steps 2–3 in this guide cover that advanced setup; decide whether to perform them based on need.

---

## Phase A: Manual GUI (complete first)

### A-1. Install required apps

**Windows:**
```powershell
winget install --id Obsidian.Obsidian --accept-source-agreements --accept-package-agreements
winget install --id Anthropic.Claude --accept-source-agreements --accept-package-agreements
winget install --id OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
```

**Mac:**
```bash
brew install --cask obsidian
brew install --cask claude
brew install node
```

**iOS:** Install "Obsidian - Connected Notes" from the App Store.

### A-2. Open the vault in Obsidian

1. Launch Obsidian → **"Open folder as vault"**
2. Select `~/Obsidian-Top/` (Mac) or `C:\Users\{username}\Obsidian-Top\` (Windows)
3. Open as an empty vault (content will sync later)

### A-3. Remotely Save plugin + OneDrive authentication

Obsidian Settings → Community plugins → Browse → install and enable `Remotely Save`.

**⚠ Important: configure these Advanced Settings BEFORE Auth (v1.7 lesson)**

Advanced Settings:
- Sync Direction: `Incremental Pull And Delete`
- Abort Sync If Modification Above Percentage: `100`
- Sync _ Files Or Folders: `Enable`
- Sync Config Dir: `Enable`

Then Auth → authenticate with your personal OneDrive account.

### A-4. Verify OneDrive folder name

Open https://onedrive.live.com and verify the root has an `Apps` (English) folder. If it shows as `アプリ`, rename to English (known issue in Japanese locale).

### A-5. Install Claude Code and log in

```bash
npm install -g @anthropic-ai/claude-code
claude login   # Browser opens for Anthropic account auth
```

---

## Phase B: Let Claude Code automate

Once Phase A is complete, open a terminal in the vault directory, launch Claude Code, and paste the prompt below.

```bash
cd ~/Obsidian-Top      # Mac
cd %USERPROFILE%\Obsidian-Top   # Windows PowerShell
claude
```

### Setup instruction prompt to paste into Claude Code

---

```
You are responsible for setting up a new device for my Second Brain system (Obsidian × Claude).
Execute the following steps in order. Report results after each step before moving on.

## Tasks to perform

### 1. Remotely Save initial sync (download from OneDrive)
- Assume Obsidian is already running and Remotely Save is installed
- Tell the user "click the cloud icon in Obsidian and run initial sync"
- Wait for the user to confirm sync completion
- After sync: instruct the user to change Advanced Settings → Sync Direction to `Bidirectional` and Abort back to `50`

### 2. MCP server registration (for Claude Code, **Optional / usually not needed**)

> **Skip this step in principle**. Claude Code reads/writes the vault directly via its built-in Read/Write/Edit/Bash tools, so MCP filesystem is not required. This step only matters in special cases where you want to force MCP-based access.

If skipping: report "Step 2 skipped (Claude Code doesn't need MCP)" and proceed to Step 3.

Only when performing:
- Detect OS and obtain the full npx path:
  - Mac: `which npx`
  - Windows: `where npx`
- Run `claude mcp add -s user obsidian-wiki -- {npx-full-path} -y @modelcontextprotocol/server-filesystem {vault-path}`
- Confirm Connected with `claude mcp list`

### 3. Create Claude Desktop MCP config (**Optional / only for Cowork/Chat use**)

> **Only perform this when you want to write to the vault from Claude Desktop App's Cowork / Chat features**.
> - If Claude Desktop is read-only / copy-paste is OK → skip
> - If you want Cowork / Chat "save this" to write to vault → perform

If skipping: report "Step 3 skipped (without MCP, Desktop Chat uses copy-paste)" and proceed to Step 4.

Only when performing:
- Detect OS and determine the config path:
  - Mac: `~/Library/Application Support/Claude/claude_desktop_config.json`
  - Windows (regular): `%APPDATA%\Claude\claude_desktop_config.json`
  - Windows MSIX: `%LOCALAPPDATA%\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Roaming\Claude\claude_desktop_config.json`
  - MSIX detection: check whether the above paths exist; use the one that does
- If the file exists, add only the `mcpServers` block (preserve existing `preferences`)
- If not, create with only `mcpServers`
- Tell the user to restart Claude Desktop

### 4. Place global CLAUDE.md
- Append the following vault reference block to `~/.claude/CLAUDE.md` (Mac) or `%USERPROFILE%\.claude\CLAUDE.md` (Windows) (preserve existing content):

```markdown
## Knowledge base: Second Brain (LLM-Wiki)

- **Vault Path**: {absolute path to the vault}
- Refer to the vault's `index.md` first when answering questions
- Detailed rules: {vault-path}/CLAUDE.md
```

### 5. Update master.json
- Update `_instance/master.json` `current_master` with the current hostname / OS / timestamp

### 6. Smoke test
- Read `_instance/master.json` with the Read tool and display its contents (built-in Read works; MCP not needed)
- Read `index.md` to confirm vault structure
- Only if Step 3 was performed: tell the user "restart Claude Desktop and in a new chat ask 'show me the contents of _instance/master.json'"

### 7. Record in log.md
- Record completion of this setup in log.md

When all is done, report "setup complete".
```

---

## Phase C: Verification checklist

After Claude reports completion, verify manually:

- [ ] `_product/`, `_instance/`, `_planning/`, `raw/`, `wiki/` are visible in Obsidian's file tree
- [ ] Launching Claude Code and running `Read _instance/master.json` succeeds (no MCP)
- [ ] `_instance/master.json` records your hostname
- [ ] (If Step 2 performed) `claude mcp list` shows obsidian-wiki as `✓ Connected`
- [ ] (If Step 3 performed) After Claude Desktop restart, Cowork / Chat can read/write the vault

---

## iOS additional setup (optional)

For iOS viewing / inbox writing, see the separate guide:
→ `_onboarding/platform/ios-initial-setup.md`

---

## Troubleshooting

| Symptom | Cause | Action |
|---|---|---|
| MCP "Failed to connect" (Mac) | Homebrew npx full path required | `which npx` → re-register with full path |
| Can't add mcpServers to settings.json | settings.json is rejected by schema validation | Use `claude mcp add` (saves to ~/.claude.json) |
| Files disappear after Remotely Save sync | Bidirectional + concurrent external operations | Sync with Incremental Pull And Delete → revert to Bidirectional |
| Files invisible after iOS sync | Sync Direction reset to Push | Disable→Enable, then re-check Sync Direction |
| `.ps1` encoding error | `.ps1` with Japanese comments run via `PowerShell -File` | Let Claude Code run it directly, or re-save as UTF-8 BOM |
| Claude Desktop MCP doesn't work (Windows) | MSIX version uses a different config path | Check `%LOCALAPPDATA%\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Roaming\Claude\` |

---

## Change history

| Date | Change |
|---|---|
| 2026-04-20 | Initial version (Claude-automated; reflects implementation lessons) |
| 2026-05-14 | Made Steps 2/3 Optional (Claude Code doesn't need MCP; Desktop MCP only for Cowork/Chat). Step 6 verification now uses the Read tool. |
