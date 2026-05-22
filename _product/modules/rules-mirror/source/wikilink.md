# wikilink.md — ノート間 wikilink 自動構築ルール

**読み込みタイミング**: wikilink-batch 実行時、frontmatter `related:` の評価が必要なとき
**最終更新**: 2026-05-04（v4.0 確定、wikilink-batch.ps1 ベースに全面書換）
**正式仕様**: 計画書 §2.2 機能カタログ wikilink モジュール、`_product/modules/wikilink/scripts/wikilink-batch.ps1` を参照

---

## 1. 仕組みの概要

`_product/modules/wikilink/scripts/wikilink-batch.ps1` バッチが `wiki/atomic/` 配下を巡回し、frontmatter `related:` 関連リンクを **Claude CLI** で自動構築する。実行は手動起動（Vault ルート直下の `run-wikilink.bat` ダブルクリック、Task Scheduler は使わない）。

**処理フロー**:
1. 全 atomic ノートをロード
2. 各ターゲットノートに対して **事前フィルタ**（タイトル類似度 + tag 重複 + 本文 BoW Jaccard）で上位 8 件の候補抽出
3. **Claude CLI**（`_product/scripts/Invoke-ClaudeCli.ps1` 共通ヘルパー経由）で候補一括スコアリング
4. 信頼度に応じて `related:` / `related_pending:` に振り分け
5. **双方向リンク**確保（1 周目で全判定収集、2 周目で逆参照書込）
6. log.md に `wikilink-batch` 種別で記録

**Claudian は使わない**: Claudian プラグインは知識利用 I/F（Obsidian 内で Claude Code を起動するラッパー）であり、wikilink 自動構築機能は持たない。本ルールはバッチ実装で代替する（B-1 で前提誤り判明）。

---

## 2. 対象スコープ

| 対象 | 理由 |
|---|---|
| `wiki/atomic/{analysis,decisions,insights}/` | アトミック知識間のクロスリファレンス強化（主目的）|

将来拡張候補（現バッチでは対象外）:
- `wiki/systemic/{ドメイン}/` の章間リンク
- `workspace/memos/` から既存知識への橋渡し
- `workspace/projects/{project-name}/` のプロジェクト内設計資料間

---

## 3. 対象外

| 対象外 | 理由 |
|---|---|
| `_product/` `_instance/` `_planning/` `_onboarding/` | 管理文書、知識ではない |
| `raw/inbox/` `raw/dialogue/` `raw/archive/` `raw/.quarantine/` | 一次情報 / 対話記録 / 処理済み / 機密疑い、ingest 経路で別途処理 |
| `wiki/_unsorted/` | 信頼度 < 0.5、リンク先として不適 |
| `output/` | 成果物、別ライフサイクル |
| `evolution/` | Vault 進化記録、別ゾーン |

---

## 4. 候補抽出ロジック

`wikilink-batch.ps1` 内の `Get-LinkCandidates` 関数で実装:

1. 全 atomic ノートに対して以下のスコアを計算:
   - **タイトル類似度** (重み 0.4): 完全一致 / 部分一致 / 共通 2-gram 比率
   - **tag 重複数** (重み 0.3): 共通タグ数 / 5 でクリップ
   - **本文 BoW Jaccard** (重み 0.3): 英数字 3+ 文字 + CJK 2+ 文字のトークンセットによる Jaccard 類似度
2. PreScore 加重和でソート、上位 8 件を抽出
3. PreScore < 0.05 は除外（無関係候補を Claude に渡さない、コスト削減）

---

## 5. Claude スコアリング（信頼度閾値）

候補 8 件を Claude CLI に一括投入し、JSON 配列で関連度スコア（0.0〜1.0）を取得。`.claude/rules/classify.md` §1.1 と整合する 3 段階で振り分け。

| score | 挙動 |
|---|---|
| ≥ 0.8 | frontmatter `related:` に追加 |
| 0.5 〜 0.8 | frontmatter `related_pending:` に追加（ユーザー承認待ち）|
| < 0.5 | 棄却 |

**プロンプト**: `_product/modules/wikilink/prompts/wikilink-prompts.txt` に外部化（B 方式、UTF-8 BOM なし）。`@@system_prompt` / `@@user_prompt` を `Load-Prompts` 関数で読み込む。

---

## 6. union 差分マージ（既存 frontmatter を破壊しない）

既存の `related:` `related_pending:` は **union マージ**で保持:
- 既存リスト + 新規候補を集合演算で統合
- 重複排除（同一 `[[Stem]]` を二重追加しない）
- 既存の手動編集値も保持（バッチが上書きしない）

`related:` に昇格したリンクは `related_pending:` から削除。

---

## 7. 双方向リンク

1 周目: 全ターゲットの判定結果を `decisions` Hashtable に集約、逆参照を `reverseMap` に蓄積。
2 周目: ターゲットでない側にも逆参照を書き込み（A→B が成立すれば B 側にも A を追加）。

---

## 8. frontmatter 拡張

```yaml
---
title: ...
related:                      # 関連ノート（信頼度 ≥ 0.8、自動追加 + 手動編集可）
  - "[[関連ノートA]]"
  - "[[関連ノートB]]"
related_pending:              # 候補（信頼度 0.5〜0.8、ユーザー承認待ち）
  - "[[候補ノートC]]"
claudian_last_run: 2026-05-04T01:00  # 最終リンク評価実行時刻（互換のため名称維持）
---
```

`claudian_last_run` の名称は v3.x からの互換維持のため。実体は wikilink-batch の最終実行時刻。

---

## 9. ingest-batch との競合回避

ingest-batch.ps1（`_product/modules/ingest/scripts/`）と同一ノートを更新する可能性がある:

| バッチ | 書き込み対象フィールド |
|---|---|
| ingest-batch | `title` / `source` / `created` / `tags` / `confidence` / `review_status` + 本文 |
| wikilink-batch | `related` / `related_pending` / `claudian_last_run` のみ |

フィールドが分離されているため Last-Write-Wins でも実害なし。

---

## 10. 実行モード

| モード | 起動方法 | 用途 |
|---|---|---|
| 通常実行 | `run-wikilink.bat` ダブルクリック（全件、確認プロンプト付き）| 月次レビュー時の一括更新 |
| dry-run | `_product/modules/wikilink/scripts/wikilink-batch.ps1 -WhatIf` | 変更プレビューのみ |
| 件数制限 | `wikilink-batch.ps1 -LimitFiles N` | 動作確認 / 段階適用 |
| 増分実行 | `wikilink-batch.ps1 -Incremental` | `claudian_last_run` 以降に mtime 更新があったファイルのみ |

---

## 11. デバイス制約

**マスター PC 単一書き込み原則を維持**: wikilink-batch はマスター PC（`_instance/master.json` で指定された機）でのみ実行。サブ機（Mac/Win いずれでも）は Remotely Save で frontmatter 更新を受け取るのみ。

iOS は対象外（バッチを起動しない）。

---

## 12. コスト管理

Claude CLI（`claude -p`）を Max プラン定額で呼び出すため、API キーや従量課金は不要。バッチ 1 回の呼び出し回数:
- 全件実行: 約 49 件 × 1 候補リスト = 49 呼び出し
- 増分実行: 変更ファイル数のみ
- 月次レビュー時のみ実行で運用負荷も軽微

詳細プロンプトとモデル選択は Claude Code CLI 側に委譲（Opus 4.6 / Sonnet 等、`claude /login` 認証時の選択に依存）。
