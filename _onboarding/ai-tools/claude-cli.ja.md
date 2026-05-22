# Claude CLI ガイド

**配置**: Vault 内 `_system/`
**対象**: Claude Code（CLI） 経由の利用

---

## 接続方式

Claude Code は、グローバル `~/.claude/CLAUDE.md`（本 Vault の存在を記述）＋ カレントディレクトリの `Obsidian-Top/CLAUDE.md`（本 Vault のルール） を自動ロードする。

```bash
# 例: Vault 内で CLI を起動
cd ~/Obsidian-Top  # Mac
# or
cd C:\Users\{username}\Obsidian-Top  # Windows

claude
```

> **MCP は不要**: Claude Code は内蔵 Read/Write/Edit/Bash ツールで Vault を直接操作するため、本 CLI 利用に MCP filesystem セットアップは不要。MCP filesystem は Claude Desktop App の **Cowork / Chat 機能** 経由で Vault に書き込みたい場合のみ意味があります。

## ヘッドレス実行（バッチ）

`.claude/rules/ingest.md` など、定期バッチは以下の形で起動:

```bash
claude -p "$(cat _system/prompts/ingest-batch.md)"
```

プロンプトは `_system/prompts/` に共通化して格納。OS スケジューラ（Task Scheduler / launchd）から起動する。

## 利用シーン

| シーン | コマンド例 |
|-------|-----------|
| 複数ページ横断分析 | `claude -p "wiki/ 内の全意思決定レコードを要約して傾向を分析して"` |
| 日次レポート | `claude -p "$(cat _system/prompts/daily-summary.md)" > log.md` |
| 機密スキャン | `claude -p "$(cat _system/prompts/pii-scan.md)"` |

## CLAUDE.md の階層

Claude Code は以下の順で CLAUDE.md を読む（§4.5.3）:

1. `~/.claude/CLAUDE.md`（グローバル、普遍ルール）
2. カレントディレクトリ `./CLAUDE.md`（本 Vault 固有）
3. 必要時のみ `.claude/rules/*.md`（遅延読み込み）

Vault 外で Claude Code を起動した場合は (1) のみがロードされる。Vault に入る時は `cd` するか `--cwd` を指定。

## 既存プロジェクトとの共存

他の Claude Code プロジェクト配下に既存 `CLAUDE.md` がある場合、本 Vault の Setup 時に `scripts/os/{win,mac}/detect-and-patch-claudemd.{ps1,sh}` が Wiki 参照ブロックを追記する（F-A3a）:

```markdown
<!-- BEGIN: SecondBrain Wiki Reference -->
## 知識基盤: Second Brain (LLM-Wiki)
- Vault Path: {Obsidian-Topのフルパス}
- 質問時はまず Vault の index.md を参照すること
- 詳細ルール: {Vault}/CLAUDE.md
<!-- END: SecondBrain Wiki Reference -->
```

これにより、他プロジェクトで作業中でも Claude が本 Vault の存在を認識する。

## 更新履歴

| 日付 | 変更 |
|------|------|
| 2026-04-18 | 初版 |
