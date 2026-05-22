# Vault Archivist — Quickstart (30 minutes)

> **Languages: 🇬🇧 English | [🇯🇵 日本語](quickstart.ja.md)**

This guide gets you from zero to your first AI-classified knowledge note in **30 minutes**. Follow the steps for your OS.

---

## What you'll accomplish

By the end of this guide:
1. ✅ Vault Archivist installed on your machine
2. ✅ Obsidian configured with Vault Archivist as a vault
3. ✅ Claude Code CLI authenticated
4. ✅ Master/Sub mode set
5. ✅ First file ingested through the AI pipeline
6. ✅ Cross-device sync ready (optional)

## Prerequisites

| Item | Required | Notes |
|---|---|---|
| **macOS** (12+) or **Windows** (10/11) | ✅ | Linux support coming |
| **Obsidian** | ✅ | <https://obsidian.md/> — free, ~150 MB |
| **Claude account** | ✅ | <https://claude.ai/> — Max plan or pay-as-you-go |
| **Disk space** | ~500 MB | Vault + Claude CLI + dependencies |
| **Cloud storage** (OneDrive, Dropbox, etc.) | Optional | Only if you need multi-device sync |

## How you'll talk to Claude

Vault Archivist works with **three** Claude interfaces. Pick whichever feels natural:

| Interface | "Save to vault" works? | Setup |
|---|---|---|
| **Claude Code (CLI)** | ✅ Native (built-in Read/Write) | Required (this guide) |
| **Claudian (Obsidian plugin)** — recommended for in-Obsidian use | ✅ Native (runs inside the vault) | See [setup-claudian.md](setup-claudian.md) |
| **Claude Desktop App** (Chat / Cowork) | ⚠️ Copy-paste by default — set up MCP filesystem (advanced) to enable direct writes | See [ai-tools/new-user-setup.ja.md](ai-tools/new-user-setup.ja.md) Step 3 |

You can use all three side-by-side. For this 30-minute quickstart, the **CLI** path is the most direct.

---

## Step 1: Download Vault Archivist (5 min)

1. Go to [Releases](https://github.com/vault-archivist/vault-archivist/releases)
2. Download `Vault-Archivist-v1.0.0.zip` (latest version)
3. Extract to a folder, e.g.:
   - **macOS**: `~/Vault-Archivist/`
   - **Windows**: `C:\Users\[username]\Vault-Archivist\`

## Step 2: Install prerequisites (10 min)

### Obsidian (required)

Install from the official site: <https://obsidian.md/> (free, ~150 MB).

### Claude Code CLI (required)

Official guide: <https://docs.claude.com/en/docs/claude-code>. Summary:

**macOS**:
```bash
# Install Homebrew first if needed: https://brew.sh/
brew install --cask claude          # or: npm install -g @anthropic-ai/claude-code
brew install jq coreutils pandoc    # required by Vault Archivist batches
```

**Windows**:
```powershell
# Install Node.js first from https://nodejs.org/
npm install -g @anthropic-ai/claude-code
```

For detailed steps and troubleshooting, see [_onboarding/platform/setup-mac-main.md](platform/setup-mac-main.md) (Mac) / [_onboarding/platform/windows-initial-setup.md](platform/windows-initial-setup.md) (Windows).

## Step 3: Authenticate Claude (2 min)

In Terminal / PowerShell:

```bash
claude /login
```

Follow the OAuth prompts. Once you see "Logged in as <your-email>", you're ready.

## Step 4: Run setup (5 min)

### macOS

1. Open Finder, navigate to `~/Vault-Archivist/`
2. Right-click `_onboarding/setup-mac.command` → **Open** (security prompt confirms once)
3. Choose **M (Master)** when prompted
4. Wait for setup completion (~30 seconds)

### Windows

1. Open File Explorer, navigate to `C:\Users\[username]\Vault-Archivist\`
2. Double-click `_onboarding/setup-windows.bat`
3. Choose **M (Master)** when prompted
4. Wait for setup completion

## Step 5: Open Obsidian (3 min)

1. Open Obsidian
2. Click **"Open folder as vault"**
3. Select your `Vault-Archivist` folder
4. Trust the vault when prompted
5. Install the **Remotely Save** plugin if you want multi-device sync:
   - Settings → Community plugins → Browse → "Remotely Save" → Install + Enable
6. Configure Remotely Save to connect to your cloud (OneDrive recommended)

## Step 6: Your first ingest (5 min)

1. Open Finder/Explorer to `~/Obsidian-Inbox/` (created automatically)
2. Drop a `.md` file into the folder. For example:
   ```markdown
   # Test note
   This is my first knowledge note for Vault Archivist.
   ```
3. In Obsidian, find `actions/operations-menu.ja.md`
4. Click the "実行" (Execute) link for **1-ingest**
5. Watch the terminal pop up showing classification
6. After ~10 seconds, check `wiki/atomic/insights/` (or whichever category was assigned)
7. You'll see your note with auto-generated frontmatter (tags, summary, key points)

🎉 **Congratulations.** Vault Archivist just captured your first knowledge item.

---

## Next steps

### Try more actions

Open `actions/operations-menu.ja.md` and explore:
- **2-wikilink** — Build links between atomic notes
- **A-periodic-review** — Run a monthly review (generates a summary report)
- **3-atomic-to-systemic** — Promote atomic notes into systemic knowledge

### Set up multi-device

Want to use both Mac and Windows? See [_onboarding/setup-mac-メイン環境.md](setup-mac-メイン環境.md) for full multi-device setup with Remotely Save.

### Install recommended plugins

- **Claudian** — Chat with Claude inside Obsidian, with vault context: [setup-claudian.md](setup-claudian.md)
- **Dataview** — Dynamic tables and queries: [setup-dataview.md](setup-dataview.md)
- **Mindmap Nextgen** — Visualize note hierarchies: [setup-mindmap-nextgen.md](setup-mindmap-nextgen.md)

### Read the docs

- **Architecture overview**: [_docs/architecture.md](../_docs/architecture.md)
- **Master operation policy**: [_product/policies/マスター運用ポリシー.md](../_product/policies/マスター運用ポリシー.md)
- **Troubleshooting**: [troubleshooting.md](troubleshooting.md)

## Troubleshooting (quick)

| Symptom | Check |
|---|---|
| `_onboarding/setup-mac.command` says "permission denied" | Right-click → "Open" instead of double-click |
| `claude` command not found | Restart Terminal after CLI install |
| Ingest does nothing | Check ~/Obsidian-Inbox/ has files; check terminal for errors |
| Files don't sync to other device | Verify Remotely Save settings; see setup-mac-メイン環境.md |

Full troubleshooting: [troubleshooting.md](troubleshooting.md)

## Get help

- **Bug reports / feature requests**: [GitHub Issues](https://github.com/vault-archivist/vault-archivist/issues)
- **Q&A and community tips**: [GitHub Discussions](https://github.com/vault-archivist/vault-archivist/discussions)
- **Commercial inquiries**: <hello.vault.archivist@gmail.com>

---

**Welcome to Vault Archivist. Capture once. Recall forever.**
