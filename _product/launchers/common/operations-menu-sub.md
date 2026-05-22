---
title: Operations Menu (Sub device)
type: launcher-hub-sub
created: 2026-05-12
updated: 2026-05-20
---

> **Languages: 🇬🇧 English | 🇯🇵 [日本語](operations-menu-sub.ja.md)**

# Operations Menu — Sub Device

This device is configured as a **Sub device**. Batch launchers are hidden here to prevent accidental execution that could cause inconsistency.

## Current Master device

See the `master_device` field in `_instance/master.json`.

```
File: _instance/master.json
```

## What you can do on a Sub device

- **Browse**: All read-only access to `wiki/`, `_planning/`, `output/`, etc.
- **Drop files**: Place files in `~/Obsidian-Inbox/` (Mac) or `%USERPROFILE%\Obsidian-Inbox\` (Win). They will be ingested next time the Master device runs `1-ingest`.
- **Edit (workspace scope only)**: Temporary memos in `workspace/memos/scratch/` are OK. Avoid direct edits to `wiki/` (single-master write principle).

## What you cannot do on a Sub device

- Run batches (ingest / wikilink / auto-review / periodic-review, etc.)
- Make structural changes to `wiki/` (Claude auto-modifications, file moves)
- Git commits (do these on the Master device)

## Switch to Master mode (if needed)

To switch this device to Master mode:

```
(Windows) From the Vault root:  switch-to-master.bat
(Mac)     From the Vault root:  switch-to-master.command
```

After the switch, the full set of launchers will be copied into `actions/`, and this file will be replaced by the Master version (`operations-menu-master-{mac,win}.{md,ja.md}`).

**Caution**: The original Master device is **not automatically demoted to Sub**. Run `switch-to-sub.{bat,command}` on the original Master device to demote it explicitly. Otherwise, if both devices claim Master, `_instance/master.json` is last-write-wins, but each device's local `actions/` folder still allows physical execution.

## References

- Master/Sub operation policy: `_planning/specs/05-operations.md` §5.1 Sync & write principles
- macOS setup: `_onboarding/platform/setup-mac-main.md`
- Windows initial setup: `_onboarding/platform/windows-initial-setup.md`
