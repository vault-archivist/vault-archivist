# output-mgmt モジュール（_product 側）

**必須/任意**: 任意
**依存**: core
**最終更新**: 2026-05-04

## 役割

output/ 配下のライフサイクル管理（draft / review / approved / superseded）

## 主要ファイル

output-manage.ps1

## 採用フロー

1. Vault ルート直下の対応 `.bat` ランチャー（あれば）が動作することを確認
2. カスタマイズが必要な場合、`_instance/modules/output-mgmt/overrides/` 配下にファイルをコピーして編集
3. プロンプトや定義値は `_instance/modules/output-mgmt/` 直下の記入版で管理

## 参照

- 計画書: `_planning/specs/03-modules.md` (モジュール詳細仕様) と `_planning/specs/01-overview.md` §5 (モジュール俯瞰)
- ルール: `.claude/rules/product-readonly.md`（\_product/ 編集禁止）
