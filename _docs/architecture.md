# Architecture Overview — Vault Archivist

> **Languages: 🇬🇧 English | [🇯🇵 日本語](architecture.ja.md)**

This document explains the design philosophy, structure, and module composition of Vault Archivist for those who want to understand the system beyond the README.

---

## Design Philosophy

Vault Archivist is an AI agent designed to **transform your scattered personal records into an AI Second Brain**. Personal knowledge assets (email, web articles, notes, work files, AI conversations, etc.) tend to scatter across tools and devices, causing problems such as:

- Information dispersed across multiple apps and services — hard to find when needed
- Insights from AI conversations become disposable
- Old notes can't be rediscovered without remembering the right keywords
- Organizing is a manual burden that doesn't scale — the "later" pile grows
- The same knowledge base can't be shared across multiple devices

Vault Archivist solves these as a **personal AI agent that captures, organizes, and recalls everything you collect**. You focus on capturing; the AI handles organization and recall.

### Three foundations

1. **Obsidian** — your local-first knowledge vault (your files, your machine, no SaaS lock-in)
2. **Claude Code** — the AI agent that organizes, summarizes, and recalls your knowledge in the background
3. **Remotely Save** — the cross-device sync layer (OneDrive / S3 / WebDAV / Dropbox / etc.)

### Six design principles

| # | Principle | Implementation |
|---|---|---|
| 1 | **Modular decoupling** | Each module is self-contained under `_product/modules/{name}/`. Unused modules can be removed without affecting others |
| 2 | **Data layer / Function layer separation** | User data (`workspace/` `wiki/` `raw/`) is physically separated from system files (`_product/` `_instance/`) |
| 3 | **Single-master write principle** | Wiki writes and batch processing happen on exactly one Master device. Sub devices are read-only |
| 4 | **OS-native shell + Claude Code delegation** | PowerShell / shell + Claude Code CLI completes the loop |
| 5 | **Single Source of Truth (SSoT)** | Information is never duplicated. `.claude/rules/` is mirrored from `_product/rules/` via the `rules-mirror` module |
| 6 | **Distribution immutability** | `_` prefixed folders (`_product/` `_onboarding/`) are updated by the vendor. Users customize via override paths in `_instance/` |

---

## Knowledge Lifecycle

Knowledge in Vault Archivist flows through four stages:

```
[Capture] raw/inbox/              External raw inputs (notes, web clips, PDFs, Office documents, AI chats)
   ↓ ingest batch (Claude classifies, scans for secrets, generates frontmatter)
[Preserve] raw/archive/            Original preservation
   ↓ atomic-ize
[Atomic Layer] wiki/atomic/        One file = one piece of knowledge (analysis / decisions / insights)
   ↓ atomic-to-systemic integration
[Systemic Layer] wiki/systemic/    Domain knowledge organized like book chapters
   ↓ recall via Claude Q&A
[Use] Claude conversations, generated outputs
```

### Parallel flows

- **Personal work flow**: When you want to wiki-ize notes in `workspace/memos/`, manually copy them to `raw/inbox/` and run ingest.
- **Vault evolution flow**: `evolution/` zone implements a self-improvement loop (feedback → patterns → rules promotion)

---

## Vault Folder Structure

Vault Archivist organizes folders into three zones:

| Zone | Folders | Edited by | Purpose |
|---|---|---|---|
| **1. Data layer** | `workspace/` `raw/` `wiki/` `output/` `evolution/` | User / Claude batches | Personal data and structured knowledge |
| **2. Distribution layer** | `_onboarding/` `_product/` `_instance/` `_planning/` | Vendor (users via override) | Design files, distribution targets, update objects |
| **3. System config** | `.claude/` `.obsidian/` | App-managed | OS / app conventions |

### Prefix rules

- No prefix (`workspace/`, `raw/`, etc.) → user-editable data layer
- `_` prefix (`_product/`, etc.) → distribution objects, vendor-managed
- `.` prefix (`.claude/`, `.obsidian/`) → app/system conventions

### Folder tree

```
Vault-Archivist/
├── actions/                       Batch launchers (17 launchers + operation menu)
├── workspace/                     User work zone (memos / files / projects)
├── raw/                           Raw input zone (inbox / dialogue / archive / .quarantine)
├── wiki/                          Structured knowledge (atomic / systemic / _unsorted)
├── output/                        Claude-generated deliverables (YYYY-MM/ buckets)
├── evolution/                     Vault evolution records (feedback / patterns / promoted / reviews)
├── _onboarding/                   Setup guides (read-only)
├── _product/                      Distribution (policies / rules / templates / scripts / modules)
├── _instance/                     User-specific data (policies-override / modules 1:1 mirror)
├── _planning/                     Development history (vendor-only)
├── .claude/                       Claude Code conventions
└── .obsidian/                     Obsidian conventions
```

---

## Distribution Architecture

Vault Archivist is designed for **separation of concerns** between vendor and adopter:

| Principle | Content | Design impact |
|---|---|---|
| **Modularity** | Pick what you need | `_product/modules/{name}/` self-contained |
| **Planning vs. Operation separation** | Dev history vs. daily reference | `_planning/` (vendor-only) vs. `_product/` `_instance/` (user operation) |
| **Instance separation** | Common distribution vs. user data | `_product/` (shared, overwritten on update) vs. `_instance/` (per-user, preserved) |

### `_product/` vs. `_instance/` 1:1 correspondence

```
_product/                          _instance/
├── policies/       ←mirrors→     policies-override/
├── templates/      ←mirrors→     プラグイン定義書.md
├── rules/          ←mirrors→     (synced to .claude/rules/)
├── scripts/        ←shared→      (shared)
└── modules/                       modules/
    ├── ingest/     ←overrides→        ingest/(user overrides)
    ├── wikilink/   ←overrides→        wikilink/(user overrides)
    └── ...
```

### Customization paths

| Target | Edit location | Load priority |
|---|---|---|
| Policies | `_instance/policies-override/{filename}` | instance → product (first wins) |
| Module behavior | `_instance/modules/{module}/overrides/{filename}` | instance → product (first wins) |
| Plugin config | `_instance/プラグイン定義書.md` | instance only |

---

## 11 Module Architecture

Vault Archivist is composed of **11 modules** — 3 required and 8 optional. **The v1.0.0 default policy is "enable all, disable unneeded" (opt-out).**

### Required modules (foundation, always enabled)

| # | Module | Stage | Role |
|---|---|---|---|
| 1 | **core** | All stages | Policies / templates / shared scripts / SSoT rules (`_product/{policies,rules,templates,scripts}/`, conceptual module) |
| 2 | **ingest** | Capture → Atomic | `raw/inbox/` → `wiki/atomic/`. Secret scanning, auto-classification, frontmatter generation |
| 3 | **launchers** | All stages UX | Batch launchers in `actions/` + operation menu (`_product/launchers/`, conceptual module) |

### Optional: Knowledge structuring

| # | Module | Stage | Role |
|---|---|---|---|
| 4 | **wikilink** | Atomic ↔ Atomic | Auto-build bidirectional `related:` links between atomic notes (Claude-evaluated) |
| 5 | **atomic-to-systemic** | Atomic → Systemic | Propose integration into domain chapter files + AI chapter synthesis + new domain proposal/adoption |

### Optional: Quality management

| # | Module | Stage | Role |
|---|---|---|---|
| 6 | **obsidian-comments** | Wiki → Inbox re-injection | Process `%% @claude:{cmd} %%` comment-driven updates |
| 7 | **periodic-review** | All stages evaluation | Semi-automated periodic review (needs_review list / feedback patterns / rule promotion proposals / focused summary / git snapshot) |
| 8 | **quarantine-review** | Confidential candidate triage | Claude triages `raw/.quarantine/` items into re-ingest-recommended / confirmed-sensitive / user-confirmation-required |

### Optional: Workflow

| # | Module | Stage | Role |
|---|---|---|---|
| 9 | **output-mgmt** | Output lifecycle | Manage `output/` deliverable states (draft / review / approved / superseded) via `meta.md` |

### Optional: Multi-device

| # | Module | Stage | Role |
|---|---|---|---|
| 10 | **handoff** | Operations | Multi-device Claude task handoff via shared templates |
| 11 | **rules-mirror** | Operations | One-way sync of `_product/rules/` → `.claude/rules/` from Master to Sub PC |

### Module dependency graph

```
core (required, conceptual module, foundation for all modules)
├─ ingest (required, prerequisite for downstream)
│  ├─ wikilink (atomic notes prerequisite)
│  ├─ atomic-to-systemic (atomic notes prerequisite)
│  ├─ obsidian-comments (wiki notes prerequisite)
│  ├─ periodic-review (review target prerequisite)
│  └─ quarantine-review (raw/.quarantine/ prerequisite)
├─ launchers (required, conceptual module, batch launch UX)
├─ output-mgmt (output path prerequisite)
├─ handoff (shared templates, no dependencies)
└─ rules-mirror (.claude/rules/ prerequisite)

External dependencies:
├─ Remotely Save (foundation for rules-mirror / handoff multi-device sync)
└─ Templater, Custom File Explorer sorting (core note creation / display order)
```

### Adoption patterns

In v1.0.0, **all modules enabled by default**, so adopters get all 11 modules without doing anything. Disable only what you don't need (e.g. multi-device).

| Pattern | Categories | Module count | Notes |
|---|---|---|---|
| **Default (recommended)** | All categories | 11 modules | Single-device through Master/Sub multi-device operation |
| **Single device** | All except multi-device | 9 modules | Disable handoff / rules-mirror |
| **Minimum** | Foundation + chosen optional | 3 + chosen | Disable optional modules, re-enable selectively |

### Module enablement flow

After initial setup (`setup-mac.command` / `setup-windows.bat`), run `enable-modules` to be presented with **all 8 optional modules as Y/n prompts with default Y**. Hit Enter through them all to keep everything enabled; type `N` only to disable.

```bash
# Mac (interactive)
bash _product/scripts/enable-modules.sh

# Mac (auto-accept all optionals)
bash _product/scripts/enable-modules.sh --non-interactive

# Windows (interactive)
_product\scripts\enable-modules.ps1

# Windows (auto-accept)
_product\scripts\enable-modules.ps1 -NonInteractive
```

The selection is persisted to `_instance/enabled-modules.json` and can be re-edited by rerunning the script. Disabled modules stay on disk under `_product/modules/` but are not invoked by launchers (which consult `enabled-modules.json`). See the "Module enablement" section in `_onboarding/operations-manual.{md,ja.md}` for details.

---

## Distribution Lifecycle (for adopters)

### Receiving updates

1. Download the latest release zip from GitHub Releases
2. Extract to your Vault folder
3. The following are overwritten:
   - `_product/` (distribution SSoT)
   - `_onboarding/` (guides)
   - `setup-{mac,windows}.{command,bat}` (setup launchers)
   - `switch-to-{master,sub}.{command,bat}` (mode switchers)
   - Root `README.md` / `LICENSE.md` / `DISCLAIMER.md`
4. **Never overwrite** your data:
   - `_instance/` (your master config, plugin settings, periodic-review notes)
   - `workspace/` `wiki/` `raw/` `output/` `evolution/` (your knowledge data)

### Multi-device operation

- **Single Master rule**: One Master device at a time; Sub devices are read-only
- **Switch commands**: `switch-to-master.command` / `switch-to-sub.command` (Mac) / `.bat` (Windows)
- **Data sync**: Remotely Save handles vault content; `actions/` and `.git/` are excluded
- **See**: [_product/policies/マスター運用ポリシー.md](../_product/policies/マスター運用ポリシー.md) for full details

---

## Security & Privacy

### Confidential information scanning

The `ingest` module includes hybrid scanning:
- **Regex patterns**: email, phone, credit card, ID numbers
- **LLM judgment**: nuanced detection via Claude
- **Quarantine**: detected files go to `raw/.quarantine/`, never to `wiki/`

### Local-first

- All your data stays on your machine
- Cloud sync (Remotely Save) is opt-in and end-to-end encryptable
- Claude Code runs locally; only your prompts hit the API

---

## What Vault Archivist is *not*

To set expectations:

- **Not a SaaS**: no signup, no monthly fee, no vendor lock-in
- **Not a database**: knowledge lives as Markdown files in Obsidian, fully portable
- **Not "AI doing everything"**: the AI helps you; you remain in control
- **Not a replacement for thinking**: it captures, organizes, and recalls — thinking is yours
- **Not Obsidian itself**: it's a layer on top of Obsidian, leveraging it as the local vault

---

## Further reading

- **README**: see top-level `README.md` for the high-level pitch
- **Quickstart**: [_onboarding/quickstart.md](../_onboarding/quickstart.md) — get running in 30 minutes
- **Setup guides**: `_onboarding/setup-*.md` per OS and plugin
- **Master operation policy**: [_product/policies/マスター運用ポリシー.md](../_product/policies/マスター運用ポリシー.md)
- **License**: [LICENSE.md](../LICENSE.md) — PolyForm Noncommercial 1.0.0

---

**Vault Archivist** — Transforming everything you capture into your AI Second Brain.
