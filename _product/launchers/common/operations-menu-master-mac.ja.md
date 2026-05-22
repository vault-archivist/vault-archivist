---
title: 操作メニュー（Master / macOS）
type: launcher-hub
created: 2026-05-09
updated: 2026-05-20
os: macos
---

# 操作メニュー — Vault Archivist (macOS マスター)

> **Languages: 🇬🇧 [English](operations-menu-master-mac.md) | 🇯🇵 日本語**

Vault の各種操作を一覧する **入口** です。各バッチを Obsidian 内のリンクからクリック起動できます。

## クイックリファレンス（よく使う 3 操作）

| 操作 | 用途 | 起動 |
|---|---|---|
| **1-ingest** | ファイル投入後の取り込み | [実行](1-ingest.command) |
| **A-periodic-review** | 定期レビュー支援 | [実行](A-periodic-review.command) |
| **D-new-domain-suggester** | 新ドメイン提案 / `-Adopt` で採用 | [実行](D-new-domain-suggester.command) |

<details>
<summary>📖 操作の基礎知識（初回のみ参照、慣れたら閉じておく）</summary>

### 起動方法

各操作の「実行」リンクをクリックすると、対応する `.command` が macOS の Terminal で起動します。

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

| 順序 | 操作 | 用途 | 推奨タイミング | 起動 |
|---|---|---|---|---|
| C | gateway | `~/Obsidian-Inbox/` のファイルを `raw/inbox/` に転送（手動投入の補助、通常は 1-ingest が自動実行）| inbox 経路の検証時のみ | [実行](C-gateway.command) |

> ℹ️ macOS では LaunchAgent 経由の常駐自動起動も任意で選択可能（詳細は `_onboarding/operations-manual.ja.md` §1.C 方法 3）。

### 1.2 メイン知識化（必須）

| 順序 | 操作 | 用途 | 推奨タイミング | 起動 |
|---|---|---|---|---|
| 1 | ingest | `~/Obsidian-Inbox/` → `raw/inbox/` 転送 + `wiki/atomic/` 変換 + 画像 OCR まで一括実行 | 投入後（都度） | [実行](1-ingest.command) |

### 1.3 補助知識化（任意モジュール）

メインフローを補完する任意モジュール群。必要に応じて `enable-modules.sh --add` で有効化。

| 順序 | 操作 | 用途 | 推奨タイミング | 起動 |
|---|---|---|---|---|
| 5 | comment-scan | wiki 内 `%% @claude:* %%` コメントを処理する | コメント記入後 | [実行](5-comment-scan.command) |

### 1.4 体系化（systemic）

atomic を採用者定義のドメイン・章へ体系化する。

| 順序 | 操作 | 用途 | 推奨タイミング | 起動 |
|---|---|---|---|---|
| 3 | atomic-to-systemic | ドメイン分類 + 章割当（信頼度 ≥ 0.8 のみ自動採用、案 A）| 定期レビュー時 | [実行](3-atomic-to-systemic.command) |
| 3a | atomic-to-systemic-synthesize | 各章にアサインされた atomic を AI で章本文に統合 → `wiki/systemic/{domain}/{NN}_{name}.md` 直接配置 | 3 の後 | [実行](3a-atomic-to-systemic-synthesize.command) |
| D | new-domain-suggester（提案）| 新ドメイン候補を提案ファイル `evolution/patterns/{YYYY-MM}_新ドメイン提案.md` として生成 | 定期レビュー時 | [実行](D-new-domain-suggester.command) |
| D | new-domain-suggester `-Adopt`（採用）| 提案ファイル内 「採用: true」候補のみ `_instance/.../systemic-domains.md` に追記 + `wiki/systemic/{newdomain}/_MOC.md` 雛形作成 | 提案ファイル編集後 | (引数 `-Adopt` 付きで直接実行) |

---

## 2. 体系的知識の活用

成果物のライフサイクル管理。

| 順序 | 操作 | 用途 | 推奨タイミング | 起動 |
|---|---|---|---|---|
| 7 | output | `output/` 配下のメタデータと状態（draft / review / approved / superseded）を整理 | 成果物作成後 | [実行](7-output.command) |

---

## 3. 品質管理・定期レビュー

知識の品質を維持・向上するためのレビュー支援。

### 3.1 自動振り分け（A の前に実行）

| 順序 | 操作 | 用途 | 推奨タイミング | 起動 |
|---|---|---|---|---|
| E | auto-review | `wiki/atomic/` の `needs_review` を Claude が一括判定し approved / unsorted / ユーザー確認待ちに自動振り分け | 定期レビュー時（A の前）| [実行](E-auto-review.command) |
| E2 | quarantine-review | `raw/.quarantine/` を Claude が一括判定し 再 ingest 推奨 / 機密確定 / ユーザー確認待ちに自動振り分け | 定期レビュー時（A の前）| [実行](E2-quarantine-review.command) |

### 3.2 レビュー支援

| 順序 | 操作 | 用途 | 推奨タイミング | 起動 |
|---|---|---|---|---|
| 2 | wikilink | 単一知識（atomic）ノート間の関連リンクを構築する | 定期レビュー時 | [実行](2-wikilink.command) |
| F | tags-backfill | 既存 `wiki/atomic/` ノートのうち `tags: []` のものを Claude CLI で遡及付与 | 既存ノートのタグなしが多い時 | [実行](F-tags-backfill.command) |
| A | periodic-review | 定期レビュー支援（needs_review 一覧 / feedback パターン抽出 / rules 昇格提案 / focused サマリ / Git スナップショット）| 定期レビュー時 | [実行](A-periodic-review.command) |

---

## 4. マルチデバイス連携

複数デバイスでマスター / サブ運用する場合のみ。

| 順序 | 操作 | 用途 | 推奨タイミング | 起動 |
|---|---|---|---|---|
| 8 | rules-mirror | `.claude/rules/` をメイン PC からサブ PC へ単方向同期する | rules 変更後 | [実行](8-rules-mirror.command) |

---

## 推奨実行順序（定期レビュー時）

```
[投入]    1. C-gateway（必要時のみ）
          ↓
[取込]    2. 1-ingest                — 未処理素材を取り込む
          ↓
[補助]    3. 5-comment-scan          — @claude: コメント駆動を処理
          ↓
[体系化]  4. 3-atomic-to-systemic    — ドメイン分類 + 章割当
          5. 3a-...-synthesize       — 章本文 AI 執筆
          6. D-new-domain-suggester  — 新ドメイン候補を提案ファイルとして出力
          7. (人手)                  — 提案ファイルを Obsidian で編集、採用候補に「採用: true」設定
          8. D-new-domain-suggester -Adopt — `_instance/.../systemic-domains.md` 追記 + 新ドメインフォルダ作成
          ↓
[品質]    9. E-auto-review           — needs_review 自動振り分け
         10. E2-quarantine-review    — quarantine 自動振り分け
         11. 2-wikilink              — atomic 間のリンク再構築（新規 atomic が増えたため）
         12. F-tags-backfill         — タグ無し atomic の遡及補完
         13. A-periodic-review       — レビュー支援を生成
          ↓
[人手]   14. (人手)                  — evolution/reviews/{YYYY-MM}/summary.md の user_review_required と rules-proposals/ を確認
```

> 📝 **メンテナンス系（任意）**: `9-lint` (スクリプト品質チェック、開発者向け) と `G-image-ocr` (画像のみ再処理、通常 1-ingest が自動実行) は採用者の通常運用では不要のため操作メニューには載せていません。必要時は `actions/9-lint.command` / `actions/G-image-ocr.command` を直接実行してください。
>
> 📝 **将来の改善**: 月次定型作業 (E → E2 → A 等) を 1 つのバッチで完結する `M-monthly-review` 統合バッチを BL-41 として検討中（v1.0.0 launch 後）。

---

## 参照

- 各モジュールの詳細仕様: [`_planning/specs/03-modules.md`](../../../_planning/specs/03-modules.md) モジュール詳細仕様
- バッチの命名規約と運用: [`_planning/specs/05-operations.md`](../../../_planning/specs/05-operations.md) §5.3 バッチ運用
- 操作の詳細説明: [`_onboarding/operations-manual.ja.md`](../../../_onboarding/operations-manual.ja.md)
- 推奨プラグイン: [`_planning/specs/05-operations.md`](../../../_planning/specs/05-operations.md) §5.6 推奨プラグイン
