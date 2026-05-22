# ingest モジュール（_product 側）

**必須/任意**: 必須（基盤カテゴリ）
**依存モジュール**: core
**依存 Obsidian プラグイン**: Templater（テンプレート駆動のノート生成）/ Custom File Explorer sorting（`_sort.md` 表示順序）
**最終更新**: 2026-05-09

## 役割

raw/inbox/ → wiki/atomic/ 自動変換バッチ。MarkItDown / 機密スキャン / 自動分類 / frontmatter 生成

## 主要ファイル

ingest-batch.ps1 / gateway-watch.ps1 / markitdown_convert.py / keywords.txt / templates/inbox-note.md

## 採用フロー

1. Vault ルート直下の対応 `.bat` ランチャー（あれば）が動作することを確認
2. カスタマイズが必要な場合、`_instance/modules/ingest/overrides/` 配下にファイルをコピーして編集
3. プロンプトや定義値は `_instance/modules/ingest/` 直下の記入版で管理

## 参照

- 計画書: `_planning/specs/03-modules.md` (モジュール詳細仕様) と `_planning/specs/01-overview.md` §5 (モジュール俯瞰)
- ルール: `.claude/rules/product-readonly.md`（\_product/ 編集禁止）
