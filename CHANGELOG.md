# Changelog

All notable changes to **Vault Archivist** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

> See also: [GitHub Releases](https://github.com/vault-archivist/vault-archivist/releases) for full release notes with download assets.

---

## [Unreleased]

Planned for v1.0.1 / v1.1 — see [`_planning/specs/06-backlog.md`](https://github.com/vault-archivist/vault-archivist/blob/main/_planning/specs/06-backlog.md) (in master vault, vendor-only) for the full backlog.

Highlights of in-flight work captured in the announce project:

- GitHub Sponsors UI configuration (BL-48)
- Loom demo recordings + YouTube upload (BL-49)
- Clean-environment setup verification on a second machine (BL-50)
- v1.0.1 patch release operations rules (BL-53)
- Module-count SSoT consistency lint (BL-54)
- Adopter-response operations rules — Issues / Discussions triage (BL-55)

---

## [1.0.0] — 2026-05-24

🎉 **Initial public release.** "Your AI agent that helps you capture, organize, and amplify your knowledge."

Release page: <https://github.com/vault-archivist/vault-archivist/releases/tag/v1.0.0>

### Architecture

- **11-module architecture** — 3 required (`core` / `ingest` / `launchers`) + 8 optional (`wikilink` / `atomic-to-systemic` / `obsidian-comments` / `periodic-review` / `quarantine-review` / `output-mgmt` / `handoff` / `rules-mirror`)
- **Default policy: opt-out** — `enable-modules.{sh,ps1}` presents all 8 optional modules with default `Y`; press Enter to keep everything enabled, type `N` only to disable
- **Knowledge lifecycle**: `raw/inbox/` → `wiki/atomic/` (atomic notes) → `wiki/systemic/` (systemic chapters), driven by Claude Code
- **3-zone Vault**: data (`workspace/` `raw/` `wiki/` `output/` `evolution/`) / distribution (`_onboarding/` `_product/` `_instance/` `_planning/`) / system (`.claude/` `.obsidian/`)

### Added

- `core` shared infrastructure (policies / templates / shared scripts / SSoT rules)
- `ingest` capture pipeline: `~/Obsidian-Inbox/` → `raw/inbox/` transfer + `wiki/atomic/` conversion + image OCR (all-in-one), with secret scanning, auto-classification, frontmatter generation
- `launchers` runtime hub: `actions/` batch launchers (mac `.command`, win `.bat`) + bilingual `operations-menu.{md,ja.md}` hub
- `wikilink` auto-builder for bidirectional `related:` links between atomic notes
- `atomic-to-systemic`: domain classification + chapter assignment (auto-adopt at confidence ≥ 0.8) + AI chapter synthesis + new-domain proposal/adoption (D1 propose / human edit / D2 adopt)
- `obsidian-comments`: `%% @claude:{cmd} %%` comment-driven Claude actions
- `periodic-review`: semi-automated periodic review (needs_review triage / feedback pattern extraction / rules promotion / focused summary / Git snapshots)
- `quarantine-review`: Claude triages `raw/.quarantine/` items into re-ingest-recommended / confirmed-sensitive / user-confirmation-required
- `output-mgmt`: artifact lifecycle (draft / review / approved / superseded) via `meta.md`
- `handoff`: multi-device Claude task handoff via shared templates
- `rules-mirror`: one-way sync of `_product/rules/` → `.claude/rules/` from Master to Sub PC
- `D-new-domain-suggester-adopt.{command,bat}` dedicated launcher for the adopt step (hides the Mac `--adopt` / Win `-Adopt` CLI-flag inconsistency behind a single click)
- `setup-mac.command` / `setup-windows.bat` adopter setup entry points
- `apply-{master,sub}-mode.{sh,ps1}` and `switch-to-{master,sub}.{command,bat}` for multi-device mode switching
- Bilingual onboarding (`_onboarding/{quickstart,troubleshooting,operations-manual,SETUP}.{md,ja.md}` + 15 other adopter-facing files)
- Bilingual architecture docs (`_docs/architecture.{md,ja.md}`)
- License: PolyForm Noncommercial 1.0.0 — free for personal/educational/research/noncommercial use; commercial use requires a separate license

### Fixed

- `setup-from-product.{sh,ps1}` no longer leaks one OS's username into the other OS's example path in `CLAUDE.md` (each script now patches only its own platform's line)

### Changed

- `enable-modules.sh` (Mac) rewritten to match `enable-modules.ps1` (Win) — Y/n interactive prompts, `--non-interactive` flag, persistence to `_instance/enabled-modules.json`, seeds `_instance/modules/{m}/overrides/`, appends to `log.md`
- `operations-menu-master-mac.{md,ja.md}` restructured (review 72) — §3 split into 3.1 review / 3.2 quality improvement / 3.3 using systemic knowledge; 4-column tables (Step / Operation / Timing / Command); D1 / human / D2 grouped under §1.4 systemic integration as steps ③④⑤
- `operations-menu-master-win.{md,ja.md}` brought to parity with the Mac version (frontmatter, prose, paths, SmartScreen flow, removal of macOS-specific `chmod +x`)
- `operations-manual.{md,ja.md}` updated to describe the actual CLI interface (interactive `[Y/n]` + `--non-interactive`, not the previously-documented but unimplemented `--add` / `--remove` / `--list` flags) and to list the D-adopt launcher separately

### Removed

- `insights-enhancement` and `workspace-diff` modules (D-032) — incomplete implementations that did not deliver their intended behavior (differential tracking + de-duplication against existing notes). The intended functionality is tracked as BL-43 / BL-44 / BL-45 for future redesign.
- Bundled ZIP distribution build (P2 model) — adopters now `git clone` or download the auto-attached "Source code (zip)" from Releases. `build-distribution.{sh,ps1}` moved to `_planning/scripts/` as a vendor-only tool.

### Security

- Secret scanning in `ingest` blocks confidential candidates from reaching `wiki/atomic/`, isolating them in `raw/.quarantine/` for review (auto-triaged by `quarantine-review`)
- PII placeholders enforced across distribution files (no developer-specific paths or hostnames leak into the public artifact); enforced by build-time scanner in `_planning/scripts/build-distribution.{sh,ps1}`
- See [SECURITY.md](SECURITY.md) for vulnerability reporting policy

[Unreleased]: https://github.com/vault-archivist/vault-archivist/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/vault-archivist/vault-archivist/releases/tag/v1.0.0
