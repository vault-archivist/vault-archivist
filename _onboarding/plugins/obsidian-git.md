# Vault Archivist — Obsidian Git Setup

**Purpose**: Install and configure the recommended Obsidian Git plugin

> Obsidian Git provides a GUI for in-vault Git operations. Used on the Vault Archivist master device (editing side) for local history. Generally recommended to disable on sub devices.

**Audience**: Vendor master PC (not required for typical user operation)
**Created**: 2026-05-09

---

## What it does

Obsidian Git is a wrapper that lets you run Git operations (status / commit / pull / push) from inside Obsidian. In this vault it is enabled **on the master PC only**, combined with vendor-side local Git version management (`_planning/specs/05-operations.md` operations) to track `_product/` distribution revisions. No remote repo is configured (local Git only).

There is no need to enable it on sub devices (non-master). Multi-device concurrent commits violate the single-master-write principle, so leave it Disabled on sub.

## Prerequisites

- This vault is up and running (core modules installed)
- `git init` has been run at the vault root (on the master PC)
- Git installed (`git --version` 2.30+ recommended)

## Procedure

1. Obsidian Settings → Community plugins → Browse
2. Search for `Obsidian Git`
3. Click **Obsidian Git** by `Vinzent`
4. Install → Enable
5. Back in Settings, open **Obsidian Git** in the left sidebar and configure as below

## Key settings

| Item | Recommended | Notes |
|---|---|---|
| Vault backup interval (minutes) | 0 (auto backup OFF) | This vault uses manual commits; prevents accidental commits |
| Auto pull interval (minutes) | 0 | No remote configured |
| Auto push interval (minutes) | 0 | Same as above |
| Commit message on auto backup/commit | Default | Auto-commit unused |
| List filenames affected by commit | ON | Include filename list in commit message |
| Disable on this device | OFF (master PC) / ON (sub) | **Important**: ON on sub devices to effectively disable the plugin |
| Show Status Bar | ON | Pending change count visible |

Details in `_instance/プラグイン定義書.md` §4.

## Operation flow (master PC)

1. Side ribbon Git icon → `Open source control view` for the list of changed files
2. Stage individual files → enter Commit message → Commit
3. When remote integration is needed, Settings → Obsidian Git → Authentication: add repository URL and credentials

## Cross-device sync behavior

| Device | Behavior |
|---|---|
| Win (master PC) | Plugin body and settings synced via Remotely Save. Git operations executed only on master PC. |
| Mac (sub) | Plugin syncs in, but set `Disable on this device` to ON to effectively disable |
| iOS | Desktop-only feature (`isDesktopOnly: true`); no Git operations from the sidebar |

## References

- Planning doc: `_planning/specs/05-operations.md` operations, local Git version management
- Plugin ledger: `_instance/プラグイン定義書.md` §4
