# periodic-review — 定期レビュー記録ディレクトリ

## 用途

`actions/A-periodic-review.{bat,command}` 実行時に生成される定期レビュー支援データを保管する。

## 配置されるもの

- `needs_review_{YYYY-MM-DD}.md` — 期間内に `review_status: needs_review` でマークされたノート一覧
- `feedback_patterns_{YYYY-MM-DD}.md` — `evolution/feedback/` から抽出されたパターン候補
- `rules_proposals_{YYYY-MM-DD}.md` — 3 回以上発生したパターンの `.claude/rules/` 昇格候補
- `focused_{YYYY-MM-DD}.md` — Claude による焦点別サマリ

## 運用

- `actions/A-periodic-review` を月初〜月中で 1 回実行
- 生成された summary 群を人手レビュー
- rules 昇格は `_product/policies/` `_product/rules/` への正式反映で完了

## 関連ルール

- 計画書 §4.5.5 — periodic-review モジュールの仕様
- `actions/A-periodic-review.{bat,command}` の内部スクリプト `_product/modules/periodic-review/scripts/periodic-review.{sh,ps1}`
