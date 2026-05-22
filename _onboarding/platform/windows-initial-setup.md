# Handoff: Windows Initial Setup

**Assumptions**
- Vault structure and initial files are created on Mac (automation complete)
- Remotely Save plugin is set up on Mac and **initial upload to personal OneDrive** has succeeded
- Now starting full production use of Windows PC as **the official master**
- Following these steps top-to-bottom on Windows completes initial setup
- **Everything that can be a command is a command** (to eliminate manual typos). For remaining GUI operations, the exact click sequence is given.

**Estimated time**: 45–60 min (including installation time)

**Official paths (fixed in v1.4, App Folder mode)**
- Vault substrate: `C:\Users\{username}\Obsidian-Top\`
- OneDrive sync target: **personal OneDrive** **`/Apps/remotely-save/Obsidian-Top/`** (locally synced to `C:\Users\{username}\OneDrive\Apps\remotely-save\Obsidian-Top\`)
- Remotely Save mode: **OneDrive (App Folder)** (available in free tier; Full is a PRO paid feature)

**How to launch PowerShell (used throughout)**
- Start menu → search `PowerShell` → **right-click → Run as Administrator**
- Or open a PowerShell tab in Windows Terminal with admin privileges
- `winget` is bundled with Windows 10/11 (if missing, update `App Installer` from the Microsoft Store)

---

## Step 0: Prerequisites on Mac (do this first)

Before running this guide on Windows, the following must be done on the Mac side:

1. Launch Obsidian on Mac and open `~/Obsidian-Top/` as the vault
2. Settings → Community plugins → Install + Enable Remotely Save
3. Remotely Save Settings:
   - Remote service: **OneDrive (App Folder)** (free; Full is PRO paid — do not use)
   - Tap Auth → OAuth with your **personal Microsoft account** (NOT work account)
   - Remote base folder: `Obsidian-Top` (relative to App Folder)
   - Empty files: **skip** (OneDrive API constraint)
4. **【Japanese locale required step, added in v1.6】** Right after the first OAuth, open OneDrive Web (https://onedrive.live.com), navigate to the root, and if there's a folder named `アプリ`, **right-click → Rename → `Apps` (English)**. If the personal Microsoft account is in Japanese, OneDrive API returns `/drive/root:/アプリ/remotely-save/`, while Remotely Save assumes the English prefix `/Apps/`, causing a sync error (`no idea how to deal with it without known prefix`). After renaming, restart Obsidian and re-enter `Obsidian-Top` as Remote Base Directory (Confirm required).
5. Run initial sync → vault contents upload to personal OneDrive **`/Apps/remotely-save/Obsidian-Top/`**
6. Confirm on OneDrive Web that `/Apps/remotely-save/Obsidian-Top/` is visible
   - Rarely created as `/Application/Graph` → if so, rename to `/Application/remotely-save`
7. After successful sync, set Abort Sync If Modification Above Percentage back to `50 (default)` (re-enable protection)

Now proceed on the Windows side.

---

## Step 1: Install required apps (PowerShell batch command)

Launch PowerShell (Administrator) and run the following **in order**.

### 1-1. Install Obsidian / Claude Desktop / Node.js / Git / AutoHotkey via winget

```powershell
winget install --id Obsidian.Obsidian --accept-source-agreements --accept-package-agreements
winget install --id Anthropic.Claude --accept-source-agreements --accept-package-agreements
winget install --id OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
winget install --id Git.Git --accept-source-agreements --accept-package-agreements
winget install --id AutoHotkey.AutoHotkey --accept-source-agreements --accept-package-agreements
```

→ AutoHotkey is used for the Ctrl+Alt+I clipboard-to-inbox hotkey (Step 5-B).

### 1-2. Refresh PATH (so npm works without opening a new PowerShell window)

```powershell
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
```

### 1-3. Verify Node.js and npm

```powershell
node --version
npm --version
```

→ Version numbers should print.

### 1-4. Install Claude Code (CLI) and log in

```powershell
npm install -g @anthropic-ai/claude-code
claude --version
claude login
```

`claude login` opens a browser for Anthropic account authentication. Return to PowerShell when done.

### 1-5. Fallback (if winget fails)

If `winget install` fails for any app, download and install from:

| App | Download URL |
|---|---|
| Obsidian | https://obsidian.md |
| Claude Desktop | https://claude.ai/download |
| Node.js LTS | https://nodejs.org |
| Git for Windows | https://git-scm.com/download/win |

---

## Step 2: Create an empty vault directory

```powershell
New-Item -ItemType Directory -Path "$env:USERPROFILE\Obsidian-Top" -Force
```

→ `C:\Users\{username}\Obsidian-Top\` is created empty. Step 3 fills it via Remotely Save.

---

## Step 3: Open empty vault in Obsidian and run initial sync via Remotely Save

### 3-1. Launch Obsidian and select the vault

1. Start Obsidian from the Start menu
2. Welcome screen → **"Open folder as vault"**
3. Select `C:\Users\{username}\Obsidian-Top\` → **Open**
4. Empty vault opens (no files in the tree)
5. If "Trust author and enable plugins" dialog appears, accept

### 3-2. Install Remotely Save plugin

1. Bottom-left **gear icon** → Settings
2. Left menu **"Community plugins"**
3. Click **"Turn on community plugins"** → confirm **"Turn on"**
4. Click **"Browse"**
5. Search `Remotely Save`
6. Select Remotely Save → **"Install"**
7. After install, click **"Enable"**
8. Back in Settings (Remotely Save appears at the bottom of the left menu)

⚠ **Important: Complete 3-3a-2 through 3-3d BEFORE running the initial sync in 3-3e**. Running with incomplete settings can cause Bidirectional + empty vault to overwrite remote (same conditions as the v1.7 incident).

### 3-3a. OAuth to OneDrive (App Folder)

1. Settings → open **Remotely Save**
2. **Remote service** dropdown → select **OneDrive (App Folder)** (⚠ `OneDrive (Full)` is PRO paid — do not use)
3. Click **Auth** → browser opens
4. Sign in with your **personal Microsoft account** (same as Mac)
   - ⚠ Do not use work account. **Use an InPrivate / Incognito window** for safety
   - Each device authenticates separately (no need to transfer refresh tokens)
5. Click "Allow" → success page → return to Obsidian

### 3-3a-2. Verify OneDrive folder name (added in v1.6, important)

1. Open https://onedrive.live.com in a browser (sign in with the same personal account)
2. Confirm the root contains an **`Apps` folder** (should already be renamed on Mac)
3. If shown as **`アプリ`** (Microsoft account language setting):
   - Right-click `アプリ` → **Rename** → `Apps` (English)
4. Confirm Mac's uploads are visible under `Apps/remotely-save/Obsidian-Top/` (20+ files expected)

Skipping this step causes the Windows initial sync to fail with "no idea how to deal with it without known prefix".

### 3-3b. Upper section settings

In Settings → Remotely Save:

| Setting | Value |
|---|---|
| Change The Remote Base Directory (experimental) | Enter `Obsidian-Top` → **click Confirm** (required, otherwise not applied) |
| Empty File Handling | Select **Skip** |
| Encryption Password | **leave empty** |

### 3-3c. Basic Settings

Scroll down to **Basic Settings**:

| Setting | Value |
|---|---|
| Schedule For Auto Run | `every 5 minutes` |
| Run Once On Start Up Automatically | `sync once after 10 seconds of start up` |
| Sync On Save (experimental) | `Disable (default)` |
| Skip Large Files | `(not set)` |
| Show Last Successful Sync In Status Bar | **ON** |
| Regex Of Paths To Ignore | the 5 lines below (newline-separated) |
| Regex Of Paths To Allow | empty |

**Regex Of Paths To Ignore content** (copy-paste):

```
\.DS_Store
\.obsidian/workspace\.json
\.obsidian/workspace-mobile\.json
\.obsidian/app\.json
work/
```

### 3-3d. Advanced Settings (**v1.7 safety important**)

Scroll further down to **Advanced Settings**:

| Setting | Value |
|---|---|
| Concurrency | `5 (default)` |
| **Sync _ Files Or Folders** | **Enable** (required for `_system/` sync) |
| **Sync Config Dir (experimental)** | **Enable** (for `.obsidian/plugins/` sync) |
| Sync Bookmarks (experimental) | `Disable` |
| Deletion Destination | `system trash (default)` |
| Action For Conflict | `newer version survives (default)` |
| **Abort Sync If Modification Above Percentage** | **`100`** (temporarily lifted for initial download) |
| **Sync Direction (experimental)** | **`Incremental Pull And Delete`** (v1.7 safety; Remote → Local one-way) |

**Why the v1.7 safety**: Syncing an empty vault Bidirectionally has rarely propagated the local empty state to remote and destroyed the Mac side (v1.7 incident). After initial success, revert to Bidirectional (Step 3-3f).

### 3-3e. Run initial sync

1. **Completely quit** Obsidian → relaunch (recommended after enabling Sync Config Dir)
2. Open the vault again
3. Click the **Remotely Save (cloud) icon** in the left sidebar → **run initial download**
4. All Mac-side files download from OneDrive `/Apps/remotely-save/Obsidian-Top/` (`_system/`, `.obsidian/plugins/`, `_planning/archive/作業計画書/作業計画書_v0.7.{md,pdf}` etc.)
5. Status bar shows **"Synced xx files"**

### 3-3f. Mandatory revert after first success (v1.7 permanent rule)

Settings → Remotely Save → **Advanced Settings** — you **must revert** these:

| Setting | Restored value |
|---|---|
| **Sync Direction (experimental)** | **`Bidirectional (default)`** |
| **Abort Sync If Modification Above Percentage** | **`50 (default)`** |

→ Forgetting causes the next incident (a v1.7 contributing factor).

### 3-4. Confirm sync completed

Open Explorer at `C:\Users\{username}\Obsidian-Top\`. The following must exist (per planning doc §4.3.1):

- `CLAUDE.md`, `index.md`, `log.md`
- `_system/` (containing `archive/`, `feedback/`, `prompts/`, `作業計画書.md`, `master.json` etc.)
- `.claude/` (4 files under `rules/`)
- `.obsidian/` (Remotely Save etc. under `plugins/`)
- `workspace/` (`memos/{daily,scratch}`, `files/`)
- `raw/` (`inbox/`, `dialogue/`, `archive/{email,web,meetings,files,voice,misc}`)
- `wiki/` (`atomic/{analysis,decisions,insights}`, `systemic/`, `_unsorted/`)
- `output/`, `templates/` (6 files), `scripts/os/{win,mac}/`
- `work/` (empty, intermediate)
- `_onboarding/setup-windows.bat`, `_onboarding/setup-mac.command`

The Obsidian sidebar should show the file tree.

Bulk-check from PowerShell:

```powershell
Get-ChildItem -Path "$env:USERPROFILE\Obsidian-Top" -Force | Format-Table Name, Mode, Length
Get-ChildItem -Path "$env:USERPROFILE\Obsidian-Top\_system" -Force | Format-Table Name
Get-ChildItem -Path "$env:USERPROFILE\Obsidian-Top\templates" | Format-Table Name
```

---

## Step 4: Run setup script (declare Windows as master)

### 4-1. Double-click the batch

In Explorer, double-click `C:\Users\{username}\Obsidian-Top\_onboarding\setup-windows.bat`.

### 4-2. Or run directly from PowerShell

```powershell
cd $env:USERPROFILE\Obsidian-Top
powershell -ExecutionPolicy Bypass -File .\_product\scripts\setup-new-device.ps1
```

⚠ **If encoding errors occur (v1.9 issue)**: `.ps1` files created on Mac with Japanese comments may produce encoding errors when run via `powershell -File`. Workaround:

```powershell
# Method A: Re-save as UTF-8 BOM and run
$content = Get-Content "$env:USERPROFILE\Obsidian-Top\_product\scripts\setup-new-device.ps1" -Raw
Set-Content -Path "$env:TEMP\setup-new-device-utf8.ps1" -Value $content -Encoding UTF8
powershell -ExecutionPolicy Bypass -File "$env:TEMP\setup-new-device-utf8.ps1"
```

If Method A also fails, ask Claude Code to update master.json directly within a session as a workaround.

### 4-3. Verify completion

The script does:
- Folder structure check (preserves existing)
- Updates `_instance/master.json` (records Windows as **the official master**)
- Prints remaining manual steps

Check `_instance/master.json`:

```powershell
Get-Content "$env:USERPROFILE\Obsidian-Top\_instance\master.json" | ConvertFrom-Json | Select-Object -ExpandProperty current_master
```

→ Should show `hostname` and `os: "Windows"`.

---

## Step 5: Install Obsidian plugins (base set)

Obsidian → Settings → Community plugins → Browse — install + enable **in order**:

| Plugin | Purpose |
|---|---|
| Remotely Save | Sync (already installed in Step 3, just verify) |
| Templater | File auto-template expansion (F-B2a) |
| Dataview | Dynamic tables (output state lists etc.) |
| Git | Local Git integration (master PC only). ⚠ The official name in Community plugins is just "Git" ("Obsidian Git" doesn't hit the search) |
| Custom File Explorer sorting | Customize file tree order (defined via `_sort.md`) |

Restart **Obsidian** after enabling all.

### Custom File Explorer sorting configuration

After enabling:

1. Settings → Custom File Explorer sorting → in the **"sorting spec file name"** field, enter `_sort.md`
2. Click the sort icon at the top of the file tree to **enable Custom sorting**

**Vault-root `_sort.md`** (exists; synced via Remotely Save):
```
---
sorting-spec: |
  workspace
  raw
  wiki
  output
  _system
  .claude
  scripts
  templates
  work
  < a-z
---
```

**`raw/` folder `_sort.md`** (exists; synced):
```
---
sorting-spec: |
  inbox
  dialogue
  archive
  .quarantine
---
```

⚠ Settings are auto-applied when the files synced via Remotely Save are in place.

### Templater configuration

1. Settings → Templater
2. **Template folder location** → enter `templates`
3. **Trigger Templater on new file creation** → **ON**

**Note**: Current `_product/templates/*.md` use Obsidian's core Templates syntax. Rewriting to Templater syntax is registered as Backlog §9.3 BL-8

---

## Step 5-B: Ctrl+Alt+I hotkey (clipboard → Inbox)

Configure a hotkey so copying text and pressing Ctrl+Alt+I saves to `raw/inbox/`.

> **About PowerShell privileges**
> - 5-B-1 (startup registration) and 5-B-2 (activate now) **don't require admin**.
> - The Startup folder is per-user; use a regular PowerShell.
> - Do **not** "Run as administrator" (admin runs register to another user's Startup and may not auto-launch on login).

**Regular PowerShell launch**: Start menu → search `PowerShell` → **click normally** (do NOT use right-click → Run as administrator).

### 5-B-1. Register AHK script in Startup (run in **regular PowerShell**)

Create a shortcut in the Startup folder so the hotkey auto-activates at boot.

```powershell
# Check Startup folder path
$startupDir = [Environment]::GetFolderPath("Startup")
Write-Host "Startup folder: $startupDir"

# Create shortcut to inbox-hotkey.ahk
$ahkScript = "$env:USERPROFILE\Obsidian-Top\_product\scripts\inbox-hotkey.ahk"
$shortcutPath = Join-Path $startupDir "inbox-hotkey.lnk"

$wsh = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut($shortcutPath)
$shortcut.TargetPath = $ahkScript
$shortcut.WorkingDirectory = Split-Path $ahkScript
$shortcut.Save()

Write-Host "Shortcut created: $shortcutPath"
```

→ Successful output: `Startup folder: C:\Users\{username}\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup` followed by `Shortcut created:`.

### 5-B-2. Activate now (no restart needed)

```powershell
$ahkScript = "$env:USERPROFILE\Obsidian-Top\_product\scripts\inbox-hotkey.ahk"
Start-Process $ahkScript
Write-Host "AutoHotkey launched"
```

→ A green **H** icon appears in the system tray (lower-right notification area).
→ If invisible, click "^ (show hidden icons)".

### 5-B-3. Test it

1. Type some text in Notepad, select all (Ctrl+A) → copy (Ctrl+C)
2. Press **Ctrl+Alt+I**
3. A popup "Saved: raw/inbox/2026-...\_clip\_....md" appears
4. Check the .md file in `raw/inbox/`:

```powershell
Get-ChildItem "$env:USERPROFILE\Obsidian-Top\raw\inbox" | Sort-Object LastWriteTime -Descending | Select-Object -First 3
```

### 5-B-4. If inbox-hotkey.ahk is missing

`_product/scripts/inbox-hotkey.ahk` should exist via Remotely Save sync. If not, regenerate via Claude Code:

```powershell
cd $env:USERPROFILE\Obsidian-Top
claude
```

Ask Claude to "regenerate inbox-hotkey.ahk".

---

## Step 5-C: Add "Send to → Obsidian Inbox" right-click menu

Right-click a file → Send to → Obsidian Inbox → file goes directly to `raw/inbox/`.

> **PowerShell privileges**: **No admin needed**. The Send To folder is per-user.

### 5-C-1. Register in Send To menu (run in regular PowerShell)

```powershell
$sendTo = [Environment]::GetFolderPath("SendTo")
$inboxPath = "$env:USERPROFILE\Obsidian-Top\raw\inbox"

$wsh = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut("$sendTo\Obsidian Inbox.lnk")
$shortcut.TargetPath = $inboxPath
$shortcut.Save()

Write-Host "Registered: $sendTo\Obsidian Inbox.lnk"
```

→ Success: `Registered: C:\Users\{username}\AppData\Roaming\Microsoft\Windows\SendTo\Obsidian Inbox.lnk`.

### 5-C-2. Test

1. Right-click any file
2. Click **"Send to"**
3. Confirm **"Obsidian Inbox"** appears in the list
4. Click and verify the file copies to `raw/inbox/`:

```powershell
Get-ChildItem "$env:USERPROFILE\Obsidian-Top\raw\inbox" | Sort-Object LastWriteTime -Descending | Select-Object -First 3
```

### 5-C-3. Other ways to push into Inbox

| Method | Steps |
|---|---|
| Right-click → Send to | Right-click → Send to → **Obsidian Inbox** |
| D&D | Open `raw\inbox\` in Explorer → drag-and-drop file |
| Address bar | Enter `%USERPROFILE%\Obsidian-Top\raw\inbox` in Explorer address bar and press Enter |
| Clipboard | Copy text → **Ctrl+Alt+I** (Step 5-B) |

> **Note**: Currently `ingest-batch.ps1` auto-processes only `.md` / `.txt`. PDF / Excel / image files can sit in inbox but auto-processing is skipped

---

## Step 6 (Optional / Advanced): Claude Desktop MCP setup (PowerShell one-shot)

> **Only perform when you want to write to the vault from Cowork / Chat features**.
>
> - **Claude Code CLI** users: not needed (CLI uses built-in Read/Write directly)
> - **Claudian (Obsidian plugin)** users: not needed (plugin runs inside Obsidian)
> - You want auto-save to vault from Claude Desktop's **Cowork / Chat** ("save this", "save to memo", etc.): **perform this step**
> - Claude Desktop is fine as read-only with copy-paste: **skip this step**
>
> Without MCP, Claude Desktop Chat / Cowork only returns output as text; you copy-paste to save.

Paste into PowerShell as-is. `{username}` substitution is automated:

```powershell
$claudeConfigDir = Join-Path $env:APPDATA "Claude"
New-Item -ItemType Directory -Path $claudeConfigDir -Force | Out-Null

$vaultPath = (Join-Path $env:USERPROFILE "Obsidian-Top").Replace("\", "\\")

$mcpConfig = @"
{
  "mcpServers": {
    "obsidian-wiki": {
      "command": "npx",
      "args": [
        "-y",
        "@modelcontextprotocol/server-filesystem",
        "$vaultPath"
      ]
    }
  }
}
"@

$configPath = Join-Path $claudeConfigDir "claude_desktop_config.json"
Set-Content -Path $configPath -Value $mcpConfig -Encoding UTF8
Write-Host "Created: $configPath"
Get-Content $configPath
```

### If you already have an MCP config

The script above overwrites the existing `claude_desktop_config.json`. If you already have other MCP servers configured, back up first and manually append an `obsidian-wiki` entry to the `mcpServers` object:

```powershell
# Backup
Copy-Item "$env:APPDATA\Claude\claude_desktop_config.json" "$env:APPDATA\Claude\claude_desktop_config.backup.json"
# Show existing settings (for manual merge)
Get-Content "$env:APPDATA\Claude\claude_desktop_config.json"
```

### Restart Claude Desktop

After settings, **fully quit Claude Desktop → relaunch**. Quit from the system tray too.

### ⚠ Windows config path caveat (found in v1.9)

The MSIX version of Claude Desktop (installed via Microsoft Store) uses a different config path:

| Install method | Config path |
|---|---|
| Regular (.exe) | `%APPDATA%\Claude\claude_desktop_config.json` |
| **MSIX (Store)** | `%LOCALAPPDATA%\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Roaming\Claude\claude_desktop_config.json` |

If unsure, check both paths.

---

## Step 6-Mac: Claude Desktop MCP setup on Mac (for the sub device)

**Mac is the sub device for viewing/input**. Configuring Claude Desktop MCP similarly lets Mac also reference the vault.

### Mac config paths

| Item | Path |
|---|---|
| Claude Desktop config | `~/Library/Application Support/Claude/claude_desktop_config.json` |
| Vault path | `~/Obsidian-Top/` |

### Run in Mac Terminal

```bash
# Create config directory if missing
mkdir -p ~/Library/Application\ Support/Claude

# Check existing settings
cat ~/Library/Application\ Support/Claude/claude_desktop_config.json 2>/dev/null || echo "no file"
```

**Find npx path (required)**

```bash
which npx
```

Homebrew returns `/opt/homebrew/bin/npx`; nvm returns `~/.nvm/versions/node/.../bin/npx`. Replace `<NPX_PATH>` in commands below with this full path.

**No existing config**: create new

```bash
cat > ~/Library/Application\ Support/Claude/claude_desktop_config.json << 'EOF'
{
  "mcpServers": {
    "obsidian-wiki": {
      "command": "<NPX_PATH>",
      "args": ["-y", "@modelcontextprotocol/server-filesystem", "/Users/<username>/Obsidian-Top"]
    }
  }
}
EOF
```

⚠ Replace `<NPX_PATH>` and `<username>` with real values. Use `echo $HOME` to confirm home path.

**With existing config**: manually append the `mcpServers` block (preserve existing keys like `preferences`).

### Claude Code MCP (Mac)

⚠ **Use the full path for `npx`**. Claude Code doesn't inherit Homebrew's PATH, so `npx` alone fails with "Failed to connect" (confirmed).

```bash
claude mcp remove obsidian-wiki 2>/dev/null; true
claude mcp add -s user obsidian-wiki -- <NPX_PATH> -y @modelcontextprotocol/server-filesystem ~/Obsidian-Top
claude mcp list
```

Done when you see `obsidian-wiki: ✓ Connected`.

### Restart Claude Desktop

Fully quit and restart.

---

## Step 7: Create global CLAUDE.md (Windows side)

Place at `%USERPROFILE%\.claude\CLAUDE.md`. Paste into PowerShell:

```powershell
$claude_dir = Join-Path $env:USERPROFILE ".claude"
New-Item -ItemType Directory -Path $claude_dir -Force | Out-Null

$vault = Join-Path $env:USERPROFILE "Obsidian-Top"

$content = @"
# ~/.claude/CLAUDE.md — Global universal rules

Auto-loaded by every Claude Code session. **Keep short, universal**. Knowledge base lives in each vault's CLAUDE.md.

---

## Language

- Respond in **Japanese** by default. Keep code, technical terms, and library names in English.
- Documents in polite form (です/ます).

## Response style

- Conclusion first
- No verbose preambles
- Use tables and bullets when helpful

## Review checks

1. Logical consistency
2. MECE (mutually exclusive, collectively exhaustive)
3. Concreteness
4. Readability

## Knowledge base: Second Brain (LLM-Wiki)

<!-- BEGIN: SecondBrain Wiki Reference -->
- **Vault Path**: ``$vault``
- Refer to the vault's ``index.md`` first when answering questions
- Detailed rules: ``$vault\CLAUDE.md``
- Official planning doc: ``$vault\_planning\作業計画書.md`` (v4.0)
- OneDrive sync: personal OneDrive /Apps/remotely-save/Obsidian-Top/ (via Remotely Save, App Folder mode)
- Permanent rule (§4.5.1 v1.7): never modify vault-synced files via external tools; always keep Abort Sync = 50
<!-- END: SecondBrain Wiki Reference -->

## Project CLAUDE.md preference

If a CLAUDE.md exists in the current directory, prefer that one.
"@

Set-Content -Path (Join-Path $claude_dir "CLAUDE.md") -Value $content -Encoding UTF8
Write-Host "Created: $claude_dir\CLAUDE.md"
Get-Content (Join-Path $claude_dir "CLAUDE.md") | Select-Object -First 10
```

---

## Step 8: Append wiki reference to existing CLAUDE.md files (optional)

If you have other Claude Code projects on this PC, advertise this vault to them too (F-A3a):

```powershell
cd $env:USERPROFILE\Obsidian-Top
powershell -ExecutionPolicy Bypass -File .\_product\scripts\detect-and-patch-claudemd.ps1
```

---

## Step 9: Verification

### 9-1. Verify vault in Obsidian

Open these in Obsidian to confirm they display:

- Root `CLAUDE.md`
- `_planning/specs/01-overview.md` (should display the spec overview)
- `index.md`
- `_planning/archive/作業計画書/作業計画書_v0.7.{md,pdf}` (the migrated old originals from Mac)

Eyeball the folder structure per §4.3.1 in the sidebar.

### 9-2. Verify MCP from Claude Desktop

1. Open a new chat in Claude Desktop
2. Ask "Can you read the Obsidian Vault? Show me the start of `_planning/specs/01-overview.md`"
3. MCP fires and reads vault content (**🔨 Tool use** is displayed)

### 9-3. Verify Claude Code

```powershell
cd $env:USERPROFILE\Obsidian-Top
claude
```

- On launch, CLAUDE.md is auto-loaded (project context appears)
- Ask "show me this vault's structure" → answers correctly

### 9-4. Verify Mac ⇔ Windows bidirectional sync

**On Windows**:

```powershell
New-Item -Path "$env:USERPROFILE\Obsidian-Top\raw\inbox\test_windows.md" -ItemType File -Force
Set-Content -Path "$env:USERPROFILE\Obsidian-Top\raw\inbox\test_windows.md" -Value "Test from Windows $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
```

→ Go back to Obsidian and click the cloud icon to manually sync.

**On Mac**: Open Obsidian and confirm `raw/inbox/test_windows.md` synced; content displays correctly.

**Reverse**: Create `raw/inbox/test_mac.md` on Mac → confirm it reflects on Windows.

After both pass, delete test files:

```powershell
Remove-Item "$env:USERPROFILE\Obsidian-Top\raw\inbox\test_windows.md"
```

### 9-5. Verify `_instance/master.json`

```powershell
Get-Content "$env:USERPROFILE\Obsidian-Top\_instance\master.json" | ConvertFrom-Json | Select-Object -ExpandProperty current_master
```

Expected:
```
hostname    : {Windows hostname}
os          : Windows
claim_time  : {timestamp}
last_active : {timestamp}
```

### 9-7. Verify Ctrl+Alt+I hotkey

1. Confirm the green **H** icon in the system tray (AutoHotkey)
2. Copy any text to the clipboard
3. Press **Ctrl+Alt+I** → "Saved: raw/inbox/..." popup appears

If the icon is missing:

```powershell
$ahkScript = "$env:USERPROFILE\Obsidian-Top\_product\scripts\inbox-hotkey.ahk"
if (Test-Path $ahkScript) {
    Start-Process $ahkScript
    Write-Host "AutoHotkey launched"
} else {
    Write-Warning "inbox-hotkey.ahk not found. Run Step 5-B-4"
}
```

### 9-8. Append completion record to log.md

```powershell
$logFile = "$env:USERPROFILE\Obsidian-Top\log.md"
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm"
Add-Content -Path $logFile -Value "$timestamp | setup | Windows initial setup complete; official master fixed"
Get-Content $logFile | Select-Object -Last 5
```

---

## Step 10: Initial setup completion checklist

If all pass, initial setup is done:

- [ ] Obsidian launches and the vault opens (Step 3-1)
- [ ] Remotely Save + personal OneDrive bidirectional sync works Mac ⇔ Windows (Step 9-4)
- [ ] **Sync Direction back to Bidirectional and Abort Sync back to 50** (Step 3-3f, v1.7 permanent rule)
- [ ] Claude Desktop + MCP can reference the vault (Step 9-2)
- [ ] Claude Code + CLAUDE.md works (Step 9-3)
- [ ] `_instance/master.json` updated to Windows (Step 9-5)
- [ ] Test file sync verified (Step 9-4)
- [ ] Ctrl+Alt+I hotkey saves clipboard to Inbox (Step 9-7)
- [ ] Right-click "Send to → Obsidian Inbox" sends files to Inbox (Step 5-C)
- [ ] Completion record appended to log.md (Step 9-8)

→ **Next: open the operations manual**

---

## Troubleshooting

### winget install fails

- Verify Windows 10/11 is up to date: `winget upgrade --all`
- Update App Installer from the Microsoft Store
- Use Step 1-5 fallback URLs if it still fails

### Remotely Save can't authenticate

- Verify your personal Microsoft account (MSN / Hotmail / outlook.com)
- Use the same account as on Mac
- Try an InPrivate / Incognito window

### "no idea how to deal with it without known prefix" on first sync

- Confirm Step 3-3a-2 was done (renamed `アプリ` → `Apps` on OneDrive Web)
- Settings → Remotely Save → **revoke Auth and re-authenticate**
- Re-enter Remote Base Directory `Obsidian-Top` and click **Confirm**

### Conflict on first sync

- Usually doesn't occur because the Windows vault starts empty
- If existing files cause a conflict: Settings → Remotely Save → **Action For Conflict** = `newer version survives`, then click the cloud icon again

### MCP not working

```powershell
# Config file exists?
Test-Path "$env:APPDATA\Claude\claude_desktop_config.json"
# Show content
Get-Content "$env:APPDATA\Claude\claude_desktop_config.json"
# Valid JSON?
Get-Content "$env:APPDATA\Claude\claude_desktop_config.json" | ConvertFrom-Json
```

- Confirm vault path backslashes are **doubled** (`C:\\Users\\...`)
- **Fully quit Claude Desktop from the system tray → relaunch**
- Check npx is in PATH: `where npx`

### Claude Code path not recognized

```powershell
# Global npm bin
npm config get prefix
# Is it in PATH?
$env:Path -split ";" | Select-String -Pattern "npm"
```

If missing:

```powershell
$npmBin = (npm config get prefix)
[System.Environment]::SetEnvironmentVariable("Path", $env:Path + ";" + $npmBin, "User")
```

Open a new PowerShell window and retry `claude --version`.

### Vault suddenly empty / mass file loss (v1.7 lesson)

**Things you must never do** (planning doc §4.5.1 permanent rule):

- Directly delete/edit `C:\Users\{username}\OneDrive\Apps\remotely-save\Obsidian-Top\` from Explorer
- Delete files/folders under `Apps/remotely-save/Obsidian-Top/` from OneDrive Web
- Leave Abort Sync If Modification Above Percentage at anything other than 50

The Mac side suffered an incident (v1.7) where ignoring the above caused the local vault to be collateral-deleted. It was recovered from system trash, but the same operation could cause a similar incident on Windows.

**Recovery**: See planning doc §4.5.1 "incident recovery protocol" (10 steps). Highlights:
1. Stop Remotely Save's Schedule / Run Once On Start
2. One-way sync Local → Remote via `Incremental Push And Delete`
3. Visually verify on OneDrive Web → revert to `Bidirectional` + `Abort Sync = 50`

---

## Change history

| Date | Change |
|---|---|
| 2026-04-18 | Initial version (Mac → Windows initial sync via robocopy) |
| 2026-04-19 | v1.3: switched OneDrive Business → personal OneDrive; robocopy → Remotely Save first-sync |
| 2026-04-19 | v1.4: OneDrive (Full) → OneDrive (App Folder); path updated to /Apps/remotely-save/Obsidian-Top/ |
| 2026-04-19 | v1.5: Refined Step 3-3 with Mac-side empirical lessons (Sync _ Files Or Folders / Sync Config Dir enablement, Abort Sync 100 → 50 two-stage etc.) |
| 2026-04-19 | v1.6: Added Japanese-locale OneDrive specifics. Step 0 "アプリ" → "Apps" rename, Step 3-3a-2 Windows-side folder check |
| 2026-04-19 | v1.7: Reflected Mac-side Bidirectional accidental-delete incident lessons. Step 3-3d initial Pull Only mode, Step 3-3f mandatory revert, Step 7 CLAUDE.md content updated for v1.7, Step 9-1 planning doc version update, troubleshooting "no external tool direct manipulation" added |
| 2026-04-20 | Full step-by-step rewrite: Step 1 winget bulk command, Step 6 MCP setup PowerShell-script-ized, Step 9 verification commands all made explicit, GUI ops detailed in click order. Maximize what's commandable; minimize typo risk |
| 2026-04-20 | AutoHotkey / Ctrl+Alt+I hotkey added: Step 1-1 adds winget AutoHotkey, Step 5-B new hotkey setup steps, Step 9-7 verification, Step 10 checklist item |
