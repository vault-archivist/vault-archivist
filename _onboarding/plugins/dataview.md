# Vault Archivist — Dataview Setup

**Purpose**: Install and configure the recommended Dataview plugin

> Dataview dynamically generates tables and lists from frontmatter. It's effective for aggregating Vault Archivist's atomic notes.

**Audience**: Personal-full feature users and above
**Created**: 2026-05-09

---

## What it does

Dataview aggregates frontmatter / inline fields / tags from wiki pages via SQL-like queries and renders dynamic tables and lists. In this vault it powers (1) Output status lists (state management under `output/{YYYY-MM}/`), (2) `wiki/atomic/` aggregation by review_status, and (3) review target lists during periodic-review. Recommended for "Personal Full" users and above.

## Prerequisites

- This vault is up and running (core modules installed)
- Obsidian 1.5 or later

## Procedure

1. Obsidian Settings → Community plugins → Browse
2. Search for `Dataview`
3. Click **Dataview** by `Michael Brenan`
4. Install → Enable
5. Back in Settings, open **Dataview** in the left sidebar and verify initial values

## Key settings

| Item | Recommended | Notes |
|---|---|---|
| Enable JavaScript Queries | ON | Needed for `dataviewjs` blocks |
| Enable Inline JavaScript Queries | ON | Needed for inline JS |
| Enable Inline Queries | ON | For `= this.field` form |
| Automatic View Refreshing | ON | Re-evaluate on frontmatter update |
| Default Date Format | `YYYY-MM-DD` | Aligned with this vault's naming convention |
| Others | Default | No customization needed |

Details in `_instance/プラグイン定義書.md` §3.

## Example query (copy-pasteable)

List pages in `wiki/atomic/` with review_status = needs_review:

```dataview
TABLE confidence, review_status
FROM "wiki/atomic"
WHERE review_status = "needs_review"
SORT confidence DESC
```

## Cross-device sync behavior

| Device | Behavior |
|---|---|
| Windows | Plugin body (`.obsidian/plugins/dataview/`) synced via Remotely Save; settings sync too |
| Mac | Same |
| iOS | Works, but heavy queries cause lag and heating. Recommend opening heavy dashboards on Win/Mac |

## References

- Planning doc: `_planning/specs/05-operations.md` §5.6 recommended plugins
- Plugin ledger: `_instance/プラグイン定義書.md` §3
