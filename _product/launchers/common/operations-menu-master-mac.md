---
title: Operations Menu (Master / macOS)
type: launcher-hub
created: 2026-05-09
updated: 2026-05-22
os: macos
---

# Operations Menu — Vault Archivist (macOS Master)

> **Languages: 🇬🇧 English | 🇯🇵 [日本語](operations-menu-master-mac.ja.md)**

The **entry point** for all Vault operations. Click any command link to launch the corresponding batch from inside Obsidian.
**Section numbers (1.1, 1.2, ...) themselves define the recommended execution order.** Running them top to bottom completes a full periodic review. In multi-row tables, the `Step` column (①②③) shows the order within the table.

## Quick Reference (3 most-used operations)

| Operation | Command |
|---|---|
| Ingest after dropping files | [`1-ingest`](1-ingest.command) |
| Periodic review support | [`A-periodic-review`](A-periodic-review.command) |
| Propose new domains (adopt via §1.4 ⑤) | [`D-new-domain-suggester`](D-new-domain-suggester.command) |

<details>
<summary>📖 Operation fundamentals (read once, then collapse)</summary>

### How to launch

Clicking a command link executes the corresponding `.command` in macOS Terminal.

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

| Operation | Recommended timing | Command |
|---|---|---|
| Move files from `~/Obsidian-Inbox/` to `raw/inbox/` (manual ingest helper, usually triggered by 1-ingest) | Inbox path verification only | [`C-gateway`](C-gateway.command) |

> ℹ️ On macOS, optional LaunchAgent-based resident auto-start is also available (see `_onboarding/operations-manual.md` §1.C Method 3).

### 1.2 Core atomization (required)

The basic flow that converts ingested material into atomic notes in one shot.

| Operation | Recommended timing | Command |
|---|---|---|
| `~/Obsidian-Inbox/` → `raw/inbox/` transfer + `wiki/atomic/` conversion + image OCR (all-in-one) | After dropping files | [`1-ingest`](1-ingest.command) |

### 1.3 Auxiliary atomization (optional modules)

Modules that augment the core pipeline.

| Operation | Recommended timing | Command |
|---|---|---|
| Process `%% @claude:* %%` comments in the wiki | After writing comments | [`5-comment-scan`](5-comment-scan.command) |

### 1.4 Systemic integration

Organize atomic notes into adopter-defined domains and chapters. Covers domain classification → AI chapter synthesis → new-domain proposal/adoption in one place.

| Step | Operation | Recommended timing | Command |
|---|---|---|---|
| ① | Domain classification + chapter assignment (only confidence ≥ 0.8 auto-adopted, Plan A) | Periodic review | [`3-atomic-to-systemic`](3-atomic-to-systemic.command) |
| ② | AI-synthesize atomics assigned to each chapter into prose → place directly in `wiki/systemic/{domain}/{NN}_{name}.md` | After ① | [`3a-atomic-to-systemic-synthesize`](3a-atomic-to-systemic-synthesize.command) |
| ③ | Generate proposal file `evolution/patterns/{YYYY-MM}_新ドメイン提案.md` with new domain candidates | Periodic review | [`D1-new-domain-suggester` (propose)](D-new-domain-suggester.command) |
| ④ ⏸ | Open the proposal file in Obsidian, change accepted candidates from `採用: false` to `採用: true` | After ③ | (Human) — |
| ⑤ | Register `採用: true` candidates from proposal file into `_instance/.../systemic-domains.md` + create `wiki/systemic/{newdomain}/_MOC.md` template | After ④ | [`D2-new-domain-suggester` (adopt)](D-new-domain-suggester-adopt.command) |

---

## 2. Multi-device Coordination

Only for users running master/sub mode across multiple devices.

| Operation | Recommended timing | Command |
|---|---|---|
| One-way sync `.claude/rules/` from main PC to sub PC | After editing rules | [`8-rules-mirror`](8-rules-mirror.command) |

---

## 3. Quality Management

The full lifecycle of maintaining and improving knowledge quality, including artifact management. **Following 3.1 → 3.2 → 3.3 in order completes a periodic review.**

### 3.1 Review

| Step | Operation | Recommended timing | Command |
|---|---|---|---|
| ① | Claude triages `wiki/atomic/` `needs_review` notes into approved / unsorted / user-confirmation-required | Periodic review | [`E-auto-review`](E-auto-review.command) |
| ② | Claude triages `raw/.quarantine/` into re-ingest-recommended / confirmed-sensitive / user-confirmation-required | Periodic review | [`E2-quarantine-review`](E2-quarantine-review.command) |
| ③ | Periodic review support (needs_review list / feedback pattern extraction / rules promotion proposals / focused summary / git snapshot) | Periodic review | [`A-periodic-review`](A-periodic-review.command) |

### 3.2 Quality improvement

| Step | Operation | Recommended timing | Command |
|---|---|---|---|
| ① | Build related links between atomic notes | Periodic review | [`2-wikilink`](2-wikilink.command) |
| ② | Backfill tags for existing `wiki/atomic/` notes that have `tags: []` (via Claude CLI) | When many existing notes lack tags | [`F-tags-backfill`](F-tags-backfill.command) |

### 3.3 Using systemic knowledge

Output lifecycle management.

| Operation | Recommended timing | Command |
|---|---|---|
| Organize metadata and state (draft / review / approved / superseded) under `output/` | After artifact creation | [`7-output`](7-output.command) |

---

## References

- Module specifications: [`_planning/specs/03-modules.md`](../../../_planning/specs/03-modules.md)
- Batch naming conventions: [`_planning/specs/05-operations.md`](../../../_planning/specs/05-operations.md) §5.3
- Detailed operation guide, troubleshooting, and advanced scripts (`9-lint` / `G-image-ocr` etc.): [`_onboarding/operations-manual.md`](../../../_onboarding/operations-manual.md)
- Recommended plugins: [`_planning/specs/05-operations.md`](../../../_planning/specs/05-operations.md) §5.6
