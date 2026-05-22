# Vault Archivist — Dataview セットアップ手順

**用途**: 推奨プラグイン Dataview の導入と初期設定

> Dataview は frontmatter からテーブルやリストを動的に生成するプラグインです。Vault Archivist の atomic ノート群を集計表示する用途に有効です。
**対象**: ユーザー（個人フル機能パターン以上）
**作成**: 2026-05-09

---

## 用途

Dataview は wiki 内の frontmatter / インラインフィールド / タグを SQL ライクなクエリで集計し、動的テーブルやリストとして表示するプラグイン。本 Vault では (1) Output 状態一覧（`output/{YYYY-MM}/` 配下の状態管理）、(2) `wiki/atomic/` の review_status 別集計、(3) periodic-review 実行時のレビュー対象一覧、等のダッシュボード生成に利用する。推奨対象は「個人フル機能」以上のユーザー。

## 前提

- 本 Vault が動作している（core モジュールが導入済み）
- Obsidian 1.5 以上

## 手順

1. Obsidian Settings → Community plugins → Browse
2. 検索窓に `Dataview` と入力
3. 作者 `Michael Brenan` の **Dataview** をクリック
4. Install → Enable
5. 設定画面に戻り、左サイドバーの「Dataview」項目を開いて初期設定値を確認

## 主要設定値

| 項目 | 推奨値 | 補足 |
|---|---|---|
| Enable JavaScript Queries | ON | `dataviewjs` ブロック利用時に必要 |
| Enable Inline JavaScript Queries | ON | インライン JS 利用時に必要 |
| Enable Inline Queries | ON | `= this.field` 形式の利用 |
| Automatic View Refreshing | ON | frontmatter 更新で自動再評価 |
| Default Date Format | `YYYY-MM-DD` | 本 Vault 命名規則と整合 |
| その他 | デフォルト | カスタム不要 |

詳細は `_instance/プラグイン定義書.md` §3 を参照。

## クエリ例（コピペ可）

`wiki/atomic/` で review_status が needs_review のページを一覧:

```dataview
TABLE confidence, review_status
FROM "wiki/atomic"
WHERE review_status = "needs_review"
SORT confidence DESC
```

## デバイス間の同期挙動

| デバイス | 動作 |
|---|---|
| Win | プラグイン本体 (`.obsidian/plugins/dataview/`) を Remotely Save で同期、設定も同期される |
| Mac | 同上 |
| iOS | 動作するがクエリが重い場合は遅延・端末発熱あり。重いダッシュボードは Win/Mac で開く運用を推奨 |

## 参照

- 計画書: `_planning/specs/05-operations.md` §5.6 推奨プラグイン
- プラグイン台帳: `_instance/プラグイン定義書.md` §3
