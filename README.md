# Vault Archivist

> **Your AI agent that helps you capture, organize, and amplify your knowledge.**

[![License](https://img.shields.io/badge/license-PolyForm--Noncommercial--1.0.0-blue.svg)](LICENSE.md)
[![Version](https://img.shields.io/badge/version-1.0.0-green.svg)](https://github.com/vault-archivist/vault-archivist/releases)
[![Languages](https://img.shields.io/badge/languages-🇬🇧%20EN%20|%20🇯🇵%20JA-orange.svg)](README.ja.md)

**Languages: 🇬🇧 English | [🇯🇵 日本語](README.ja.md)**

---

> **Transforming everything you capture into your AI Second Brain.**

## Why Vault Archivist?

Your knowledge has a problem — and it's not your fault:

- **Notes scatter** across apps. Bookmarks here, PDFs there, AI conversations who-knows-where
- **AI chats vanish.** That brilliant insight from yesterday's Claude session? Gone, unless you saved it
- **Search fails you.** When you can't remember the keywords, your old notes might as well not exist
- **Organizing is a chore** you keep postponing — and the pile grows
- **Sharing knowledge with teammates** feels impossible when it lives only in your head

Vault Archivist is built for this. It's a **personal AI agent** that helps you capture, organize, and recall your knowledge — so your real brain is free to think.

## What it does

| You do | Vault Archivist helps you |
|---|---|
| **Drop a file** into `~/Obsidian-Inbox/` (web clip, screenshot, voice memo, document) | Automatically classify it, generate tags, and store it in the right place |
| **Have a conversation with Claude** | Past knowledge surfaces automatically — your AI remembers everything you've saved |
| **Search "that article about X"** | Find it even if you forgot the title — semantic search powered by AI |
| **Stop maintaining manually** | Monthly review batches surface what needs your attention; AI does the routine sorting |
| **Switch between Mac and Windows** | Master/Sub mode keeps your knowledge in sync across devices |

## How it works

Vault Archivist is built on three pillars:

1. **Obsidian** as the local knowledge vault (your files, your machine, no SaaS lock-in)
2. **Claude Code** as the AI agent doing background organization, summarization, and recall
3. **Remotely Save** as the cross-device sync layer (OneDrive / S3 / WebDAV)

### Knowledge lifecycle

```
[Capture] ~/Obsidian-Inbox/        Drop anything here
   ↓ ingest batch (Claude classifies)
[Atomic Layer] wiki/atomic/         One file = one piece of knowledge
   ↓ Claude builds links
[Systemic Layer] wiki/systemic/     Domain knowledge organized like book chapters
   ↓ Q&A
[Recall] Claude conversations, generated outputs
```

### 12 modular components

Vault Archivist is composed of 9 modules (3 core + 6 optional). Pick what you need:

- **core / ingest / launchers** (required): file ingestion, frontmatter generation, batch UI
- **wikilink / atomic-to-systemic** (knowledge structuring)
- **obsidian-comments / periodic-review** (quality management)
- **output-mgmt / rules-mirror** (workflow & multi-device)

See [_docs/architecture.md](_docs/architecture.md) for full details.

## Quickstart

### macOS

1. Download **Source code (zip)** from the latest [Release](https://github.com/vault-archivist/vault-archivist/releases) (GitHub auto-generated archive — no separate build artifact needed)
2. Extract to your home folder (e.g., `~/Vault-Archivist/`)
3. Double-click `_onboarding/setup-mac.command` → choose **M (Master)** when prompted
4. Install dependencies: `brew install jq coreutils pandoc shellcheck`
5. Authenticate Claude CLI: `claude /login`
6. Open Obsidian → "Open folder as vault" → select `~/Vault-Archivist/`
7. Install Remotely Save plugin → connect to OneDrive (or your cloud)
8. Drop a `.md` file into `~/Obsidian-Inbox/` and click `actions/1-ingest.command` in Obsidian
9. Done — Vault Archivist has captured your first knowledge item

### Windows

1. Download **Source code (zip)** from the latest Release (GitHub auto-generated archive)
2. Extract to `C:\Users\[username]\Vault-Archivist\`
3. Double-click `_onboarding/setup-windows.bat` → choose **M (Master)**
4. Install Claude Code via npm: `npm install -g @anthropic-ai/claude-code`
5. Authenticate: `claude /login`
6. Open Obsidian → "Open folder as vault" → select the extracted folder
7. Install Remotely Save plugin → connect to OneDrive
8. Drop a file into `%USERPROFILE%\Obsidian-Inbox\` and click `actions/1-ingest.bat`
9. Done

Detailed setup: [_onboarding/SETUP.md](_onboarding/SETUP.md) — full menu with quickstart, OS guides, plugins, and AI tool integration

## License

Vault Archivist is released under **PolyForm Noncommercial License 1.0.0** ([LICENSE.md](LICENSE.md)).

- ✅ **Free for personal use, education, research, and noncommercial organizations**
- ✅ Modification and redistribution permitted under the same terms
- ❌ Commercial use requires a separate license

### Commercial inquiries

For commercial deployment, organizational rollout, or alternative licensing, please contact:

📧 **`hello.vault.archivist@gmail.com`**

## Support & Community

- **Issues**: [GitHub Issues](https://github.com/vault-archivist/vault-archivist/issues) for bug reports and feature requests
- **Discussions**: [GitHub Discussions](https://github.com/vault-archivist/vault-archivist/discussions) for Q&A, tips, and showcase
- **Sponsor**: [GitHub Sponsors](https://github.com/sponsors/vault-archivist) if Vault Archivist helps you

## Roadmap

See [_docs/architecture.md](_docs/architecture.md) for the technical roadmap and module dependency map.

## Acknowledgments

Vault Archivist stands on the shoulders of:
- [Obsidian](https://obsidian.md/) — local-first knowledge management
- [Claude Code](https://docs.claude.com/en/docs/claude-code) — AI agent SDK
- [Remotely Save](https://github.com/remotely-save/remotely-save) — cross-cloud sync

---

**Vault Archivist** — Transforming everything you capture into your AI Second Brain.
