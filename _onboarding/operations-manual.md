# Vault Archivist Operations Manual

**Audience**: Windows / Mac users
**Prerequisites**: Initial setup completed (`setup-mac.command` / `setup-windows.bat`), Claude Code (CLI) or Claudian (Obsidian plugin) running
**Last updated**: 2026-05-21

> **About MCP filesystem connection**: Claude Code / Claudian uses its built-in tools to read/write the Vault directly, so MCP is not required. MCP setup is only optional (advanced) when writing to the Vault from Claude Desktop App's Cowork / Chat features (see `_onboarding/ai-tools/new-user-setup.md` Step 3).

<details>
<summary><strong>📖 OS terminology mapping (reference, expand as needed)</strong></summary>
<br>
This manual supports both Windows and Mac. Each operation is split into OS-specific subsections (Windows / Mac). The table below maps OS-specific terms.
<br><br>
<table>
<thead>
<tr><th>Concept</th><th>Windows</th><th>Mac</th></tr>
</thead>
<tbody>
<tr><td>File manager</td><td>Explorer</td><td>Finder</td></tr>
<tr><td>Shell</td><td>PowerShell</td><td>Terminal (zsh / bash)</td></tr>
<tr><td>Home directory variable</td><td><code>$env:USERPROFILE</code> / <code>%USERPROFILE%</code></td><td><code>$HOME</code> / <code>~</code></td></tr>
<tr><td>Vault path (example)</td><td><code>%USERPROFILE%\Obsidian-Top\</code></td><td><code>~/Obsidian-Top/</code></td></tr>
<tr><td>Launcher extension</td><td><code>.bat</code> / <code>.ps1</code></td><td><code>.command</code> / <code>.sh</code></td></tr>
<tr><td>OS notification area</td><td>Taskbar / system tray</td><td>Menu bar</td></tr>
<tr><td>Hotkey modifier</td><td>Ctrl / Alt</td><td>Cmd (⌘) / Option (⌥)</td></tr>
<tr><td>Secondary click</td><td>Right-click</td><td>Secondary click / Control + click</td></tr>
<tr><td>Send-to UI</td><td>Right-click → Send to</td><td>Quick Actions / Drag &amp; Drop</td></tr>
</tbody>
</table>

</details>

---

## 📑 Table of Contents

- [Batch operation policy](#batch-operation-policy)
  - [Launch methods (2 options)](#launch-methods-2-options)
  - [First-click confirmation dialog](#first-click-confirmation-dialog)
  - [Available operations (11 launchers, for users)](#available-operations-11-launchers-for-users)
- [What this system can do](#what-this-system-can-do)
- [Module management](#module-management)
- [1. Saving information](#1-saving-information)
  - [A. From the clipboard (fastest)](#a-from-the-clipboard-fastest)
  - [B. Save a web page — Web Clipper (Chrome / Edge)](#b-save-a-web-page--web-clipper-chrome--edge)
  - [C. Drop files directly into inbox](#c-drop-files-directly-into-inbox)
  - [D. Write a daily note](#d-write-a-daily-note)
  - [E. Write a scratch note](#e-write-a-scratch-note)
  - [F. Ask Claude to save](#f-ask-claude-to-save)
- [2. Automated processing flow](#2-automated-processing-flow)
- [3. Writing memos (workspace)](#3-writing-memos-workspace)
- [4. Ask the Wiki](#4-ask-the-wiki)
- [5. Check status via the Wiki dashboard](#5-check-status-via-the-wiki-dashboard)
- [6. Manage outputs](#6-manage-outputs)
- [7. Update the Wiki via @claude: comments](#7-update-the-wiki-via-claude-comments)
- [8. Reviewing processing results](#8-reviewing-processing-results)
- [9. When a secret is quarantined](#9-when-a-secret-is-quarantined)
- [10. Running batches manually](#10-running-batches-manually)
- [11. Adding a new domain](#11-adding-a-new-domain)
- [12. FAQ](#12-faq)

---

## Batch operation policy

Batch processing is **manually triggered by default**. The user double-clicks launchers under the `actions/` folder (`.command` on macOS, `.bat` on Windows).

**Exception**: gateway-watch (the `~/Obsidian-Inbox/` monitor) **optionally** supports LaunchAgent-based resident auto-start on macOS, at the user's discretion (see §1.C method 3). It is an optional convenience for file ingestion; equivalent functionality is available via manual `actions/C-gateway` launch.

### Launch methods (2 options)

1. **Launch from inside Obsidian (recommended)**: Open `actions/operations-menu.md` and click the "Run" link for the desired operation.
2. **Launch from the file manager**: Open the `actions/` folder in Explorer (Win) / Finder (Mac) and double-click `.bat` (Win) / `.command` (Mac).

### First-click confirmation dialog

When you launch a `.bat` / `.command` from a link inside Obsidian, Obsidian's security feature shows a confirmation dialog (standard Obsidian behavior — no extra plugin or settings change needed).

> **Run executable file?**
> This link points to an executable file. Running it could harm your computer.
> File: ...\actions\X-xxx.bat  (Win) / .../actions/X-xxx.command  (Mac)
> [Run File] [Cancel]

Click **Run File** to launch the script. The dialog appears every time, which is normal. When launched from the file manager, no dialog appears.

### Available operations (11 launchers, for users)

The table below shows Windows `.bat` names (Mac users should read them as `.command`).

| Order | Launcher | Action | Recommended timing |
|---|---|---|---|
| 1 | `1-ingest.bat` | Convert `raw/inbox/` → `wiki/atomic/` | When files accumulate in inbox |
| 2 | `2-wikilink.bat` | Build related links between atomic notes | During periodic review |
| 3 | `3-atomic-to-systemic.bat` | Auto-classify atomic notes into user-defined domains/chapters (confidence ≥ 0.8 only) | During periodic review |
| 3a | `3a-atomic-to-systemic-synthesize.bat` | AI-synthesize chapter body text from assigned atomic notes → place directly under `wiki/systemic/{domain}/{NN}_{name}.md` | After step 3 |
| 5 | `5-comment-scan.bat` | Comment-driven scan for `@claude:*` | After writing `@claude` comments in the Wiki |
| 7 | `7-output.bat` | `output/` lifecycle management | Before reviewing generated outputs |
| 8 | `8-rules-mirror.bat` | Sync `.claude/rules/` from main → sub | After editing rules |
| 9 | `9-lint.bat` | Vault integrity check | During periodic review / after structural changes |
| A | `A-periodic-review.bat` | Periodic review support (needs_review list / feedback pattern extraction / Git snapshot) | Periodic |
| C | `C-gateway.bat` | Move files from gateway folder → `raw/inbox/` | After dropping files into the gateway folder |
| D | `D-new-domain-suggester.bat` | Suggest new domain candidates into a proposal file | During periodic review |
| D-adopt | `D-new-domain-suggester-adopt.bat` | Adopt only the proposal entries marked `採用: true` — append to `_instance/.../systemic-domains.md` + create `wiki/systemic/{newdomain}/_MOC.md` template | After editing proposal file |

> **About auxiliary launchers**: The `actions/` folder also contains auxiliary launchers such as `B-git-commit` / `E-auto-review` / `E2-quarantine-review` / `F-tags-backfill` / `G-image-ocr`. These are maintenance-only and not needed for normal operation.

Each launcher opens a terminal window (Win: PowerShell / Mac: Terminal) and waits after completion. Review the output, then close the window with any key.

---

## What this system can do

| Feature | Operation | Auto/Manual |
|---|---|---|
| Save clipboard content | **Ctrl+Alt+I** (Windows) / **Cmd+Option+I** (Mac) (**initial hotkey setup required, see §1.A**) | Manual (hotkey) |
| Save a web page to inbox | Browser Web Clipper extension button (**initial extension install & setup required, see §1.B**) | Manual (Web Clipper) |
| Save via gateway folder | Drop files in `~/Obsidian-Inbox/` (Mac) or `%USERPROFILE%\Obsidian-Inbox\` (Win), then double-click `actions/C-gateway` (**initial inbox folder creation required, see §1.C**) | Manual (launcher) |
| Send a file to inbox | Right-click → Send to → Obsidian Inbox (**initial shortcut registration required, see §1.C**) | Manual |
| Create a daily note | **Alt+D** (Win) / **Option+D** (Mac) → select `daily-note` | Manual (Templater) |
| Create a scratch note | Right-click `workspace/memos/scratch/` → New note | Manual (Templater) |
| inbox → Wiki conversion | Double-click `actions/1-ingest` (Mac: `.command` / Win: `.bat`) | Manual (launcher) |
| PDF / Word / Excel / PPT conversion | Drop into inbox + `actions/1-ingest` (converts via MarkItDown) | Manual (launcher) |
| @claude: comment processing | Double-click `actions/5-comment-scan` | Manual (launcher) |
| Output management & meta.md generation | Double-click `actions/7-output` | Manual (launcher) |
| Health check | Double-click `actions/9-lint` | Manual (launcher) |
| Search & ask the Wiki | Talk to Claude | Manual (Claude) |
| Open the Wiki dashboard | Open `wiki/atomic/_dashboard.md` | Manual (Obsidian) |
| Browse outputs | Open `output/index.md` | Manual (Obsidian) |

---

## Module management

The initial setup (`setup-mac.command` / `setup-windows.bat`) installs the **required modules**. Running `enable-modules` next presents **all 8 optional modules as Y/n prompts with default Y**. Hit Enter through them all to keep everything enabled; type `N` only to disable (an **opt-out** model: enable all by default, disable unneeded).

**Module list (v1.0.0, all 11)**:
- Required, 3 (cannot be disabled): `core` / `ingest` / `launchers`
- Optional, 8: `wikilink` / `atomic-to-systemic` / `obsidian-comments` / `periodic-review` / `quarantine-review` / `output-mgmt` / `handoff` / `rules-mirror`

The selection is persisted to `_instance/enabled-modules.json`. Disabled modules stay on disk under `_product/modules/` but are not invoked by launchers (which consult `enabled-modules.json`).

> **Note on Vault name**: Command examples in this manual use the Vault name `Obsidian-Top`. If you chose a different name during initial setup, substitute it accordingly.

### Interactive mode (Y/n prompt per optional module)

**Windows (PowerShell)**

```powershell
& "$env:USERPROFILE\Obsidian-Top\_product\scripts\enable-modules.ps1"
```

**Mac (Terminal)**

```bash
bash ~/Obsidian-Top/_product/scripts/enable-modules.sh
```

Each optional module prompts `[Y/n]`. Press Enter or type `Y` to enable, `N` to disable.

### Non-interactive mode (auto-enable all optionals)

**Windows (PowerShell)**

```powershell
& "$env:USERPROFILE\Obsidian-Top\_product\scripts\enable-modules.ps1" -NonInteractive
```

**Mac (Terminal)**

```bash
bash ~/Obsidian-Top/_product/scripts/enable-modules.sh --non-interactive
```

### Re-selecting settings

To change your selection, rerun the interactive mode. Defaults remain "all optionals Y" on rerun.

```bash
# Mac
bash ~/Obsidian-Top/_product/scripts/enable-modules.sh

# Windows
& "$env:USERPROFILE\Obsidian-Top\_product\scripts\enable-modules.ps1"
```

### Checking current enablement state

Read `_instance/enabled-modules.json` directly.

```bash
# Mac
cat ~/Obsidian-Top/_instance/enabled-modules.json

# Windows
type %USERPROFILE%\Obsidian-Top\_instance\enabled-modules.json
```

See each module's `_product/modules/{module}/README.md` for details.

---

## 1. Saving information

### A. From the clipboard (fastest)

Copy text to the clipboard and press the hotkey to auto-save it to your Vault's `raw/inbox/` as `{YYYY-MM-DD}_{HH-mm}_clip_<title>.md`.

| OS | Hotkey | Tool |
|---|---|---|
| Windows | **Ctrl + Alt + I** | AutoHotkey |
| Mac | **Cmd + Option + I** | Hammerspoon |

#### Initial setup (one-time)

##### Windows

1. Install AutoHotkey (if not already installed):
   ```powershell
   winget install AutoHotkey.AutoHotkey
   ```
2. Register at startup + activate immediately (run in PowerShell):
   ```powershell
   $startupDir = [Environment]::GetFolderPath("Startup")
   $ahkScript = "$env:USERPROFILE\Obsidian-Top\_product\scripts\inbox-hotkey.ahk"
   $wsh = New-Object -ComObject WScript.Shell
   $shortcut = $wsh.CreateShortcut("$startupDir\inbox-hotkey.lnk")
   $shortcut.TargetPath = $ahkScript
   $shortcut.Save()
   Start-Process $ahkScript
   ```
3. A green **H** icon appears in the system tray on success.

##### Mac

1. Install Hammerspoon:
   ```bash
   brew install --cask hammerspoon
   ```
2. Launch Hammerspoon → A hammer icon appears in the menu bar on first launch (if a console window opens, you can close it).
3. Menu bar hammer icon → **Preferences** → enable **Accessibility** (grant accessibility permission in System Settings).
4. Menu bar hammer icon → **Open Config** (opens `~/.hammerspoon/init.lua` in your default editor; Hammerspoon auto-creates the file if it doesn't exist).
5. Add the following to `init.lua` and save:
   ```lua
   local VAULT = os.getenv("HOME") .. "/Obsidian-Top"
   local SCRIPT = VAULT .. "/_product/scripts/clipboard-to-inbox.sh"
   hs.hotkey.bind({"cmd", "alt"}, "i", function()
       hs.task.new("/bin/zsh", nil, {SCRIPT}):start()
   end)
   ```
6. Menu bar hammer icon → **Reload Config** (applies the new configuration).

---

### B. Save a web page — Web Clipper (Chrome / Edge)

Open a page in your browser and click the **extension icon → Clip** to save it to `raw/inbox/`.

#### Initial setup

1. Search for "**Obsidian Web Clipper**" in the Chrome / Edge extension store and install it.
2. Click the extension icon → open template settings.
3. Enter the following and save:

   | Item | Value |
   |---|---|
   | Vault | `Obsidian-Top` (substitute your Vault name) |
   | Note location | `raw/inbox` |
   | File name | `{{date}}_{{time}}_web_{{title}}` |

4. Paste the following into the **note content** field:

   ```
   ---
   title: {{title}}
   source: {{url}}
   created: {{date}}
   tags: []
   confidence: 
   review_status: needs_review
   ---

   # {{title}}

   > **URL**: {{url}}
   > **Saved**: {{date}}

   {{content}}
   ```

5. Save → clip any page and confirm a file arrives in `raw/inbox/`.

> **Note**: Format specifiers like `{{date:YYYY-MM-DD}}` do not work in Web Clipper. Use only `{{date}}` / `{{time}}`.

#### Usage (recommended: click the icon)

1. Open the page you want to save in your browser.
2. **Click the extension icon** (recommended; the keyboard shortcut Alt+Shift+O has the limitation noted below).
3. Click the **Clip** button.
4. When the Obsidian confirmation dialog appears, click "Open Obsidian" (first time only).
5. The file lands in `raw/inbox/` and is auto-converted to Wiki within 30 minutes.

> **Limitation of the keyboard shortcut (Alt+Shift+O)**: On the first invocation, an empty untitled file may be created at the vault root. From the second time onward it works normally. See the FAQ for details.

---

### C. Drop files directly into inbox

There are 3 OS-specific ways to drop files (PDFs / Office docs / images, etc.) into your Vault's `raw/inbox/`.

#### Method 1: Send via right-click menu (recommended)

##### Windows

Right-click a file → **Send to → Obsidian Inbox**

Initial setup (run in PowerShell):

```powershell
$sendTo = [Environment]::GetFolderPath("SendTo")
$wsh = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut("$sendTo\Obsidian Inbox.lnk")
$shortcut.TargetPath = "$env:USERPROFILE\Obsidian-Top\raw\inbox"
$shortcut.Save()
```

##### Mac

Right-click a file (or Control + click) → **Quick Actions → Send to Obsidian Inbox**

###### Preliminary: identify your Vault path

The Vault path varies per user. If your Vault isn't at the example path `~/Obsidian-Top/`, identify the exact path using one of the following:

- **Method a**: With the Vault open in Obsidian, right-click the Vault name in the left sidebar → **Show in Finder / system explorer** → check the Finder title bar or "Get Info (Cmd+I)" for the full path.
- **Method b**: Obsidian's **Settings → About** displays the Vault path.
- **Method c**: In Terminal, run something equivalent to `osascript -e 'tell application "Obsidian" to get path of front window'` (environment-dependent).

Example values:
- `~/Obsidian-Top/` (default name)
- `~/Documents/MyVault/` (placed under Documents)
- `~/iCloud Drive/Obsidian/MyVault/` (under iCloud)

→ In the steps below we use `<VAULT_PATH>` as a placeholder. Substitute it with your actual path.

###### Initial setup (Automator)

1. Open Automator (Spotlight → `automator`).
2. **New Document** → select **Quick Action**.
3. In the left pane, double-click "Run Shell Script" (it gets placed in the right work area).
4. In the configuration area at the top, select:
   - **Workflow receives current**: `files or folders`
   - **in**: `Finder.app`
   - **Shell**: `/bin/zsh`
   - **Pass input**: `as arguments`
5. Enter the following in the script field (replace `<VAULT_PATH>` with your full Vault path):
   ```zsh
   /bin/zsh "<VAULT_PATH>/_product/scripts/send-to-inbox.sh" "$@"
   ```
   Example (when the Vault is at `~/Obsidian-Top/`):
   ```zsh
   /bin/zsh "$HOME/Obsidian-Top/_product/scripts/send-to-inbox.sh" "$@"
   ```
   Example (when the Vault is at `~/Documents/MyVault/`):
   ```zsh
   /bin/zsh "$HOME/Documents/MyVault/_product/scripts/send-to-inbox.sh" "$@"
   ```
6. Save with **⌘S** → name it "**Send to Obsidian Inbox**".
7. In Finder, right-click any file → confirm that "Send to Obsidian Inbox" appears under **Quick Actions** → click it to execute.

###### First-run permission prompts

On the first run, macOS may ask for the following permissions. Choose "OK / Allow" for each:

- **Notifications**: "Allow Automator to send notifications?" → Allow (success/failure notifications will be shown).
- **Files and folders**: "Allow access to the Vault folder?" → Allow.

###### Verifying it works

1. In Finder, right-click a file → Quick Actions → **Send to Obsidian Inbox**.
2. A "Saved N file(s) to ..." notification confirms success.
3. Open `raw/inbox/` in Obsidian and verify the file was copied.

###### Troubleshooting

| Symptom | Action |
|---|---|
| Quick Action does not appear | Finder menu → View → enable "Show Quick Actions", or System Settings → Privacy & Security → Extensions → Finder Extensions → enable "Send to Obsidian Inbox" |
| Notification "Vault root not found" | The path in Step 5 is wrong. `send-to-inbox.sh` treats its grandparent (the `_product` parent) as the Vault root — recheck your full Vault path. |
| Notification "No files passed in" | The workflow's "Pass input" is not set to `as arguments`. Fix in Automator. |
| Nothing happens (no notification) | Open Console.app and search for "Automator" / "osascript" to inspect errors. |

> **Note**: `send-to-inbox.sh` auto-detects the Vault root from its own location (the parent two levels above `_product/scripts/send-to-inbox.sh` is treated as the Vault). It therefore works regardless of the Vault folder name, but **the path you specify in the Automator script field must be an absolute path** (because Quick Actions run with Finder's default working directory, unrelated to the Vault).

---

#### Method 2: Drag & Drop from file manager

##### Windows

Type `%USERPROFILE%\Obsidian-Top\raw\inbox` into Explorer's address bar and press Enter → drag-and-drop files into the opened folder.

##### Mac

In Finder, open **Go → Go to Folder...** (Cmd + Shift + G) → enter `~/Obsidian-Top/raw/inbox` → drag-and-drop files into the opened folder.

---

#### Method 3: Gateway folder (`~/Obsidian-Inbox/`)

A convenient drop point outside the Vault: create an `Obsidian-Inbox/` folder in your home directory, drop files in, then move them to `raw/inbox/` by running the `actions/C-gateway` launcher.

##### Initial setup

**Windows (PowerShell)**

```powershell
mkdir "$env:USERPROFILE\Obsidian-Inbox"
```

It is convenient to register the folder in Explorer's Quick Access sidebar.

**Mac (Terminal)**

```bash
mkdir -p ~/Obsidian-Inbox
```

It is convenient to register the folder in the Finder sidebar.

##### Operation (Win/Mac common)

1. Place files in `~/Obsidian-Inbox/` (Mac) or `%USERPROFILE%\Obsidian-Inbox\` (Windows).
2. Double-click the `actions/C-gateway` launcher (Win: `.bat` / Mac: `.command`) → files move to `raw/inbox/`.
3. Launch `actions/1-ingest` to convert into atomic notes.

##### Mac option: resident auto-start (LaunchAgent, optional)

To skip the manual `C-gateway` step each time, macOS users can register a LaunchAgent that monitors `~/Obsidian-Inbox/` every 30 seconds and auto-moves files to `raw/inbox/`.

```bash
cp ~/Obsidian-Top/_product/scripts/com.obsidian.gateway-watch.plist ~/Library/LaunchAgents/
launchctl load ~/Library/LaunchAgents/com.obsidian.gateway-watch.plist
```

To disable:

```bash
launchctl unload ~/Library/LaunchAgents/com.obsidian.gateway-watch.plist
```

Only the file-move step (lightweight) runs as a daemon — heavy processing like ingest remains manual. Windows has no equivalent option (Windows users rely on manual `C-gateway.bat`).

---

#### Supported file formats

| Format | Auto processing |
|---|---|
| `.md` / `.txt` | ✅ Auto-converted into `wiki/atomic/` |
| `.pdf` | ✅ Auto-converted via MarkItDown |
| `.docx` / `.doc` | ✅ Auto-converted via MarkItDown |
| `.xlsx` / `.xls` | ✅ Auto-converted via MarkItDown |
| `.pptx` / `.ppt` | ✅ Auto-converted via MarkItDown |
| `.png` / `.jpg` / `.jpeg` / `.gif` / `.webp` / `.bmp` / `.tiff` | ✅ Saved under `wiki/assets/YYYY-MM/` (no content extraction) |

---

### D. Write a daily note

Use the Templater plugin's **Alt + D** (Windows) / **Option + D** (Mac) to open the template selector, choose `daily-note`, and a `YYYY-MM-DD_daily.md` file is auto-created under `workspace/memos/daily/`.

| OS | Hotkey |
|---|---|
| Windows | **Alt + D** |
| Mac | **Option + D** |

> The above is the Templater default. You can reassign "Templater: Open Insert Template modal" to any key under Obsidian's **Settings → Hotkeys**.

---

### E. Write a scratch note

In Obsidian, show the `workspace/memos/scratch/` folder, right-click it (Mac: secondary click or Control + click) → **New note** → enter a title. The Templater template auto-names it as `YYYY-MM-DD_HH-mm_scratch_<title>.md`.

---

### F. Ask Claude to save

In Claude Code or Claude Desktop, say:

```
save this
```
```
save as md
```

---

## 2. Automated processing flow

```
File arrives in raw/inbox/ (or Ctrl+Alt+I / Cmd+Option+I / Web Clipper)
    ↓ Manually launch `actions/1-ingest` (double-click)
File type detection
    ├─ Image (.png/.jpg/.jpeg/.gif/.webp/.bmp/.tiff)
    │       → saved to wiki/assets/YYYY-MM/ (no content extraction)
    │       → logged in log.md
    │
    └─ Text / Office / PDF
            ↓
        Convert via MarkItDown (for PDF/Word/Excel/PPT)
            ↓
        Sensitivity scan
            ├─ Sensitive content detected → quarantined in raw/.quarantine/ (review needed)
            └─ Clean → auto-classification
                ├─ Research / comparison / analysis → wiki/atomic/analysis/
                ├─ Decisions / policies / ADR-style → wiki/atomic/decisions/
                └─ Other                            → wiki/atomic/insights/
                    ↓
                Frontmatter applied (title / source / created / confidence / review_status)
                    ↓
                WikiLinks auto-added (links to existing Wiki pages)
                    ↓
                Original archived to raw/archive/YYYY-MM/
                    ↓
                log.md and index.md updated
```

---

## 3. Writing memos (workspace)

`workspace/` is a free-form editing area for the user, organized into 3 purpose-specific subfolders.

| Subfolder | Purpose | Operation | Saved to |
|---|---|---|---|
| **daily** | Time-axis memos (daily work log) | `Alt + D` (Win) / `Option + D` (Mac) → `daily-note` | `workspace/memos/daily/YYYY-MM-DD_daily.md` |
| **scratch** | Temporary memos (ideas, meeting notes, drafts) | Right-click `workspace/memos/scratch/` → New note | `workspace/memos/scratch/YYYY-MM-DD_HH-mm_scratch_<title>.md` |
| **projects** | Theme-based long-term work area (per-project design docs, plans, progress) | Manually create a `workspace/projects/{project-name}/` folder and edit freely | `workspace/projects/{name}/00-index.md` etc. |

### How to use the projects folder

Long-running per-project materials go under `workspace/projects/{name}/`:

- **Design docs / plans**: `00-index.md` (hub) / `10-plan.md` (plan) / `20-progress.md` (progress) / `30-decisions.md` (decisions)
- **Theme-related research notes, meeting notes**: derivative materials tied to the project

Files in `projects/` are excluded from automatic ingest (long-term editing zone). To wiki-ize them, manually copy into `raw/inbox/`.

### Wiki-izing workspace memos

To wiki-ize a memo in `workspace/`, manually copy it into `raw/inbox/` and run `actions/1-ingest`.

---

## 4. Ask the Wiki

Ask Claude Code or Claude Desktop in natural language:

```
Is there anything in the wiki about XX?
```
```
Tell me what decisions were made last week.
```
```
List all analysis pages.
```

Claude searches `wiki/atomic/` and answers. When citing pages with confidence < 0.8, Claude appends "let me know if this differs from your assumption" as a reminder.

---

## 5. Check status via the Wiki dashboard

Open `wiki/atomic/_dashboard.md` in Obsidian to see:

- Pages awaiting review
- Low-confidence pages (`_unsorted`)
- Recently added pages (last 30)
- Counts per category

---

## 6. Manage outputs

Claude-generated artifacts are saved under `output/YYYY-MM/`, with state managed via `_meta.md`.

- Open `output/index.md` in Obsidian to see a Dataview-rendered list.
- Adding a new version automatically sets `supersedes`.
- Status flows manually: `draft` → `review` → `approved`.

---

## 7. Update the Wiki via @claude: comments

Embed the following comments in Wiki pages; launching `actions/5-comment-scan` processes them in batch:

| Command | Action |
|---|---|
| `%% @claude:update ~ %%` | Update the indicated location |
| `%% @claude:review ~ %%` | Return review comments |
| `%% @claude:question ~ %%` | Answer a question |
| `%% @claude:link ~ %%` | Suggest related links |

---

## 8. Reviewing processing results

### Inspecting log.md

`log.md` at the Vault root records every processed action.

```
{YYYY-MM-DD HH:mm} | ingest       | filename -> wiki\atomic\insights\title.md (confidence: 0.75)
{YYYY-MM-DD HH:mm} | quarantine   | filename -> raw/.quarantine/ (pattern: email)
{YYYY-MM-DD HH:mm} | wikilink     | wiki\atomic\analysis\title.md related: 3 added
{YYYY-MM-DD HH:mm} | comment-scan | @claude:update in wiki\atomic\...
```

### Running the health check manually

```powershell
& "$env:USERPROFILE\Obsidian-Top\_product\scripts\lint-check.ps1"
```

---

## 9. When a secret is quarantined

If a file lands in `raw/.quarantine/`:

1. Check the quarantine reason in `log.md` (e.g., `pattern: email`).
2. Open the file in `raw/.quarantine/` and inspect the content.
3. **False positive**: move it back to `raw/inbox/` → it will be re-converted on the next automatic processing.
4. **Truly sensitive**: delete the file or update the policy.

> **Option**: Use `actions/E2-quarantine-review` for Claude-assisted automatic review (auto-classifies into 3 buckets: re-ingest candidates / confirmed sensitive / user-review-required).

---

## 10. Running batches manually

### Recommended: launch via the operations menu

For routine usage, open `actions/operations-menu.md` in Obsidian and click the "Run" link for the desired operation (see the [Launch methods](#launch-methods-2-options) under "Batch operation policy"). The operations menu reflects your current master / sub mode and is designed to avoid confusion and accidental execution.

| Operation | Operations menu item |
|---|---|
| inbox → wiki conversion | **1 ingest** |
| atomic-to-atomic links | **2 wikilink** |
| Systemic promotion (atomic → systemic) | **3 atomic-to-systemic** + **3a synthesize** |
| @claude comment processing | **5 comment-scan** |
| Output management | **7 output** |
| Periodic review | **A periodic-review** |
| Add a new domain | **D new-domain-suggester** |

### Direct shell execution (advanced)

Bypassing the operations menu, you can invoke scripts directly from the shell (useful for automation scripts or CI integration).

#### Windows (PowerShell)

```powershell
# inbox conversion
& "$env:USERPROFILE\Obsidian-Top\_product\modules\ingest\scripts\ingest-batch.ps1"

# @claude comment scan
& "$env:USERPROFILE\Obsidian-Top\_product\modules\obsidian-comments\scripts\comment-scan.ps1"

# output management
& "$env:USERPROFILE\Obsidian-Top\_product\modules\output-mgmt\scripts\output-manage.ps1"
```

#### Mac (Terminal: zsh / bash)

```bash
# inbox conversion
bash ~/Obsidian-Top/_product/modules/ingest/scripts/ingest-batch.sh

# @claude comment scan
bash ~/Obsidian-Top/_product/modules/obsidian-comments/scripts/comment-scan.sh

# output management
bash ~/Obsidian-Top/_product/modules/output-mgmt/scripts/output-manage.sh
```

> Replace the Vault name `Obsidian-Top` with your own (see the note under "Module management").

---

## 11. Adding a new domain

Domains (systemic-knowledge zones under `wiki/systemic/{domain}/`) can be freely added per user. We recommend the **4-step semi-automated flow** below over manual editing.

### Step 1: Let the AI propose new domain candidates

Double-click `actions/D-new-domain-suggester` (Mac: `.command` / Win: `.bat`). Claude reads `evolution/patterns/{YYYY-MM}_新ドメイン候補.md` and proposes new domains.

- If the input file is empty (no unclassified atomic notes), no proposal is generated and the command exits.
- Only candidates with confidence ≥ 0.7 are written to `evolution/patterns/{YYYY-MM}_新ドメイン提案.md`.
- Each candidate has an **"adopt: false"** field (initial value, before user editing).

> Prerequisite: Run `3-atomic-to-systemic.bat` beforehand so that atomic notes with confidence < 0.8 are aggregated into `evolution/patterns/{YYYY-MM}_新ドメイン候補.md`.

### Step 2: Review and edit the proposal file

Open `evolution/patterns/{YYYY-MM}_新ドメイン提案.md` in Obsidian. Each candidate uses the following format:

```markdown
### Domain name: data-science

- **Adopt**: false                          ← change to true to adopt
- **Japanese label**: データサイエンス
- **Confidence**: 0.85
- **Rationale**: ...
- **Classification keywords**: data, statistics, ml-pipeline
- **Exclusion keywords**: legacy, deprecated

#### Chapters

| NN | Title | Keywords |
|---|---|---|
| 01 | Introduction & overview | introduction, overview |
| 02 | Statistical foundations | statistics, testing |
```

To adopt a candidate, **change "Adopt" to `true`**. You may also edit:
- Domain name (lowercase + hyphens)
- Classification keywords (comma-separated)
- Chapter structure (add or remove rows)

To reject a candidate, leave `false` or delete the entire `### Domain name: ...` section.

### Step 3: Run the adoption batch

Double-click `actions/D-new-domain-suggester-adopt` (Mac: `.command` / Win: `.bat`), or run `D-new-domain-suggester` in adopt mode directly (Win: `D-new-domain-suggester.bat -Adopt` / Mac: `D-new-domain-suggester.command --adopt`). Only **candidates with adopt: true** are processed automatically:

1. Append the new domain section to `_instance/modules/atomic-to-systemic/systemic-domains.md`.
2. Create the `wiki/systemic/{newdomain}/` folder.
3. Generate a `wiki/systemic/{newdomain}/_MOC.md` skeleton.
4. Rename the proposal file to `_新ドメイン採用済_{YYYY-MM-DD}.md` (history retention).

If a domain with the same name already exists, it is skipped (collision avoidance). **Candidates with adopt: false are not processed.**

### Step 4: Next atomic-to-systemic run classifies into the new domain

From the next run of `actions/3-atomic-to-systemic`, the new domain is included in classification. Follow up with `actions/3a-atomic-to-systemic-synthesize` to AI-author the chapter body text.

### Direct editing also works

You can edit `_instance/modules/atomic-to-systemic/systemic-domains.md` directly in Obsidian (Markdown domain definition file). To add a new domain, append a `## Domain: <name>` section. See the "## Usage" section in that file for details.

## 12. FAQ

**Q: Files in inbox aren't being processed.**
A: Manually run `actions/1-ingest` (double-click). Image formats are not yet supported.

**Q: Web Clipper (Alt+Shift+O) creates an empty untitled file at the vault root on first invocation.**
A: The keyboard shortcut operates in "immediate clip" mode; on the first invocation, Web Clipper hasn't finished initializing, so an empty file is created at Obsidian's default save location (the vault root). From the second invocation onward, it works correctly. **Recommended workaround: click the extension icon and use the Clip button** — that path works correctly from the first invocation. If you use the keyboard shortcut, manually delete the empty untitled file at the vault root.

**Q: A file remains in inbox even though it's already in wiki and archive.**
A: Remotely Save's re-sync can push processed files back into inbox. The next batch run (within 30 minutes) automatically moves them to archive. No manual deletion needed.

**Q: Pressing Ctrl+Alt+I (Win) / Cmd+Option+I (Mac) does nothing.**
A: On Windows, check for the green H icon in the system tray. If missing, run `Start-Process "$env:USERPROFILE\Obsidian-Top\_product\scripts\inbox-hotkey.ahk"`. On Mac, check for the Hammerspoon hammer icon in the menu bar.

**Q: What happens if I drop the same file into inbox twice?**
A: Duplicate detection via SHA-256 hash skips the second one.

**Q: Daily notes are being duplicated.**
A: If a daily note for the same day already exists, pressing the hotkey makes Templater create a separate file. Open the existing one instead.

**Q: PDF conversion accuracy is low.**
A: PDFs with text embedded as images (scanned PDFs) cannot be converted by MarkItDown. Only text-based PDFs are supported.

**Q: Confidence is low.**
A: Short / unstructured notes get a confidence of 0.65. Using headings and bullet points raises it to 0.75.

**Q: How do I sync to OneDrive / Dropbox / iCloud / other cloud storage?**
A: Remotely Save (Obsidian plugin) auto-syncs every 5 minutes. Manual sync: click the cloud icon in the ribbon. Choose the supported storage backend in Remotely Save's settings.

---
