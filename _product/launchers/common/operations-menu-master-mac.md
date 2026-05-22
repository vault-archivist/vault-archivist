---
title: Operations Menu (Master / macOS)
type: launcher-hub
created: 2026-05-09
updated: 2026-05-20
os: macos
---

# Operations Menu — Vault Archivist (macOS Master)

> **Languages: 🇬🇧 English | 🇯🇵 [日本語](operations-menu-master-mac.ja.md)**

The **entry point** for all Vault operations. Click any "Run" link to launch the corresponding batch from inside Obsidian.

## Quick Reference (3 most-used operations)

| Operation | Purpose | Launch |
|---|---|---|
| **1-ingest** | Ingest after dropping files | [Run](1-ingest.command) |
| **A-periodic-review** | Periodic review support | [Run](A-periodic-review.command) |
| **D-new-domain-suggester** | Propose new domains / `-Adopt` to register them | [Run](D-new-domain-suggester.command) |

<details>
<summary>📖 Operation fundamentals (read once, then collapse)</summary>

### How to launch

Clicking a "Run" link executes the corresponding `.command` in macOS Terminal.

### First-click confirmation dialog

When clicking a link to an executable, Obsidian's security feature shows:

> **Run executable file?**
> This link points to an executable file. Running it could harm your computer.
> File: .../actions/X-xxx.command
> [Run File] [Cancel]

Click **Run File** to launch the `.command`. This is Obsidian's standard safety feature; the dialog appears every time, which is normal. No additional configuration or plugin is required.

Alternative: Open the `actions/` folder in Finder and double-click `.command` directly (no confirmation dialog this way). If `.command` is blocked due to "developer not verified", right-click in Finder → **Open** → **Open** to authorize once (subsequent clicks work normally).

### Granting execute permissions to `.command` (first time only)

Right after fresh installation or master mode switch, the execute bit (`x`) may not be set. Run this once in Terminal (`apply-master-mode.sh` does this automatically):

```bash
chmod +x ~/Obsidian-Top/actions/*.command
```

For detailed operation guidance, see [`_onboarding/operations-manual.md`](../../../_onboarding/operations-manual.md).

</details>

---

## 1. Knowledge Atomization Flow (everyday operation)

The main pipeline that progressively atomizes user material from `raw/inbox/` → `wiki/atomic/` → `wiki/systemic/`.

### 1.1 Input path (pre-ingest)

How external material gets into `raw/inbox/`.

| # | Operation | Purpose | Recommended timing | Launch |
|---|---|---|---|---|
| C | gateway | Move files from `~/Obsidian-Inbox/` to `raw/inbox/` (manual ingest helper, usually triggered by 1-ingest) | Inbox path verification only | [Run](C-gateway.command) |

> ℹ️ On macOS, optional LaunchAgent-based resident auto-start is also available (see `_onboarding/operations-manual.md` §1.C Method 3).

### 1.2 Core atomization (required)

| # | Operation | Purpose | Recommended timing | Launch |
|---|---|---|---|---|
| 1 | ingest | `~/Obsidian-Inbox/` → `raw/inbox/` transfer + `wiki/atomic/` conversion + image OCR (all-in-one) | After dropping files | [Run](1-ingest.command) |

### 1.3 Auxiliary atomization (optional modules)

Modules that augment the core pipeline. Enable with `enable-modules.sh --add` as needed.

| # | Operation | Purpose | Recommended timing | Launch |
|---|---|---|---|---|
| 5 | comment-scan | Process `%% @claude:* %%` comments in the wiki | After writing comments | [Run](5-comment-scan.command) |

### 1.4 Systemic integration

Organize atomic notes into adopter-defined domains and chapters.

| # | Operation | Purpose | Recommended timing | Launch |
|---|---|---|---|---|
| 3 | atomic-to-systemic | Domain classification + chapter assignment (only confidence ≥ 0.8 auto-adopted, Plan A) | Periodic review | [Run](3-atomic-to-systemic.command) |
| 3a | atomic-to-systemic-synthesize | AI-synthesize atomics assigned to each chapter into prose → place directly in `wiki/systemic/{domain}/{NN}_{name}.md` | After step 3 | [Run](3a-atomic-to-systemic-synthesize.command) |
| D | new-domain-suggester (propose) | Generate proposal file `evolution/patterns/{YYYY-MM}_新ドメイン提案.md` with new domain candidates | Periodic review | [Run](D-new-domain-suggester.command) |
| D | new-domain-suggester `-Adopt` (adopt) | Register `採用: true` candidates from proposal file into `_instance/.../systemic-domains.md` + create `wiki/systemic/{newdomain}/_MOC.md` template | After editing proposal file | (run with `-Adopt` argument) |

---

## 2. Using Systemic Knowledge

Output lifecycle management.

| # | Operation | Purpose | Recommended timing | Launch |
|---|---|---|---|---|
| 7 | output | Organize metadata and state (draft / review / approved / superseded) under `output/` | After artifact creation | [Run](7-output.command) |

---

## 3. Quality Management & Periodic Review

Maintain and improve knowledge quality via review support.

### 3.1 Automated triage (run before A)

| # | Operation | Purpose | Recommended timing | Launch |
|---|---|---|---|---|
| E | auto-review | Claude triages `wiki/atomic/` `needs_review` notes into approved / unsorted / user-confirmation-required | Periodic review (before A) | [Run](E-auto-review.command) |
| E2 | quarantine-review | Claude triages `raw/.quarantine/` into re-ingest-recommended / confirmed-sensitive / user-confirmation-required | Periodic review (before A) | [Run](E2-quarantine-review.command) |

### 3.2 Review support

| # | Operation | Purpose | Recommended timing | Launch |
|---|---|---|---|---|
| 2 | wikilink | Build related links between atomic notes | Periodic review | [Run](2-wikilink.command) |
| F | tags-backfill | Backfill tags for existing `wiki/atomic/` notes that have `tags: []` (via Claude CLI) | When many existing notes lack tags | [Run](F-tags-backfill.command) |
| A | periodic-review | Periodic review support (needs_review list / feedback pattern extraction / rules promotion proposals / focused summary / git snapshot) | Periodic review | [Run](A-periodic-review.command) |

---

## 4. Multi-device Coordination

Only for users running master/sub mode across multiple devices.

| # | Operation | Purpose | Recommended timing | Launch |
|---|---|---|---|---|
| 8 | rules-mirror | One-way sync `.claude/rules/` from main PC to sub PC | After editing rules | [Run](8-rules-mirror.command) |

---

## Recommended order (periodic review)

```
[Input]   1. C-gateway (only if needed)
          ↓
[Capture] 2. 1-ingest                — Ingest pending material
          ↓
[Aux]     3. 5-comment-scan          — Process @claude: comments
          ↓
[Systemic] 4. 3-atomic-to-systemic   — Domain classification + chapter assignment
           5. 3a-...-synthesize      — AI-write chapter prose
           6. D-new-domain-suggester — Generate new-domain proposals
           7. (Human)                — Edit proposal file in Obsidian, set 「採用: true」 on accepted candidates
           8. D-new-domain-suggester -Adopt — Add to `_instance/.../systemic-domains.md` + create new domain folder
          ↓
[Quality]  9. E-auto-review          — Triage needs_review
          10. E2-quarantine-review   — Triage quarantine
          11. 2-wikilink             — Rebuild atomic-to-atomic links (new atomics added)
          12. F-tags-backfill        — Backfill tags for atomics without tags
          13. A-periodic-review      — Generate review support
          ↓
[Human]  14. (Human)                 — Check evolution/reviews/{YYYY-MM}/summary.md user_review_required and rules-proposals/
```

> 📝 **Maintenance (optional)**: `9-lint` (script quality check, dev-oriented) and `G-image-ocr` (image-only reprocess, usually triggered by 1-ingest) are omitted from this menu since they're not part of normal adopter workflow. Run directly via `actions/9-lint.command` / `actions/G-image-ocr.command` when needed.
>
> 📝 **Future improvement**: A `M-monthly-review` integrated batch (E → E2 → A in sequence) is under consideration as BL-41 (post v1.0.0 launch).

---

## References

- Module specifications: [`_planning/specs/03-modules.md`](../../../_planning/specs/03-modules.md)
- Batch naming conventions: [`_planning/specs/05-operations.md`](../../../_planning/specs/05-operations.md) §5.3
- Detailed operation guide: [`_onboarding/operations-manual.md`](../../../_onboarding/operations-manual.md)
- Recommended plugins: [`_planning/specs/05-operations.md`](../../../_planning/specs/05-operations.md) §5.6
