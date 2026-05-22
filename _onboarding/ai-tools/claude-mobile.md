# Claude Mobile Guide

**Location**: `_onboarding/ai-tools/`
**Audience**: Use via the Claude mobile app

---

## Connection model

To reference this vault from mobile, use `claude remote-control` to connect to the master PC's CLI session (planning doc §note 3).

1. On the master PC (typically Windows), launch `claude remote-control`.
2. On the mobile Claude app (claude.ai), open the same session URL.
3. The master PC's CLI reads/writes the vault; results are displayed on mobile.

## Use cases

| Scenario | Example |
|---|---|
| Quick check on the go | "List wiki pages related to tomorrow's meeting" |
| Idea capture during commute | Drop into `raw/inbox/` or `workspace/memos/scratch/` via iOS Shortcuts |
| Quick question | "What was the conclusion of the last sync-method comparison?" |

## Editing the vault directly from mobile

Use the Obsidian mobile app (iOS/iPadOS) alongside:

1. Sync via Remotely Save + OneDrive.
2. Open the vault in mobile Obsidian.
3. Write directly to `workspace/memos/scratch/` or `raw/inbox/`.

The master PC's batches pick up diffs at the next run.

## Limitations

- Batches do not run on mobile (master PC only).
- Structured extraction of large files (Excel/PPT) happens on the master PC.
- Long chats can lose history easily in Claude Mobile. For important conversations, save to `raw/dialogue/` via F-D5a.

## Change history

| Date | Change |
|---|---|
| 2026-04-18 | Initial version |
