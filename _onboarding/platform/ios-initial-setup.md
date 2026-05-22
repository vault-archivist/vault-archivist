# Handoff: iOS Initial Setup

**Assumptions**
- Windows PC (master) has built the vault and is syncing with OneDrive
- iOS is **for viewing and light input only** (batches and write authority live on the master PC)
- Vault is at OneDrive `/Apps/remotely-save/Obsidian-Top/`

**Estimated time**: 15–20 min

---

## Step 1: Install Obsidian iOS

1. Search "**Obsidian**" in the App Store
2. Install **Obsidian - Connected Notes** (developer: Obsidian)
3. Launch the app

---

## Step 2: Create a new (local) vault

Obsidian iOS defaults to iCloud storage, but since we **sync with OneDrive via Remotely Save**, create the vault in local storage.

1. On the welcome screen, **"Create new vault"**
2. Vault name: `Obsidian-Top`
3. **Turn OFF "Store in iCloud"** (important — local only)
4. Tap **"Create"**
5. An empty vault opens

---

## Step 3: Enable Community Plugins

1. Lower-left **gear icon** → Settings
2. Left menu **"Community plugins"**
3. Tap **"Turn on community plugins"** → confirm **"Turn on"**

---

## Step 4: Install Remotely Save plugin

1. Settings → Community plugins → tap **"Browse"**
2. Search `Remotely Save`
3. Select **Remotely Save** → **Install**
4. After install, tap **Enable**
5. **Remotely Save** appears at the bottom of the Settings left menu

---

## Step 5: Configure Remotely Save

### 5-1. Apply safety settings BEFORE Auth (required, v1.7 lesson)

⚠ **Configure these before Auth**. After Auth, the initial sync runs as Bidirectional and an empty vault can overwrite remote (same conditions as the v1.7 incident).

Scroll down to **Advanced Settings**:

| Setting | Value |
|---|---|
| **Sync Direction** | **`Incremental Pull And Delete`** |
| **Abort Sync If Modification Above Percentage** | **`100`** |
| **Sync _ Files Or Folders** | **Enable** |
| **Sync Config Dir** | **Enable** |

In **Basic Settings**, enter the following in **"Regex Of Paths To Ignore"** (one per line):

```
\.DS_Store
\.obsidian/workspace\.json
\.obsidian/workspace-mobile\.json
\.obsidian/app\.json
work/
```

### 5-2. OneDrive authentication

1. Settings → open **Remotely Save**
2. **Remote service** → **OneDrive (App Folder)**
   - ⚠ `OneDrive (Full)` is a PRO paid feature → do not select
3. Tap **Auth** → Safari opens
4. Sign in with your **personal Microsoft account** (same one used on Windows PC)
   - ⚠ Use the personal account, not a work account
5. Tap "Allow" → return to Obsidian
   - If Safari doesn't auto-return, manually switch to the Obsidian app

### 5-3. Verify OneDrive folder name

1. Open https://onedrive.live.com in a browser
2. Confirm the root has an **`Apps` folder** (English)
3. If it shows as **`アプリ`**:
   - Long-press → **Rename** → rename to `Apps` (English)
   - ⚠ Known issue when using a Microsoft account in Japanese locale (discovered in v1.6)

### 5-4. Basic settings

Settings → Remotely Save:

| Setting | Value |
|---|---|
| Change The Remote Base Directory | Enter `Obsidian-Top` → **tap Confirm** (required) |
| Empty File Handling | **Skip** |
| Encryption Password | **leave empty** |

| Setting | Value |
|---|---|
| Schedule For Auto Run | `every 5 minutes` |
| Run Once On Start Up Automatically | `sync once after 10 seconds of start up` |
| Show Last Successful Sync In Status Bar | **ON** |
| Regex Of Paths To Ignore | the 5 lines above (newline-separated) |

### 5-5. Advanced settings

| Setting | Value |
|---|---|
| **Sync _ Files Or Folders** | **Enable** (required to sync `_system/`) |
| **Sync Config Dir (experimental)** | **Enable** (for plugin sync) |
| Deletion Destination | `system trash (default)` |
| Action For Conflict | `newer version survives (default)` |
| **Abort Sync If Modification Above Percentage** | **`100`** (temporarily lifted for initial download) |
| **Sync Direction (experimental)** | **`Incremental Pull And Delete`** (initial = Pull Only; change after success) |

---

## Step 6: Initial sync (download)

1. **Completely quit** Obsidian (home button or swipe) → relaunch
2. Open the vault again
3. Tap the **cloud icon (Remotely Save)** in the left sidebar → run sync
4. All files download from OneDrive (`_system/`, `wiki/`, `raw/` etc.)
5. Status bar shows **"Synced xx files"** = success

**⚠ Troubleshooting: files don't sync (observed in the field)**

If you Disable → Enable Remotely Save, Sync Direction can reset to **`Push` (upload)**. In that state files won't download to iOS.

Fix:
1. Settings → Remotely Save → verify Sync Direction is `Incremental Pull And Delete`
2. If it's `Push`, change to `Incremental Pull And Delete`
3. Advanced Settings → run **"Reset local internal cache/databases"**
4. Tap the cloud icon to re-sync

---

## Step 7: Revert settings after first success (important)

| Setting | Restored value |
|---|---|
| Abort Sync If Modification Above Percentage | **`50`** (back to default; re-enable protection) |
| Sync Direction | **`Bidirectional`** (revert to two-way sync) |

---

## Step 8: Verify

1. Confirm the file tree shows `_system/`, `raw/`, `wiki/` etc.
2. Open `_planning/specs/01-overview.md` and confirm content displays
3. Open `raw/inbox/` and create a new note
4. After 5 minutes (or tap the cloud icon) → confirm it reflects on the PC Obsidian

---

## Recommended zones on iOS

| Zone | Use |
|---|---|
| `raw/inbox/` | Drop ideas/memos → PC batch processes them |
| `workspace/memos/scratch/` | Temporary work memos |
| `wiki/`, `_system/` | **View only** (editing happens on the master PC) |

---

## Change history

| Date | Change |
|---|---|
| 2026-04-20 | Initial version |
| 2026-04-20 | Added troubleshooting to Step 6 (Disable→Enable resets Sync Direction to Push) |
