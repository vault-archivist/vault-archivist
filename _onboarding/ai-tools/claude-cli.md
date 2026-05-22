# Claude CLI Guide

**Location**: `_onboarding/ai-tools/`
**Audience**: Use via Claude Code (CLI)

---

## Connection model

Claude Code auto-loads the global `~/.claude/CLAUDE.md` (which records that this vault exists) plus the current directory's `Obsidian-Top/CLAUDE.md` (this vault's rules).

```bash
# Example: launch the CLI inside the vault
cd ~/Obsidian-Top  # Mac
# or
cd C:\Users\{username}\Obsidian-Top  # Windows

claude
```

> **MCP is not required**: Claude Code operates the vault directly via the built-in Read/Write/Edit/Bash tools, so MCP filesystem setup is unnecessary for CLI use. MCP filesystem only matters when you want to write to the vault from Claude Desktop App's **Cowork / Chat** features.

## Headless execution (batch)

For periodic batches like those defined in `.claude/rules/ingest.md`, launch as:

```bash
claude -p "$(cat _system/prompts/ingest-batch.md)"
```

Prompts are kept under `_system/prompts/` for reuse and invoked from the OS scheduler (Task Scheduler / launchd).

## Use cases

| Scenario | Example command |
|---|---|
| Cross-page analysis | `claude -p "Summarize all decision records under wiki/ and analyze the trends"` |
| Daily report | `claude -p "$(cat _system/prompts/daily-summary.md)" > log.md` |
| Secret scan | `claude -p "$(cat _system/prompts/pii-scan.md)"` |

## CLAUDE.md hierarchy

Claude Code reads CLAUDE.md in this order (§4.5.3):

1. `~/.claude/CLAUDE.md` (global, universal rules)
2. Current directory `./CLAUDE.md` (this vault's specifics)
3. `.claude/rules/*.md` on demand (lazy load)

If you launch Claude Code outside the vault, only (1) is loaded. Either `cd` into the vault or pass `--cwd`.

## Coexistence with other projects

If another Claude Code project already has a `CLAUDE.md`, vault setup adds a reference block via `scripts/os/{win,mac}/detect-and-patch-claudemd.{ps1,sh}` (F-A3a):

```markdown
<!-- BEGIN: SecondBrain Wiki Reference -->
## Knowledge base: Second Brain (LLM-Wiki)
- Vault Path: {full path to Obsidian-Top}
- Refer to the vault's index.md first when answering questions
- Detailed rules: {Vault}/CLAUDE.md
<!-- END: SecondBrain Wiki Reference -->
```

This ensures Claude recognizes the vault even while working in another project.

## Change history

| Date | Change |
|---|---|
| 2026-04-18 | Initial version |
