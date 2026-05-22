# Vault Archivist — Mindmap Nextgen Setup

**Purpose**: Install and configure the recommended Mindmap Nextgen plugin

> Mindmap Nextgen visualizes existing notes (especially hierarchical structures like `_MOC.md`) as Markmap-based mind maps. Useful for surveying Vault Archivist's systemic knowledge vault at a glance.

**Audience**: Users who want to visualize wiki structure as mind maps
**Created**: 2026-05-09

---

## What it does

Mindmap Nextgen renders existing wiki notes (especially those with hierarchical structure like `wiki/systemic/{domain}/_MOC.md`) as Markmap-based mind maps. View-only — editing happens in the underlying Markdown. Use it to survey the entire vault structure, review `_MOC.md` hierarchies, or look at daily-note retrospective structures.

## Prerequisites

- This vault is up and running (core modules installed)
- Markdown notes with hierarchical structure (headings `#`, `##` etc.) exist

## Procedure

1. Obsidian Settings → Community plugins → Browse
2. Search for `Mindmap Nextgen`
3. Click **Mindmap Nextgen** by `James Tindal`
4. Install → Enable
5. Back in Settings, open **Mindmap Nextgen** in the left sidebar to verify initial values

## Key settings

Defaults are fine. If customizing, update `_instance/プラグイン定義書.md` §9.

| Item | Default | Notes |
|---|---|---|
| Color freeze level | Auto | Coloring depth per branch |
| Coloring | branch-based | Color per branch |
| Default split direction | Horizontal | Split direction when opening a mindmap |
| Initial expand level | Fully expanded | How many levels are expanded initially |
| Use theme font | ON | Inherit Obsidian theme font |
| Line thickness | Standard | Branch line thickness |
| Animation duration | Standard | Expand/collapse animation |
| Toolbar visible by default | ON | Show the top toolbar |

## Commands and hotkeys

Invoke from the command palette (`Ctrl+P`):

| Command | Behavior |
|---|---|
| `Mindmap: Open as mindmap (pinned)` | Pinned mindmap view (content stays fixed even while editing the source note) |
| `Mindmap: Open as mindmap (unpinned)` | Focus-following mode (follows the active note) |

No default hotkeys. Assign as needed via Settings → Hotkeys (e.g. `Ctrl+Shift+M`).

## Recommended use cases

1. Visualize the hierarchy of `wiki/systemic/{domain}/_MOC.md`
2. Understand the project structure of `workspace/projects/{project-name}/00-index.md`
3. Daily-note hierarchy retrospective (overview the heading structure)

## Cross-device sync behavior

| Device | Behavior |
|---|---|
| Win | Plugin body (`.obsidian/plugins/obsidian-mindmap-nextgen/`) synced via Remotely Save; settings sync too |
| Mac | Same |
| iOS | Not validated (Markmap is web-tech-based and likely to work, but not formally tested in this vault. Backlog candidate.) |

The enable entry in `community-plugins.json` also syncs, so keep Enable state consistent on both devices (see `_instance/プラグイン定義書.md` common operation rule "maintain enabled state").

## References

- Planning doc: `_planning/specs/05-operations.md` §5.6 recommended plugins
- Plugin ledger: `_instance/プラグイン定義書.md` §9 Mindmap Nextgen
