# Claude Desktop Projects Instructions

**Location**: `_onboarding/ai-tools/`
**Referenced by**: Each Claude Desktop Project's custom instructions (5-line pointer references this file)
**Last updated**: 2026-05-14

> **Prerequisite**: Writing to this vault from Claude Desktop App's **Cowork / Chat** features requires an MCP filesystem connection (advanced setup; see `new-user-setup.md` Step 3). If MCP is not connected, the AI can only return output to the screen and the user must copy-paste to save to the vault. This document assumes an MCP-connected environment.

---

## Basic behavior

When referring to this vault from Claude Desktop, follow these rules.

1. **Vault Path**: Reference `Obsidian-Top/` connected via MCP (if MCP is not connected, even when the AI says "saved," the actual save requires copy-paste).
2. **Entry point**: Read `index.md` first.
3. **Rules**: Always reference `CLAUDE.md`; read `.claude/rules/` as needed.
4. **Save destinations** by user instruction:
   - "save this", "save to vault" → `raw/inbox/`
   - "save as md", "save to dialogue" → `raw/dialogue/{YYYY-MM}/`
   - "save as output" → `output/{YYYY-MM}/` + meta.md
   - "save to memos" → `workspace/memos/`
5. **Confidence**: Compute confidence at classification time; place based on the thresholds in `.claude/rules/classify.md`.

## Handling image attachments

- When you receive a screenshot, save it to `raw/inbox/` if appropriate.
- Add `source: screenshot` to the frontmatter.

## Design sounding-board mode

- Compare ideas under discussion with existing wiki pages.
- Cite related ADRs (`wiki/atomic/decisions/`).
- When a conclusion lands, suggest "save as output" to record it as an ADR or artifact.

## 5-line pointer to put in each Desktop Project's custom instructions

Paste the following into each Project's custom instructions field:

```
This Project references Vault Archivist (Second Brain).
Vault Path: MCP filesystem connection (if not connected, user copy-pastes AI output to vault)
Detailed rules: See CLAUDE.md in vault and _onboarding/ai-tools/claude-desktop-projects.md
Save commands: "save this" → raw/inbox/, "save to dialogue" → raw/dialogue/, "save to memos" → workspace/memos/
Classification: confidence < 0.5 → wiki/_unsorted/, ≥0.8 → auto-placed
```

## Change history

| Date | Change |
|---|---|
| 2026-04-18 | Initial version |
| 2026-05-14 | Downgraded MCP from "prerequisite" to "Cowork/Chat advanced setup"; explicit copy-paste mode when MCP is not connected |
