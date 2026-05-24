---
title: 操作メニュー（Master / macOS）
type: launcher-hub
created: 2026-05-09
updated: 2026-05-22
os: macos
---

# 操作メニュー — Vault Archivist (macOS マスター)

> **Languages: 🇬🇧 [English](operations-menu-master-mac.md) | 🇯🇵 日本語**

Vault の各種操作を一覧する **入口** です。各バッチを Obsidian 内のリンクからクリック起動できます。
**節番号 (1.1, 1.2, ...) がそのまま推奨実行順序** です。上から順に実行すれば定期レビューが一巡します。複数行の表では `ステップ` 列 (①②③) が表内の順序を表します。

## クイックリファレンス（よく使う 3 操作）

| 操作 | コマンド |
|---|---|
| ファイル投入後の取り込み | [`1-ingest`](1-ingest.command) |
| 定期レビュー支援 | [`A-periodic-review`](A-periodic-review.command) |
| 新ドメイン提案（採用は §1.4 ⑤） | [`D-new-domain-suggester`](D-new-domain-suggester.command) |

<details>
<summary>📖 操作の基礎知識（初回のみ参照、慣れたら閉じておく）</summary>

### 起動方法

各操作の「コマンド」リンクをクリックすると、対応する `.command` が macOS の Terminal で起動します。

### 初回クリック時の確認ダイアログ

実行ファイルへのリンクをクリックすると、Obsidian のセキュリティ機能により以下の確認ダイアログが表示されます。

> **Run executable file?**
> This link points to an executable file. Running it could harm your computer.
> File: .../actions/X-xxx.command
> [Run File] [キャンセル]

**Run File** をクリックすると `.command` が起動します。これは Obsidian の標準的な安全機能であり、毎回確認が出るのが正常です。追加の設定変更やプラグイン導入は不要です。

代替方法: Finder から `actions/` フォルダを開き、直接 `.command` をダブルクリックしても同じく起動できます（こちらは確認ダイアログなし）。なお `.command` が「開発元未確認」で起動拒否される場合は、Finder で右クリック → 「開く」 → 「開く」で 1 回認証してください（以後は通常クリックで起動可能）。

### `.command` への実行権限付与（初回のみ）

新規導入直後やマスター切替直後は実行ビット (`x`) が付いていない場合があります。Terminal で以下を 1 回だけ実行してください（`apply-master-mode.sh` 経由の場合は自動付与されます）:

```bash
chmod +x ~/Obsidian-Top/actions/*.command
```

詳細な操作解説は [`_onboarding/operations-manual.ja.md`](../../../_onboarding/operations-manual.ja.md) を参照してください。

</details>

---

## 1. 知識化フロー（通常運用）

`raw/inbox/` から `wiki/atomic/` → `wiki/systemic/` へ、ユーザーの素材を段階的に知識化するメインフロー。

### 1.1 投入経路（pre-ingest）

外部素材を `raw/inbox/` に集約する経路。

| 操作 | 推奨タイミング | コマンド |
|---|---|---|
| `~/Obsidian-Inbox/` のファイルを `raw/inbox/` に転送（手動投入の補助、通常は 1-ingest が自動実行）| inbox 経路の検証時のみ | [`C-gateway`](C-gateway.command) |

> ℹ️ macOS では LaunchAgent 経由の常駐自動起動も任意で選択可能（詳細は `_onboarding/operations-manual.ja.md` §1.C 方法 3）。

### 1.2 メイン知識化（必須）

投入された素材を一括で atomic 知識へ変換する基本フロー。

| 操作 | 推奨タイミング | コマンド |
|---|---|---|
| `~/Obsidian-Inbox/` → `raw/inbox/` 転送 + `wiki/atomic/` 変換 + 画像 OCR まで一括実行 | 投入後（都度） | [`1-ingest`](1-ingest.command) |

### 1.3 補助知識化（任意モジュール）

メインフローを補完する任意モジュール群。

| 操作 | 推奨タイミング | コマンド |
|---|---|---|
| wiki 内 `%% @claude:* %%` コメントを処理する | コメント記入後 | [`5-comment-scan`](5-comment-scan.command) |

### 1.4 体系化（systemic）

atomic を採用者定義のドメイン・章へ体系化する。ドメイン分類 → 章本文 AI 統合 → 新ドメイン提案・採用 まで一連で扱う。

| ステップ | 操作 | 推奨タイミング | コマンド |
|---|---|---|---|
| ① | ドメイン分類 + 章割当（信頼度 ≥ 0.8 のみ自動採用、案 A）| 定期レビュー時 | [`3-atomic-to-systemic`](3-atomic-to-systemic.command) |
| ② | 各章にアサインされた atomic を AI で章本文に統合 → `wiki/systemic/{domain}/{NN}_{name}.md` 直接配置 | ① の後 | [`3a-atomic-to-systemic-synthesize`](3a-atomic-to-systemic-synthesize.command) |
| ③ | 新ドメイン候補を提案ファイル `evolution/patterns/{YYYY-MM}_新ドメイン提案.md` として生成 | 定期レビュー時 | [`D1-new-domain-suggester`（提案）](D-new-domain-suggester.command) |
| ④ ⏸ | Obsidian で提案ファイルを開き、採用候補の `採用: false` を `採用: true` に編集 | ③ の後 | （人手）— |
| ⑤ | 「採用: true」候補のみ `_instance/.../systemic-domains.md` に追記 + `wiki/systemic/{newdomain}/_MOC.md` 雛形作成 | ④ の後 | [`D2-new-domain-suggester`（採用）](D-new-domain-suggester-adopt.command) |

---

## 2. マルチデバイス連携

複数デバイスでマスター / サブ運用する場合のみ。

| 操作 | 推奨タイミング | コマンド |
|---|---|---|
| `.claude/rules/` をメイン PC からサブ PC へ単方向同期する | rules 変更後 | [`8-rules-mirror`](8-rules-mirror.command) |

---

## 3. 品質管理

知識の品質を維持・向上させ、成果物まで管理する一連の運用。**節番号順 (3.1 → 3.2 → 3.3) で実行すれば定期レビューが完結します。**

### 3.1 レビュー

| ステップ | 操作 | 推奨タイミング | コマンド |
|---|---|---|---|
| ① | `wiki/atomic/` の `needs_review` を Claude が一括判定し approved / unsorted / ユーザー確認待ちに自動振り分け | 定期レビュー時 | [`E-auto-review`](E-auto-review.command) |
| ② | `raw/.quarantine/` を Claude が一括判定し 再 ingest 推奨 / 機密確定 / ユーザー確認待ちに自動振り分け | 定期レビュー時 | [`E2-quarantine-review`](E2-quarantine-review.command) |
| ③ | 定期レビュー支援（needs_review 一覧 / feedback パターン抽出 / rules 昇格提案 / focused サマリ / Git スナップショット）| 定期レビュー時 | [`A-periodic-review`](A-periodic-review.command) |

### 3.2 品質改善

| ステップ | 操作 | 推奨タイミング | コマンド |
|---|---|---|---|
| ① | 単一知識（atomic）ノート間の関連リンクを構築する | 定期レビュー時 | [`2-wikilink`](2-wikilink.command) |
| ② | 既存 `wiki/atomic/` ノートのうち `tags: []` のものを Claude CLI で遡及付与 | 既存ノートのタグなしが多い時 | [`F-tags-backfill`](F-tags-backfill.command) |

### 3.3 体系的知識の活用

成果物のライフサイクル管理。

| 操作 | 推奨タイミング | コマンド |
|---|---|---|
| `output/` 配下のメタデータと状態（draft / review / approved / superseded）を整理 | 成果物作成後 | [`7-output`](7-output.command) |

---

## 参照

- 各モジュールの詳細仕様: [`_planning/specs/03-modules.md`](../../../_planning/specs/03-modules.md) モジュール詳細仕様
- バッチの命名規約と運用: [`_planning/specs/05-operations.md`](../../../_planning/specs/05-operations.md) §5.3 バッチ運用
- 操作の詳細説明・トラブルシュート・上級者向けスクリプト (`9-lint` / `G-image-ocr` 等): [`_onboarding/operations-manual.ja.md`](../../../_onboarding/operations-manual.ja.md)
- 推奨プラグイン: [`_planning/specs/05-operations.md`](../../../_planning/specs/05-operations.md) §5.6 推奨プラグイン
