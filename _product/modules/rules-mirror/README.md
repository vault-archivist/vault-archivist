# rules-mirror モジュール（_product 側）

**必須/任意**: 任意（マルチデバイス対応カテゴリ）
**依存モジュール**: core
**依存 Obsidian プラグイン**: Remotely Save（Vault 同期基盤、マルチデバイス利用時に必須）
**最終更新**: 2026-05-09

## 役割

`.claude/rules/` のメイン PC → サブ PC 単方向同期。マルチデバイス利用時にメイン（Win or Mac）からサブ（Mac or Win）への一方通行で rules を配布する。

## 主要ファイル

win/rules-mirror-push.ps1 / mac/rules-mirror-pull.sh / source/

## 採用フロー

1. Vault ルート直下の対応 `.bat` ランチャー（あれば）が動作することを確認
2. カスタマイズが必要な場合、`_instance/modules/rules-mirror/overrides/` 配下にファイルをコピーして編集
3. プロンプトや定義値は `_instance/modules/rules-mirror/` 直下の記入版で管理

## 参照

- 計画書: `_planning/specs/03-modules.md` (モジュール詳細仕様) と `_planning/specs/01-overview.md` §5 (モジュール俯瞰)
- ルール: `.claude/rules/product-readonly.md`（\_product/ 編集禁止）
