---
title: Master Operation Policy (Adopter-facing)
type: policy
version: 2.0
created: 2026-05-14
updated: 2026-05-14
applies-to: Adopter vault operations
---

# Master Operation Policy

This policy defines the **Master / Sub concept** and operational rules that adopters need to safely operate the vault across multiple devices.

## 1. Terminology

| Term | Meaning |
|---|---|
| **Master Device** | The device that performs **edit and batch execution**. Exactly 1 per environment. |
| **Sub Device** | A device that can **only view** the vault (no write, no batch). |
| **`_product/`** | The tool body folder. Overwritten on update — do not edit directly. |
| **`_instance/`** | Your per-instance data (master declaration, plugin settings, periodic-review notes, etc.). Preserved across updates. |
| **`workspace/` / `wiki/` / `raw/` / `output/`** | Your knowledge data. Out of update scope — fully yours. |

## 2. Why Master/Sub is necessary

The tool supports multi-device use; the same vault works on both Mac and Windows. However, simultaneous edits from multiple devices risk conflicts and corruption.

The **"only one Master"** principle ensures:

- Edits and batches are always handled by exactly one Master device
- Other devices (Subs) only view the latest vault
- Conflict regions are physically impossible by design

## 3. How Master/Sub switching works

### 3.1 Switch commands

From each device's terminal / command prompt:

| Scenario | macOS | Windows |
|---|---|---|
| Promote this machine to master | Double-click `switch-to-master.command` | Double-click `switch-to-master.bat` |
| Demote this machine to sub | Double-click `switch-to-sub.command` | Double-click `switch-to-sub.bat` |

### 3.2 What happens internally

**On master promotion**:
1. Update `_instance/master.json` with this machine's hostname
2. Clear the `actions/` folder
3. Copy 17 OS-specific launchers (Mac: `.command` / Windows: `.bat`) into `actions/`
4. Install the OS-specific "operations menu (master version)" as `actions/operations-menu.ja.md`

**On sub demotion**:
1. Delete all launchers in the `actions/` folder
2. Install the "operations menu (sub version)" as `actions/operations-menu.ja.md` (no batch-launch links)
3. Do not modify `_instance/master.json` (the master declaration is held by another device)

## 4. The "only one Master" principle

### 4.1 Why it matters

This is a core principle of the tool. If multiple devices claim master simultaneously, `_instance/master.json` is overwritten under Last-Write-Wins and confusion results.

### 4.2 Recommended switching procedure

To safely change master from machine A to machine B:

1. On **old master A**, run `switch-to-sub` (demote first)
2. On **old master A**, change Remotely Save Sync Direction to `Increment-pull only` (physically stop writes)
3. On **new master B**, run `switch-to-master`
4. On **new master B**, set Remotely Save Sync Direction to `Bidirectional` (write access needed)

## 5. Update procedure

### 5.1 Get the latest

Download the latest zip from the official GitHub Releases page:
- https://github.com/vault-archivist/vault-archivist/releases

### 5.2 Overwrite scope

Extract the zip into the vault and **overwrite** the following folders / files:

- `_product/` (tool body)
- `_onboarding/` (guides)
- `_onboarding/setup-mac.command` / `_onboarding/setup-windows.bat` (setup launchers)
- `_onboarding/switch-to-master.{command,bat}` / `_onboarding/switch-to-sub.{command,bat}` (switch launchers)
- Root `README.md` / `LICENSE.md` / `DISCLAIMER.md`

### 5.3 Do not touch (your data)

**Never** overwrite the following folders:

- `_instance/` (your master declaration, plugin settings, periodic-review notes)
- `workspace/` (your personal projects, memos)
- `wiki/` (your knowledge data)
- `raw/` (the materials you've dropped in)
- `output/` (the artifacts you've generated)
- `evolution/` (your feedback history)

These are not in the zip, so overwrite is unlikely. As a precaution against accidents, we recommend backing up the vault before each update.

## 6. Customization paths

Editing `_product/` directly means your changes are lost at the next update. Instead, use this **override flow**:

| Customization target | Edit location | Priority |
|---|---|---|
| Policies (naming, security, etc.) | `_instance/policies-override/{filename}` | instance → product (first wins) |
| Module behavior | `_instance/modules/{module}/overrides/{filename}` | instance → product (first wins) |
| Plugin settings | `_instance/プラグイン定義書.md` (your filled-in copy) | instance only |

### Example: customizing the security policy

1. Copy the content of `_product/policies/security-policy.md`
2. Create `_instance/policies-override/security-policy.md` and paste
3. Edit on the instance side (e.g., add detection patterns)
4. On update, `_product/` is overwritten but `_instance/` edits are preserved

## 7. FAQ

### Q1: What if my master device breaks or is lost?

Vault data on the cloud is safe (Remotely Save has synced it). Install this tool on a new machine and run `switch-to-master` — operation continues on the new master.

### Q2: I ended up with two masters.

Check `_instance/master.json` on each machine and run `switch-to-sub` on the one that should be sub. The general rule is to keep the machine with the most recent changes as master.

### Q3: My customization disappeared after update.

You may have been editing `_product/` directly. Review §6 customization paths and migrate to `_instance/policies-override/` etc.

## 8. Related documents

- [`_product/LICENSE.md`](../LICENSE.md) — PolyForm Noncommercial 1.0.0 License
- [`_product/DISCLAIMER.md`](../DISCLAIMER.md) — Disclaimer
- [`_product/policies/security-policy.md`](security-policy.md) — In-vault secret-scan policy for adopters
- [`_product/policies/naming-convention.md`](naming-convention.md) — Folder / file naming convention
- [`_onboarding/platform/setup-mac-main.md`](../../_onboarding/platform/setup-mac-main.md) — Mac detailed setup

## 9. Change history

| Date | Version | Change |
|---|---|---|
| 2026-05-14 | 1.0 | Initial draft (part of v1.0.0 release prep) |
| 2026-05-14 | 2.0 | Restructured for adopters (vendor-side info split out to `_planning/製造側マスター運用ガイド.md`; jargon simplified; FAQ added) |
