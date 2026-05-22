---
title: Setting up Mac as the primary environment
type: onboarding
audience: adopters / vendor
last_updated: 2026-05-12
related_bl: [BL-9]
---

# Setting up Mac as the primary environment

This document describes the setup needed to run **full production use on Mac, including batch execution**. If you only use Mac as a "viewing sub" device, the OneDrive sync via Remotely Save is enough and these steps are unnecessary.

---

## Prerequisites

- macOS 13 (Ventura) or later recommended
- Apple Silicon (M1+) or Intel both supported
- Homebrew installed (installation appears in Step 1 below)
- Internet connection
- Vault synchronized to `~/Obsidian-Top/` via Remotely Save (Windows is master)

## Master / Sub policy prerequisite

`_instance/master.json` records **which machine is the master**. When promoting Mac to primary, choose one of:

| Option | Behavior | Recommendation |
|---|---|---|
| **A. Windows stays master, Mac is sub** | Batches run on Windows; Mac is viewer + Obsidian-Inbox dropper | ◎ Current recommendation |
| **B. Switch to Mac master, Windows sub** | Batches run on Mac; Windows demoted to viewer | ○ Full Mac migration |
| **C. Parallel operation** | Both run batches (collision risk) | ✗ Not recommended |

This document targets **B (Mac master switch)** as the end goal, while ensuring **A (Mac sub)** works as an intermediate step.

---

## Overall flow

```
[1] Homebrew + base tools (claude / jq / pandoc etc.)
       ↓
[2] claude CLI authentication (claude /login)
       ↓
[3] Vault sync verification (Remotely Save → ~/Obsidian-Top/)
       ↓
[4] Grant execute permission to .command files (chmod +x)
       ↓
[5] Create ~/Obsidian-Inbox/ directory
       ↓
[6] Smoke test (validate gateway / ingest with 1 file)
       ↓
[7] (Optional) Switch Mac to master (update _instance/master.json)
```

---

## Step 1: Install Homebrew + base tools

### 1-1. Homebrew

If not installed:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

After installation, restart Terminal or run:

```bash
# Apple Silicon (M1+)
eval "$(/opt/homebrew/bin/brew shellenv)"

# Intel Mac
eval "$(/usr/local/bin/brew shellenv)"
```

### 1-2. Required packages

```bash
brew install jq coreutils pandoc shellcheck
```

| Tool | Purpose | Required |
|---|---|---|
| `jq` | Parsing Claude CLI JSON responses | ◎ Required |
| `coreutils` | Provides `gtimeout` (timeout handling) | ◎ Required |
| `pandoc` | Convert planning doc MD → HTML | ○ For PDF regeneration |
| `shellcheck` | `.sh` syntax check | ○ For development |

### 1-3. MarkItDown (PDF / docx / pptx conversion, optional)

Windows ingest-batch uses MarkItDown to convert binaries to Markdown; the Mac **only supports text `.md`**. If you also want to process binaries:

```bash
brew install pipx
pipx install markitdown
pipx ensurepath
```

Note: Mac `ingest-batch.sh` does not yet invoke markitdown. For now, process binaries on Windows.

### 1-4. Claude CLI (official)

```bash
brew install claude
# Or via npm:
npm install -g @anthropic/claude-cli
```

Details: https://docs.claude.com/en/docs/claude-code/setup

---

## Step 2: claude CLI authentication

```bash
claude /login
```

A browser opens for Anthropic / Claude account login. With a Max plan, `-p` mode is included at a fixed price.

Verify:

```bash
echo "Hello" | claude -p
```

A short response means authentication succeeded.

---

## Step 3: Verify vault sync

### 3-1. Obsidian + Remotely Save prerequisites

Confirm the vault is mounted at `~/Obsidian-Top/` and that Remotely Save's `ignore paths` setting matches the Windows side.

### 3-2. Verify basic files exist

```bash
ls ~/Obsidian-Top/CLAUDE.md
ls ~/Obsidian-Top/_planning/specs/01-overview.md
ls ~/Obsidian-Top/_product/scripts/
ls ~/Obsidian-Top/actions/
```

If all are present, sync is OK.

### 3-3. Vault path note

This guide assumes the vault is at `~/Obsidian-Top/`. If you use a different path, each script resolves via `BASH_SOURCE`, so it still works.

---

## Step 4: Grant execute permission to .command files

Remotely Save sync drops the executable bit (`+x`). Run once:

```bash
cd ~/Obsidian-Top
chmod +x actions/*.command
chmod +x _product/modules/ingest/scripts/*.sh
chmod +x _product/modules/rules-mirror/mac/*.sh
chmod +x _product/scripts/*.sh
```

Verify:

```bash
ls -l actions/*.command
# -rwxr-xr-x ... 1-ingest.command  ← x set = OK
```

### 4-1. Handling Gatekeeper warnings

On first double-click, macOS may warn "developer cannot be verified":

1. **System Settings → Privacy & Security → Security**
2. Next to "`X-xxx.command` was blocked", click **"Open Anyway"**
3. Approve in the authentication dialog.

Alternatively, launch from Terminal is quicker:

```bash
~/Obsidian-Top/actions/1-ingest.command
```

---

## Step 5: Create ~/Obsidian-Inbox/ directory

Where to drop files for ingestion from Mac:

```bash
mkdir -p ~/Obsidian-Inbox
```

Files dropped here are transferred to `~/Obsidian-Top/raw/inbox/` during `1-ingest.command` Stage 1 (gateway-watch).

---

## Step 6: Smoke test

### 6-1. Dummy file injection

```bash
cat > ~/Obsidian-Inbox/test-mac-ingest.md << 'EOF'
# Mac setup smoke test

This note validates the Mac version of ingest-batch.sh.

## Content

- Running 1-ingest.command on Mac for the first time
- Confirming gateway → ingest → image-ocr all work end-to-end
EOF
```

### 6-2. Run 1-ingest.command

From Terminal:

```bash
~/Obsidian-Top/actions/1-ingest.command
```

Expected output:

```
=== 1-ingest manual run (Mac) ===
--- Stage 1: gateway-watch ---
gateway-watch: 1 file(s) moved to inbox.
--- Stage 2: ingest-batch ---
processing: test-mac-ingest.md
  -> wiki/atomic/insights/Mac setup smoke test.md
=== ingest-batch done: ok=1 quarantine=0 skip=0 dup=0 ===
--- Stage 3: image-ocr ---
No images found to process.
```

### 6-3. Verify result

```bash
ls ~/Obsidian-Top/wiki/atomic/insights/Mac*
cat ~/Obsidian-Top/log.md | tail -5
```

Success: `wiki/atomic/insights/Mac setup smoke test.md` is generated and the frontmatter contains `tags`, `summary`, `confidence`, `review_status`.

### 6-4. Clean up test data

```bash
rm ~/Obsidian-Top/wiki/atomic/insights/Mac*
rm ~/Obsidian-Top/raw/archive/$(date +%Y-%m)/test-mac-ingest.md
```

---

## Step 7: Master / Sub mode switching (important)

The first launch of `setup-mac.command` shows an **M / S / Q prompt**:

- **M = Master**: Promote this machine to primary (batches enabled)
- **S = Sub**: Demote this machine to secondary (viewer only, no launchers in `actions/`)
- **Q = Quit**: Skip mode selection (configure later via `switch-to-master.command` / `switch-to-sub.command`)

### 7-1. Automatic setup

setup-mac.command runs the following in order:

1. **Runs `setup-new-device.sh` automatically** (revised 2026-05-14):
   - Creates required directories (raw/, wiki/, evolution/ etc., ~25 directories)
   - Grants execute permission to scripts (chmod +x)
   - **If `_instance/` does not exist, copies initial template files from `_product/templates/_instance-init/`**:
     - `_instance/master.json` (placeholder)
     - `_instance/プラグイン定義書.md` (empty template)
     - `_instance/modules/periodic-review/README.md`
   - For existing users (`_instance/` present), the `-d` test **skips them**
   - Patches the global `~/.claude/CLAUDE.md` with the vault preamble
2. **Runs apply-master-mode.sh / apply-sub-mode.sh based on the M/S/Q prompt**:
   - **Master**: updates `_instance/master.json` to this device, copies `_product/launchers/mac/*.command` into `actions/`, installs `operations-menu-master-mac.ja.md` as `actions/operations-menu.ja.md`
   - **Sub**: deletes all `actions/*.bat / *.command`, installs `operations-menu-sub.ja.md` (leaves `master.json` untouched)

### 7-2. Switching later

From the vault root:

```bash
~/Obsidian-Top/_onboarding/switch-to-master.command   # Promote to master
~/Obsidian-Top/_onboarding/switch-to-sub.command      # Demote to sub
```

Confirmation prompt → calls apply-{master,sub}-mode.sh. Idempotent.

### 7-3. Coordination with the Windows side (when promoting Mac to master)

On Windows:

```cmd
C:\Users\<user>\Obsidian-Top\_onboarding\switch-to-sub.bat
```

This clears the Windows-side `actions/` and makes erroneous Windows execution physically impossible.

Also change Remotely Save's **Sync Direction to Increment-pull** (blocks the Win → cloud direction).

### 7-4. Remotely Save ignore for `actions/`

On both Windows and Mac, add to Remotely Save's **"Regex of paths to ignore"**:

```
^actions($|/)
```

Reason: `actions/` is managed locally per device (master/sub differ). Syncing causes conflicts.

---

## Known limitations and next steps

### Mac support status (2026-05-12 — all modules ported to .sh)

| Item | Status | Notes |
|---|---|---|
| `.md` text ingest | ✓ | gateway-watch / ingest-batch |
| Image OCR (BL-8) | ✓ | image-ocr.sh |
| Tag backfill (BL-29) | ✓ | tags-backfill.sh |
| MarkItDown conversion (PDF/docx/pptx) | △ Mac not implemented | Process binaries on Windows |
| BL-21 ADR template application | △ Abbreviated | decisions get `type: adr` only; detail extraction is Windows-side |
| BL-24 body summary / key_points | △ Brief summary only | Detail extraction is Windows-side |
| BL-28 ADR section extraction | △ Windows-side |
| BL-34 multi-lang translation block | △ Frontmatter `original_language` only | Translated body insertion is Windows |
| wikilink-batch (BL-27) | ✓ | wikilink-batch.sh (pre-filter + Claude scoring + bidirectional) |
| auto-review-needs-review (BL-19) | ✓ | auto-review-needs-review.sh |
| quarantine-review (BL-37) | ✓ | quarantine-review.sh |
| periodic-review (BL-19/27/35) | ✓ Mac | summary/details generation supported; focused summary not implemented (Windows recommended) |
| comment-scan | ✓ | comment-scan.sh (detection only; --apply on Windows) |
| atomic-to-systemic | △ Suggestion logic delegated to Windows; Mac lists approved counts |
| new-domain-suggester | ✓ | new-domain-suggester.sh |
| output-manage | ✓ | output-manage.sh (auto meta template) |
| lint-check | ✓ | lint-check.sh (bash -n + shellcheck + jq) |
| generate-pdf | ✓ | generate-pdf.sh (pandoc + Chrome headless, ASCII staging) |
| build-distribution | ✓ | build-distribution.sh (zips _product + _onboarding + actions) |
| git-daily-commit | ✓ | git-daily-commit.sh |
| notify-toast | ✓ | notify-toast.sh (via osascript Notification Center) |
| detect-and-patch-claudemd | ✓ | detect-and-patch-claudemd.sh |
| enable-modules | ✓ | enable-modules.sh |
| setup-new-device | ✓ | setup-new-device.sh |
| rules-mirror | ✓ | mac/rules-mirror-pull.sh (existing) |

### .command launchers

Mac .command counterparts to Windows .bat are placed under `actions/`:
- 1-ingest / 2-wikilink / 3-atomic-to-systemic / 5-comment-scan / 7-output / 8-rules-mirror / 9-lint
- A-periodic-review / B-git-commit / C-gateway / D-new-domain-suggester / E-auto-review / E2-quarantine-review / F-tags-backfill / G-image-ocr

### Recommended operation

- **Mac sub operation**: Continue running all batches on Windows master; use Mac for viewing + Obsidian-Inbox drops
- **Mac primary operation**: After updating `_instance/master.json` per Step 7, use all 17 launchers on Mac
- **Batches needing rich features** should prefer Windows (atomic-to-systemic / periodic-review detailed pattern extraction)

### Mac vs. Windows differences (reference)

- ingest-batch: Mac text-only; Windows uses MarkItDown for binaries
- periodic-review: Mac completes at summary/details generation; Windows additionally produces focused prompts (Claude-driven "3 reviews for this month") and rules-proposals (BL-19 feature B)
- atomic-to-systemic: Mac enumerates candidates; Windows generates detailed proposals with Claude

---

## Troubleshooting

### `command not found: claude`

claude CLI not in PATH. Recheck Step 1-4, or:

```bash
which claude
```

If not installed, reinstall.

### `permission denied` on `.command`

Missing `chmod +x`. Rerun Step 4.

### `gtimeout: command not found`

Missing `brew install coreutils`. Reinstall.

### Claude CLI returns `Authentication required`

Re-authenticate with `claude /login`.

### `jq: command not found`

Missing `brew install jq`.

### Vault is not mounted at `~/Obsidian-Top/`

Remotely Save sync incomplete. Open Obsidian and run a manual Sync. Temporarily raise the Abort Sync threshold (e.g. 99999) and retry.

---

## References

- Planning doc: `_planning/specs/05-operations.md` §5.1 master operation policy, §5.3 batch operations
- Confidentiality policy: `_product/policies/security-policy.md`
- AI agent security: `workspace/projects/AI-agent-security/ガイドブック.md`
- Mac script catalog: `_product/scripts/*.sh` / `_product/modules/ingest/scripts/*.sh`
- Windows version mapping: see "Known limitations" section above
