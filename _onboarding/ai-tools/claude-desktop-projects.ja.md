# CLAUDE Desktop Projects 指示書

**配置**: Vault 内 `_onboarding/ai-tools/`
**参照元**: 各 Claude Desktop Project のカスタム指示（5 行ポインタで本ファイルを参照）
**最終更新**: 2026-05-18

> **前提**: Claude Desktop App の **Cowork / Chat 機能** 経由で本 Vault に書き込むには、MCP filesystem 接続が必要です（advanced セットアップ、`ai-tools/new-user-setup.ja.md` Step 3 参照）。MCP 未接続の場合、AI は出力を画面に返すのみで、ユーザーがコピペで Vault に保存する形になります。本指示書は MCP 接続済み環境を前提とします。

---

## 基本動作

Claude Desktop で本 Vault を参照する時は、以下のルールに従ってください。

1. **Vault Path**: MCP 経由で接続された `Obsidian-Top/` を参照（MCP 未接続なら AI が「保存しました」と返しても実体はコピペ必須）
2. **エントリポイント**: まず `index.md` を読む
3. **ルール**: `CLAUDE.md` を常時参照、詳細は `.claude/rules/` を必要時に読む
4. **保存先**: ユーザーの指示に応じて以下を使い分け
   - 「これ保存」「save to vault」 → `raw/inbox/`
   - 「md で保存」「dialogue に」 → `raw/dialogue/{YYYY-MM}/`
   - 「output として保存」 → `output/{YYYY-MM}/` + meta.md
   - 「メモに残して」 → `workspace/memos/`
5. **信頼度**: 分類時に confidence を算出し、`.claude/rules/classify.md` の閾値で配置

## 画像添付時の扱い

- スクリーンショット等を受け取ったら、必要に応じて `raw/inbox/` に保存
- フロントマターに `source: screenshot` を付与

## 設計の壁打ち時

- 議論中の案を Wiki 既存ページと比較する
- 関連 ADR（`wiki/atomic/decisions/`）を引き合いに出す
- 結論が出たら「output として保存」を提案して、ADR または成果物として残す

## 各 Desktop Project のカスタム指示に書くべき 5 行ポインタ

各 Project のカスタム指示欄に以下を貼る:

```
本 Project は Vault Archivist (Second Brain) を参照します。
Vault Path: MCP filesystem 接続先（未接続の場合は AI 出力をコピペで Vault に保存）
詳細ルール: Vault 内 CLAUDE.md と _onboarding/ai-tools/claude-desktop-projects.ja.md を参照
保存指示: 「これ保存」は raw/inbox/、「dialogue に」は raw/dialogue/、「メモに」は workspace/memos/ へ
分類: confidence < 0.5 は wiki/_unsorted/、≥0.8 は自動配置
```

## 更新履歴

| 日付 | 変更 |
|------|------|
| 2026-04-18 | 初版 |
| 2026-05-14 | MCP 接続を「前提」から「Cowork/Chat 用 advanced セットアップ」に格下げ、未接続時はコピペ運用を明示 |
| 2026-05-18 | 配置パス（`_onboarding/` → `_onboarding/ai-tools/`）の実態に合わせて 5 行ポインタ内の参照先パスを修正、配置ヘッダも更新 |
