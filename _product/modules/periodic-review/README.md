# periodic-review モジュール（_product 側）

**必須/任意**: 任意
**依存**: core, lint-check, Invoke-ClaudeCli
**最終更新**: 2026-05-01（BL-19 実装で新設）

## 役割

定期レビュー支援バッチ（月次が代表例）。`wiki/atomic/` の `needs_review` 一覧 / `evolution/feedback/` の同パターン抽出 / `lint-check` / Git スナップショット を生成し、定期レビュー手順を半自動化する。

## 主要ファイル

- `scripts/periodic-review.ps1` — 本体バッチ
- `prompts/periodic-review-prompts.txt` — Claude プロンプト辞書（B 方式、UTF-8 BOM なし）
- ランチャー: Vault ルート直下 `run-periodic-review.bat`

## 採用フロー

1. Vault ルート直下の `run-periodic-review.bat` をダブルクリックで実行
2. 出力先:
   - `evolution/reviews/{YYYY-MM}/定期レビュー_{YYYY-MM}_needs-review.md`
   - `evolution/patterns/{YYYY-MM}_候補.md`
   - `evolution/reviews/{YYYY-MM}/定期レビュー_{YYYY-MM}_summary.md`
3. 後続の人手レビューは `_instance/modules/periodic-review/定期レビュー手順.md` を参照

## スイッチ

| スイッチ | 用途 |
|---|---|
| `-Month YYYY-MM` | 対象月指定（既定: 当月）|
| `-SkipClaude` | Claude CLI 呼び出しをスキップ（Max プラン枠を消費しない動作確認）|
| `-SkipLint` | lint-check 呼び出しをスキップ |

## 参照

- 計画書: `_planning/specs/06-backlog.md` BL-19
- 仕様書: `_instance/modules/periodic-review/定期レビュー手順.md`
- ルール: `.claude/rules/product-readonly.md`（`_product/` 編集禁止）
