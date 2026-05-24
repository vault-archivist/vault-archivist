# Architecture Overview — Vault Archivist

> **Languages: [🇬🇧 English](architecture.md) | 🇯🇵 日本語**

本文書では、README より一段深く Vault Archivist の設計思想・構造・モジュール構成を理解したい方向けに、システム全体像を説明します。

---

## 設計思想

Vault Archivist は「**散らかった個人の記録を、AI セカンドブレインに変える**」ことを目的とした AI エージェントです。個人の知識資産（メール、Web 記事、メモ、業務ファイル、AI 対話など）は複数のツール・デバイスに散在しがちで、以下の問題を引き起こします:

- 情報が複数のアプリ・サービスに分散して必要な時に見つからない
- AI との対話で得た知見が使い捨てになる
- キーワードを覚えていないと過去のノートを再発見できない
- 整理が手作業負荷で続かず「あとで」の山が増える
- マルチデバイス間で同じ知識ベースを共有できない

Vault Archivist は、これらを **「あなたが集めたすべてを AI が捉え、整理し、呼び戻す」** パーソナル AI エージェントとして解決します。ユーザーは「集める」ことに集中し、整理と呼び戻しは AI に任せる設計です。

### 3 つの基盤

1. **Obsidian** — ローカルファースト知識ヴォルト（あなたのファイル、あなたのマシン、SaaS ロックイン無し）
2. **Claude Code** — バックグラウンドで整理・要約・呼び戻しを担う AI エージェント
3. **Remotely Save** — クロスデバイス同期層（OneDrive / S3 / WebDAV / Dropbox など）

### 設計の 6 原則

| #   | 原則                               | 実装上の反映                                                                                      |
| --- | -------------------------------- | ------------------------------------------------------------------------------------------- |
| 1   | **モジュール疎結合**                     | 各モジュールは `_product/modules/{name}/` 配下に自己完結。不要モジュールを削除しても他に影響しない                             |
| 2   | **データ層と機能層の分離**                  | ユーザーデータ（`workspace/` `wiki/` `raw/`）とシステム配布物（`_product/` `_instance/`）が物理的に分離               |
| 3   | **マスター単一書き込み原則**                 | Wiki 書き込み・バッチ処理は常にマスター 1 機のみ。サブデバイスは読み取り専用                                                  |
| 4   | **OS 標準シェル + Claude Code 委譲**    | PowerShell / shell + Claude Code CLI で完結                                                       |
| 5   | **Single Source of Truth（SSoT）** | 情報を重複させない。`.claude/rules/` は `_product/rules/` を `rules-mirror` モジュールでミラーリング                |
| 6   | **配布物の不変性**                      | `_` プレフィックスフォルダ（`_product/` `_onboarding/`）はベンダーが更新。ユーザーは `_instance/` の override 経路でカスタマイズ |

---

## 知識のライフサイクル

Vault Archivist における知識は 4 段階を流れます:

```
[投入] raw/inbox/              外部一次情報（メモ / Web 切り抜き / PDF / Office 文書 / AI 対話）
   ↓ ingest バッチ（Claude が分類、機密スキャン、frontmatter 生成）
[一次保存] raw/archive/         原本保全
   ↓ アトミック化
[アトミック層] wiki/atomic/      1 ファイル = 1 つの知識
   ↓ atomic-to-systemic 統合
[体系的層] wiki/systemic/        本の章のようにドメイン整理
   ↓ Claude Q&A 経由で呼び戻し
[活用] Claude 対話、成果物生成
```

### 並行フロー

- **個人作業フロー**: `workspace/memos/` のメモを wiki 化したい場合、ユーザーが手動で `raw/inbox/` にコピーして ingest を起動します。
- **Vault 進化フロー**: `evolution/` ゾーンで自己改善ループを実装（feedback → patterns → rules 昇格）

---

## Vault フォルダ構造

Vault Archivist のフォルダは 3 ゾーンに整理されています:

| ゾーン | フォルダ | 編集主体 | 用途 |
|---|---|---|---|
| **1. データ層** | `workspace/` `raw/` `wiki/` `output/` `evolution/` | ユーザー / Claude バッチ | 個人データと構造化知識 |
| **2. 配布物層** | `_onboarding/` `_product/` `_instance/` `_planning/` | ベンダー（ユーザーは override 経由） | 設計ファイル、配布対象、アップデート対象 |
| **3. システム規約** | `.claude/` `.obsidian/` | アプリ管理 | OS / アプリ規約 |

### プレフィックス規則

- プレフィックス無し（`workspace/`, `raw/` 等）→ ユーザー編集可、データ層
- `_` プレフィックス（`_product/` 等）→ 配布物、ベンダー管理
- `.` プレフィックス（`.claude/`, `.obsidian/`）→ アプリ・システム規約

### フォルダツリー

```
Vault-Archivist/
├── actions/                       バッチランチャー（17 ランチャー + 操作メニュー）
├── workspace/                     ユーザー作業ゾーン（memos / files / projects）
├── raw/                           一次情報ゾーン（inbox / dialogue / archive / .quarantine）
├── wiki/                          構造化知識（atomic / systemic / _unsorted）
├── output/                        Claude 生成成果物（YYYY-MM/ バケット）
├── evolution/                     Vault 進化記録（feedback / patterns / promoted / reviews）
├── _onboarding/                   セットアップガイド（リードオンリー）
├── _product/                      配布物（policies / rules / templates / scripts / modules）
├── _instance/                     ユーザー個別データ（policies-override / modules の 1:1 ミラー）
├── _planning/                     開発履歴（ベンダー専用）
├── .claude/                       Claude Code 規約
└── .obsidian/                     Obsidian 規約
```

---

## 配布アーキテクチャ

Vault Archivist は **ベンダー ↔ 採用者間の責務分離** を貫く設計です:

| 原則 | 内容 | 設計上の反映 |
|---|---|---|
| **モジュール性** | 機能単位で取捨選択可能 | `_product/modules/{name}/` 自己完結 |
| **計画と運用の分離** | 開発履歴と日常参照ドキュメントの物理分離 | `_planning/`（ベンダー専用）vs. `_product/` `_instance/`（ユーザー運用） |
| **インスタンス分離** | 共通配布物とユーザー個別データの分離 | `_product/`（共通・上書き対象）vs. `_instance/`（個別・温存対象） |

### `_product/` と `_instance/` の 1:1 対応

```
_product/                          _instance/
├── policies/       ←ミラー→      policies-override/
├── templates/      ←ミラー→      プラグイン定義書.md
├── rules/          ←ミラー→      （.claude/rules/ へ同期）
├── scripts/        ←共有→        （共有）
└── modules/                       modules/
    ├── ingest/     ←override→         ingest/（ユーザーオーバーライド）
    ├── wikilink/   ←override→         wikilink/（ユーザーオーバーライド）
    └── ...
```

### カスタマイズ経路

| 対象 | 編集先 | 読込優先順位 |
|---|---|---|
| ポリシー | `_instance/policies-override/{ファイル名}` | instance → product（先勝ち） |
| モジュール挙動 | `_instance/modules/{module}/overrides/{ファイル名}` | instance → product（先勝ち） |
| プラグイン設定 | `_instance/プラグイン定義書.md` | instance のみ |

---

## 11 モジュール構成

Vault Archivist は **11 モジュール** で構成されます — 必須 3 + 任意 8。**v1.0.0 のデフォルト方針は「全モジュール標準有効化、不要なものを採用者が無効化する (opt-out)」** です。

### 必須モジュール（基盤、常時有効）

| # | モジュール | 知識化段階 | 役割 |
|---|---|---|---|
| 1 | **core** | 全段階 | ポリシー / テンプレート / 共有スクリプト / SSoT ルール（`_product/{policies,rules,templates,scripts}/` 群、概念モジュール） |
| 2 | **ingest** | 投入 → アトミック | `raw/inbox/` → `wiki/atomic/`。機密スキャン、自動分類、frontmatter 生成 |
| 3 | **launchers** | 全段階 UX | `actions/` 配下のバッチランチャー + 操作メニュー（`_product/launchers/` 群、概念モジュール） |

### 任意: 知識構造化

| # | モジュール | 知識化段階 | 役割 |
|---|---|---|---|
| 4 | **wikilink** | アトミック ↔ アトミック | アトミックノート間の `related:` 双方向リンクを Claude 評価で自動構築 |
| 5 | **atomic-to-systemic** | アトミック → 体系 | アトミックノートをドメイン章ファイルへ統合する提案 + 章本文 AI 統合執筆 + 新ドメイン提案・採用 |

### 任意: 品質管理

| # | モジュール | 知識化段階 | 役割 |
|---|---|---|---|
| 6 | **obsidian-comments** | Wiki → Inbox 再投入 | `%% @claude:{cmd} %%` コメント駆動の更新処理 |
| 7 | **periodic-review** | 全段階評価 | 半自動定期レビュー（needs_review 一覧 / feedback パターン抽出 / rule 昇格提案 / focused サマリ / Git スナップショット）|
| 8 | **quarantine-review** | 機密候補振り分け | `raw/.quarantine/` を Claude が一括判定し 再 ingest 推奨 / 機密確定 / ユーザー確認待ち に自動振り分け |

### 任意: ワークフロー

| # | モジュール | 知識化段階 | 役割 |
|---|---|---|---|
| 9 | **output-mgmt** | 成果物ライフサイクル | `output/` の成果物状態（draft / review / approved / superseded）を `meta.md` で管理 |

### 任意: マルチデバイス

| # | モジュール | 知識化段階 | 役割 |
|---|---|---|---|
| 10 | **handoff** | 運用支援 | マルチデバイス間の Claude タスク引き継ぎ（共有テンプレート方式）|
| 11 | **rules-mirror** | 運用支援 | マスター PC → サブ PC への `_product/rules/` 単方向同期（`.claude/rules/` へ反映） |

### モジュール依存グラフ

```
core（必須・概念モジュール、全モジュール共通基盤）
├─ ingest（必須、以下の前提）
│  ├─ wikilink（アトミックノート前提）
│  ├─ atomic-to-systemic（アトミックノート前提）
│  ├─ obsidian-comments（Wiki ノート前提）
│  ├─ periodic-review（レビュー対象前提）
│  └─ quarantine-review（raw/.quarantine/ 前提）
├─ launchers（必須・概念モジュール、バッチ起動 UX）
├─ output-mgmt（output パス前提）
├─ handoff（共有テンプレート方式、依存なし）
└─ rules-mirror（.claude/rules/ 前提）

外部依存:
├─ Remotely Save（rules-mirror / handoff のマルチデバイス同期基盤）
└─ Templater, Custom File Explorer sorting（core のノート生成・表示順序）
```

### 採用パターン

v1.0.0 では **全モジュール標準有効化** がデフォルトのため、採用者は何もしなければ 11 モジュール全機能を利用できます。マルチデバイス運用しない / 任意モジュールを使わない場合のみ無効化を選択します。

| パターン | 含むカテゴリ | モジュール数 | 補足 |
|---|---|---|---|
| **デフォルト構成（推奨）** | 全カテゴリ | 11 モジュール | 単一デバイス〜マスター/サブ運用まで全機能 |
| **シングルデバイス** | 全カテゴリ - マルチデバイス | 9 モジュール | handoff / rules-mirror を無効化 |
| **最小構成** | 基盤のみ + 任意で必要なもの | 3 + 任意 | core / ingest / launchers のみ。さらに必要に応じて任意モジュールを再有効化 |

### モジュールの有効化フロー

初回セットアップ（`setup-mac.command` / `setup-windows.bat`）後、`enable-modules` スクリプトを実行すると **任意モジュール 8 件全てが Y/n プロンプトでデフォルト Y** として提示されます。Enter 連打で全モジュール有効化、`N` を入力したものだけ無効化されます。

```bash
# Mac (対話)
bash _product/scripts/enable-modules.sh

# Mac (自動承認、全任意モジュール有効化)
bash _product/scripts/enable-modules.sh --non-interactive

# Windows (対話)
_product\scripts\enable-modules.ps1

# Windows (自動承認)
_product\scripts\enable-modules.ps1 -NonInteractive
```

選択結果は `_instance/enabled-modules.json` に保存され、再実行で再選択できます。無効化されたモジュールは `_product/modules/` にディスク上は残りますが、ランチャー類は `enabled-modules.json` を参照して呼び出されません。詳細は `_onboarding/operations-manual.{md,ja.md}` の「モジュール有効化」セクションを参照。

---

## 配布ライフサイクル（採用者向け）

### アップデートの受け取り

1. GitHub Releases から最新版 zip をダウンロード
2. Vault フォルダに展開
3. 以下が上書きされます:
   - `_product/`（配布物 SSoT）
   - `_onboarding/`（ガイド類）
   - `setup-{mac,windows}.{command,bat}`（セットアップランチャー）
   - `switch-to-{master,sub}.{command,bat}`（モード切替）
   - ルート `README.md` / `LICENSE.md` / `DISCLAIMER.md`
4. **あなたのデータは絶対に上書きしない**:
   - `_instance/`（あなたのマスター設定、プラグイン設定、periodic-review ノート）
   - `workspace/` `wiki/` `raw/` `output/` `evolution/`（あなたの知識データ）

### マルチデバイス運用

- **シングルマスター原則**: 一度に 1 機のみマスター、他は読み取り専用
- **切替コマンド**: `switch-to-master.command` / `switch-to-sub.command`（Mac）/ `.bat`（Windows）
- **データ同期**: Remotely Save が Vault コンテンツを同期、`actions/` と `.git/` は除外
- **詳細**: [_product/policies/マスター運用ポリシー.md](../_product/policies/マスター運用ポリシー.md) 参照

---

## セキュリティとプライバシー

### 機密情報スキャン

`ingest` モジュールにハイブリッドスキャン搭載:
- **Regex パターン**: メール、電話、クレジットカード、ID 番号
- **LLM 判定**: Claude による文脈判定
- **隔離**: 検出ファイルは `raw/.quarantine/` へ、`wiki/` には決して入らない

### ローカルファースト

- すべてのデータがあなたのマシンに残る
- クラウド同期（Remotely Save）はオプトイン、エンドツーエンド暗号化可能
- Claude Code はローカル動作、API には送信プロンプトのみ届く

---

## Vault Archivist は *これではない*

期待値の整理:

- **SaaS ではない**: サインアップ不要、月額不要、ベンダーロックイン無し
- **データベースではない**: 知識は Obsidian の Markdown ファイルとして存在、完全に可搬
- **「AI が全部やる」ものではない**: AI はあなたを助ける、あなたが主役
- **思考の代替品ではない**: 捕まえる・整理する・呼び戻す — 考えるのはあなた
- **Obsidian そのものではない**: Obsidian の上に乗る層、Obsidian をローカル Vault として活用

---

## 関連資料

- **README**: トップレベルの `README.md` で全体像を
- **クイックスタート**: [_onboarding/quickstart.md](../_onboarding/quickstart.md) — 30 分以内に稼働
- **セットアップガイド**: `_onboarding/setup-*.md` OS・プラグイン別
- **マスター運用ポリシー**: [_product/policies/マスター運用ポリシー.md](../_product/policies/マスター運用ポリシー.md)
- **ライセンス**: [LICENSE.md](../LICENSE.md) — PolyForm Noncommercial 1.0.0

---

**Vault Archivist** — 散らかった記録を、AI セカンドブレインへ。
