# wikilink モジュール（_product 側）

**必須/任意**: 任意
**依存**: core, ingest
**最終更新**: 2026-05-04

## 役割

wiki/atomic/ 間の frontmatter related: を Claude CLI で自動構築。Claudian は不使用

## 主要ファイル

wikilink-batch.ps1 / wikilink-prompts.txt / Test-WikilinkBatch.ps1

## 採用フロー

1. Vault ルート直下の対応 `.bat` ランチャー（あれば）が動作することを確認
2. カスタマイズが必要な場合、`_instance/modules/wikilink/overrides/` 配下にファイルをコピーして編集
3. プロンプトや定義値は `_instance/modules/wikilink/` 直下の記入版で管理

## 参照

- 計画書: `_planning/specs/03-modules.md` (モジュール詳細仕様) と `_planning/specs/01-overview.md` §5 (モジュール俯瞰)
- ルール: `.claude/rules/product-readonly.md`（\_product/ 編集禁止）
