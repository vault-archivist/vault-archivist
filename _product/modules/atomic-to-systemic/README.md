# atomic-to-systemic モジュール（_product 側）

**必須/任意**: 任意
**依存**: core, ingest
**最終更新**: 2026-05-16（v6.0 仕様準拠: ドメイン定義を _instance/ 側 Markdown 化 + 信頼度 0.8 閾値自動採用 + 章本文を wiki/systemic/ 直接配置）

## 役割

atomic → systemic ドメイン章への自動知識化バッチ。spec `_planning/specs/01-overview.md` §4.2.3 の **案 A 自動採用方式** に従い、信頼度 ≥ 0.8 の章割当のみ確定し、章本文は `wiki/systemic/{domain}/{NN}_{name}.md` に直接配置する。レビューは月次の `_change-log` 確認に集約。

## ドメイン定義の所在（v6.0 重要変更）

ドメイン定義は **`_instance/modules/atomic-to-systemic/systemic-domains.md`** に置く（採用者が編集する Markdown ファイル）。配布物本体（`_product/`）にはドメイン定義を含めない（リリース時はドメインなしの状態）。

- 新規セットアップ時、`setup-new-device` が `_product/templates/_instance-init/modules/atomic-to-systemic/systemic-domains.md`（スケルトン、記入例 1 ドメイン）を `_instance/` 側にコピー
- 採用者は `D-new-domain-suggester` でドメイン候補を AI 提案 → `adopt: true` 編集 → `D-new-domain-suggester -Adopt` で自動採用、`_instance/.../systemic-domains.md` に追記される
- 旧 `_product/modules/atomic-to-systemic/keywords/atomic-to-systemic-keywords.txt`（独自 `:` `|` 区切り txt 形式）は v6.0 で廃止、Markdown table 形式に置換

## 機能

- **ドメイン横断並列処理**: 採用者が定義した全ドメインを一括処理（`-Domain all` 既定、または `-Domain <name>` で個別実行）
- **KW 一次判定 + Claude CLI フォールバック**: 多義的・未該当ノートは Claude が判定（Max プラン定額）
- **偽陽性対策**: ASCII キーワード（"AI" 等）は語境界 (`\bAI\b`) でマッチ、`除外キーワード` で誤分類しやすい KW を一括除外
- **信頼度 0.8 閾値による自動採用（v6.0、案 A）**: ② batch で信頼度 ≥ 0.8 のみ `_assignment.json` の章割当を確定。閾値未満は Chapter=null として未割当となり、③ synthesize 段階の対象から外れる（「判断に困るものは作業しない」）
- **未分類カテゴリ集約**: 信頼度 0.8 未満／全ドメイン除外のノートは `_unsorted_atomic` セクションに集約 → `evolution/patterns/{YYYY-MM}_新ドメイン候補.md` に出力（F-C1g 前段入力）
- **章本文 AI 統合執筆（synthesize、v6.0 直接配置方式）**: 前段 `_assignment.json` の確定割当をもとに、各章にアサインされた atomic notes を Claude CLI に渡し、統合された散文として章本文を生成。**出力は `wiki/systemic/{domain}/{NN}_{name}.md` に直接配置**。既存ファイルは上書き、月次事後確認用に `.proposals/_change-log_{YYYY-MM-DD}.md` を出力
- **新ドメイン提案 + 自動採用バッチ**: `D-new-domain-suggester` で AI 提案 → ユーザーが `adopt: true` 編集 → `-Adopt` で `systemic-domains.md` 自動追記 + `wiki/systemic/{newdomain}/_MOC.md` 雛形作成
- **Mac/Win 完全同一機能（v6.0）**: Mac 版 `.sh` と Win 版 `.ps1` で同等の機能を提供（bash 3.2 互換実装、jq 依存）

## 主要ファイル

### 配布物（`_product/` 配下、採用者編集不可）

- `scripts/atomic-to-systemic-batch.ps1` / `.sh` — ドメイン分類バッチ本体（ASCII 維持、systemic-domains.md を Markdown parse で読込）
- `scripts/atomic-to-systemic-synthesize.ps1` / `.sh` — 章本文 AI 統合執筆
- `scripts/new-domain-suggester.ps1` / `.sh` — 新ドメイン提案 + 採用バッチ（F-C1g）
- `prompts/new-domain-prompts.txt` — new-domain-suggester 用 Claude プロンプト辞書（B 方式、UTF-8 BOM なし）
- `prompts/chapter-synthesis.txt` — atomic-to-systemic-synthesize 用 Claude プロンプト辞書（B 方式、UTF-8 BOM なし）
- `messages/new-domain-messages.txt` — 内部 i18n メッセージ辞書（msg:<id>:<text> 形式、UTF-8 BOM なし）

### 採用者編集対象（`_instance/` 配下）

- `_instance/modules/atomic-to-systemic/systemic-domains.md` — **ドメイン定義 + 章構成 + 分類/除外キーワード**（Markdown table 形式、採用者が直接編集 or `-Adopt` で自動追記される）

### テンプレート（`_product/templates/_instance-init/` 配下、setup 時にコピーされる）

- `modules/atomic-to-systemic/systemic-domains.md` — `_instance/` 側スケルトン（記入例 1 ドメイン）

## 起動方法

| シーン | コマンド |
|---|---|
| Vault ルート直下のランチャ | `actions/3-atomic-to-systemic.bat`（全ドメイン本実行、Mac は `.command`）|
| dry-run | `actions/3-atomic-to-systemic.bat -DryRun` |
| 単一ドメイン | `actions/3-atomic-to-systemic.bat -Domain ai`（採用者定義ドメイン名）|
| 直接実行 | `powershell -File scripts\atomic-to-systemic-batch.ps1 -Domain all` |
| 章本文 AI 統合執筆（全章） | `actions/3a-atomic-to-systemic-synthesize.bat -Domain all` |
| 章本文 AI 統合執筆（dry-run）| `actions/3a-atomic-to-systemic-synthesize.bat -DryRun` |
| 章本文 AI 統合執筆（単一章）| `actions/3a-atomic-to-systemic-synthesize.bat -Domain ai -Chapter 01` |
| 新ドメイン提案（現在月） | `actions/D-new-domain-suggester.bat` |
| 新ドメイン提案 dry-run | `actions/D-new-domain-suggester.bat -DryRun` |
| 新ドメイン提案（月指定） | `actions/D-new-domain-suggester.bat -Month 2026-05` |
| **新ドメイン採用** | `actions/D-new-domain-suggester.bat -Adopt`（`adopt: true` の候補のみ採用）|

## atomic-to-systemic-batch（ドメイン分類）

ingest 済みの atomic ノートを採用者定義の各ドメイン・章に分類し、信頼度 ≥ 0.8 のみ `_assignment.json` に確定割当として記録する（spec §3.2.2 / §4.2.2）。

- **入力**: `wiki/atomic/{analysis,decisions,insights}/*.md`（approved/auto）+ `_instance/modules/atomic-to-systemic/systemic-domains.md`
- **出力**:
  - `wiki/systemic/{domain}/.proposals/_assignment.json` — per-atomic 決定記録（信頼度 ≥ 0.8 のみ chapter フィールド設定）
  - `wiki/systemic/{domain}/.proposals/_MOC.md.suggested` — Map of Content（章構成俯瞰用）
  - `evolution/patterns/{YYYY-MM}_新ドメイン候補.md` — 信頼度 < 0.8 の未分類 atomic 集約（new-domain-suggester 前段入力）
- **挙動**: `_instance/.../systemic-domains.md` 不在 or ドメイン定義 0 件の場合は警告メッセージ表示後 exit 0（採用者は `D-new-domain-suggester` でドメインを追加）

## atomic-to-systemic-synthesize（章本文 AI 統合執筆）

前段 batch が生成した `_assignment.json` を入力に、各章にアサインされた atomic notes を Claude CLI に渡して章本文を **統合的な散文として** 生成する。

- **入力**: `wiki/systemic/{domain}/.proposals/_assignment.json` + `wiki/atomic/**/*.md`
- **出力（v6.0 仕様）**:
  - `wiki/systemic/{domain}/{NN}_{name}.md` — 章本文を **直接配置（自動採用）**、`review_status: auto-adopted`
  - `wiki/systemic/{domain}/.proposals/_change-log_{YYYY-MM-DD}.md` — 追加・更新サマリ（月次事後確認用）
- **既存ファイルとのマージ**: 単純上書き（v1.0.0 launch 仕様、洗練されたマージは BL-39 で検討）
- **Claude プロンプト**: B 方式で `prompts/chapter-synthesis.txt` に外部化
- **スイッチ**: `-Domain` / `-Chapter` / `-DryRun` / `-MaxChars`（default 12000）
- **プロンプト注入対策**: atomic 本文は `Invoke-ClaudeCli` の `-ExternalContent` 経由

## new-domain-suggester（新ドメイン提案 + 採用、2 モード）

### 提案モード（既定）

未分類 atomic 群を入力に、Claude CLI で「新ドメイン定義 + 章構成（5 章程度）+ atomic 振り分け案」を提案する。

- **入力**: `evolution/patterns/{YYYY-MM}_新ドメイン候補.md`（atomic-to-systemic-batch で生成）+ `prompts/new-domain-prompts.txt`
- **出力**: `evolution/patterns/{YYYY-MM}_新ドメイン提案.md`（信頼度 0.7 以上の候補のみ、各候補に `adopt: false` フィールド付き）
- **スイッチ**: `-DryRun`（標準出力のみ）/ `-Month YYYY-MM`（対象月）

### 採用モード（`-Adopt` / `--adopt`）

ユーザーが提案ファイルで `adopt: true` に編集した候補のみ自動採用する。

- **入力**: `evolution/patterns/{YYYY-MM}_新ドメイン提案.md`
- **出力**:
  - `_instance/modules/atomic-to-systemic/systemic-domains.md` への新ドメインセクション追記
  - `wiki/systemic/{newdomain}/` フォルダ作成
  - `wiki/systemic/{newdomain}/_MOC.md` 雛形作成
  - 提案ファイルを `_新ドメイン採用済_{YYYY-MM-DD}.md` にリネーム（履歴保持）
- **設計**: `adopt: false` の候補は自動採用しない（人手承認なしでドメインが追加されない構造的保証）

## 採用フロー

1. `_instance/modules/atomic-to-systemic/systemic-domains.md` を Obsidian で編集 or `D-new-domain-suggester -Adopt` で自動追記
2. `actions/3-atomic-to-systemic.bat` で分類 → `_assignment.json` 生成
3. `actions/3a-atomic-to-systemic-synthesize.bat` で章本文 AI 執筆 → `wiki/systemic/` 直接配置
4. 月次 `A-periodic-review` で `_change-log` を確認、問題箇所のみ手動修正

## 参照

- 計画書: `_planning/specs/03-modules.md` (モジュール詳細仕様) と `_planning/specs/01-overview.md` §3.2 / §3.3 / §4.2 (データフロー + 処理フロー)
- ルール: `.claude/rules/product-readonly.md`（\_product/ 編集禁止）
