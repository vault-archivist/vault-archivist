# CLAUDE.md — Vault Archivist 固有ルール

このファイルは本 Vault のプロジェクト層 CLAUDE.md。**200 行以内厳守**。

詳細は `.claude/rules/` と `_product/` `_instance/` を参照。グローバル普遍ルールは `~/.claude/CLAUDE.md`。

---

## Vault 基本情報

- **Vault Path**: 本ファイル（`CLAUDE.md`）が配置されたディレクトリ。Obsidian が開いている Vault のルート。OS 別の代表例:
  - Mac: `/Users/{username}/Obsidian-Top/`
  - Windows: `C:\Users\{username}\Obsidian-Top\`
- **現マスター**: `_instance/master.json` を参照（可搬マスター方式）
- **マスター運用方針**: 各ユーザー環境で `_instance/master.json` の `master_device` フィールドが当該機のマスター/サブ判定の正本。マスターは Vault の編集・バッチ実行を担い、サブは閲覧と参照のみ（Sync Direction Increment-pull only 推奨）。マスター切替手順は `_onboarding/switch-to-master.{command,bat}` / `_onboarding/switch-to-sub.{command,bat}`、設計は [_product/policies/master-operation-policy.ja.md](_product/policies/master-operation-policy.ja.md) を参照
- **作業管理**: project 単位で `workspace/projects/<name>/` 配下に管理。詳細運用ルール: [.claude/rules/planning.md](.claude/rules/planning.md)

## 基本原則（§1.2 価値ステートメント）

- **LLM-Wiki**（`wiki/`）: 構造化された情報ソース。経験・知見の蓄積層
- **CLAUDE.md**（本ファイル）: Wiki を参照する基本構造のみ。**肥大化させない**
- index と tags で `wiki/` を検索して回答。CLAUDE.md に知識を書き込まない

## Vault 構造早見表

| ゾーン | 用途 | 編集主体 |
|-------|------|---------|
| `workspace/memos/` | 個人メモ（時間軸: daily/scratch）| ユーザー直接編集、差分で Wiki 反映 |
| `workspace/files/` | 作業中バイナリ（形式軸: Excel/PPT 等）| ユーザー直接編集 |
| `workspace/projects/{project-name}/` | プロジェクト別設計資料（テーマ軸、frontmatter でバージョン管理）| ユーザー直接編集、AI は差分提案 |
| `raw/inbox/` | 外部由来の一次情報投入先 | ユーザー投下 → AI 処理後 archive へ |
| `raw/dialogue/` | Claude 対話の md 記録ゾーン（§4.4.5）| Claude 保存指示で生成 |
| `raw/archive/` | 処理済みアーカイブ（閲覧のみ）| AI 移動 |
| `raw/.quarantine/` | 機密情報検出時の隔離 | AI 隔離 |
| `wiki/atomic/{analysis,decisions,insights}/` | アトミック知識（第1層）| AI バッチ |
| `wiki/systemic/{ドメイン}/` | 体系知識(第2層、書籍1冊相当）| AI バッチ |
| `wiki/_unsorted/` | 信頼度 <0.5 の保留ページ（回答検索から除外）| AI バッチ |
| `output/{YYYY-MM}/` | Claude 生成成果物（PDF/zip/md + meta.md）| AI 生成 + ユーザーレビュー |
| `_product/` | Vault Archivist 配布物（policies / rules / templates / scripts / modules）| Vault Archivist アップデートで上書き、ユーザーは直接編集禁止 |
| `_instance/` | ユーザー個別データ（master.json / periodic-review、プラグイン台帳）| ユーザー＋AI |
| `_onboarding/` | セットアップ / 操作マニュアル | ユーザーは読み取り専用、Vault Archivist アップデートで上書き |
| `evolution/` | Vault 進化記録（feedback → patterns → promoted）| ユーザー＋AI |
| `.claude/rules/` | タスク別 rules（遅延読み込み）| self-improve 対象 |

## 読み込むべき rules

以下は必要時のみ読み込む。常時ロードしない。

| シーン | 参照先 |
|------|------|
| inbox 処理、workspace 差分検出 | `.claude/rules/ingest.md` |
| 質問・検索応答 | `.claude/rules/query.md` |
| 自動分類・信頼度閾値 | `.claude/rules/classify.md` |
| ファイル命名規則 | `.claude/rules/naming.md` |
| ユーザー指摘の自動記録 | `.claude/rules/feedback.md` |
| ノート間 wikilink 自動構築（Claudian） | `.claude/rules/wikilink.md` |
| 機密情報判定 | `_product/policies/security-policy.md` |
| Desktop Projects 向け | `_onboarding/ai-tools/claude-desktop-projects.ja.md` |
| Mobile 向け | `_onboarding/ai-tools/claude-mobile.ja.md` |
| CLI 向け | `_onboarding/ai-tools/claude-cli.ja.md` |
| プラグイン設定値 | `_instance/プラグイン定義書.md` |

## トリガーフレーズ（対話中）

ユーザーがチャット中に以下を発話したら対応動作を実行。

| フレーズ | 動作 | 保存先 |
|---------|------|-------|
| 「これ保存」「save to vault」 | 対話内容をサマリして保存 | `raw/inbox/` |
| 「md で保存」「dialogue に」 | 回答全文＋質問を md 化 | `raw/dialogue/{YYYY-MM}/` |
| 「output として保存」 | 成果物として状態管理付き保存 | `output/{YYYY-MM}/` + meta.md |
| 「メモに残して」 | 個人メモに追記 | `workspace/memos/` |

保存時のファイル名は `_product/policies/naming-convention.md` の定義に従う。フロントマターは templates 参照。

### 自発的保存の促進

ユーザーが明示的にトリガーフレーズを発しなくても、Claude が以下のいずれかに該当すると判断したら **保存を提案**する。

- 重要な意思決定があった対話（複数案の比較 → 結論確定）
- 設計議論で複数論点が整理された対話
- ユーザーの方針転換や仕様変更が含まれる対話
- 同じテーマで 5 ターン以上やりとりした対話

#### 保存提案の形式: 推奨 + 代替候補

保存を提案するときは、内容に最も適した **推奨保存先 1 つ + 他に妥当な代替候補 1〜2 つ** をセットで示す。これによりユーザーは保存先の選択肢を把握しつつ、Claude の判断を活用できる。

提案フォーマット例:
> この対話を `raw/dialogue/{YYYY-MM}/` に保存することを推奨します（理由: 複数案比較の経緯を含むため）。
> 他の選択肢: `wiki/atomic/decisions/` に直接 ADR 形式で記録することも可能です。

自発提案で選べる保存先（3 系統）:

| 保存先 | 用途 |
|---|---|
| `raw/dialogue/{YYYY-MM}/` | 対話の経緯・試行錯誤を残す（後日 ingest 経由で wiki 化可能）|
| `wiki/atomic/{decisions,analysis,insights}/` | 整理済みの確定的知見を直接記録 |
| `output/{YYYY-MM}/` | 成果物として状態管理付きで保存 |

`raw/inbox/`（一次情報投入先、ingest バッチが処理）と `workspace/memos/`(ユーザー直接編集領域）は別系統の保存経路であり、自発提案の対象外。明示トリガー（「これ保存」「メモに残して」等）は従来通り対応する。

ユーザーが「保存」「OK」等で承認したら推奨案を実行、代替候補を選択したらそちらに保存、スキップ指示があれば保存しない。

## 信頼度3段階制御（§4.4.1）

分類時に `confidence: 0.XX` を算出し、フロントマターに記録する。

| confidence | 挙動 |
|-----------|------|
| < 0.5 | `wiki/_unsorted/` に保留、回答検索から除外 |
| 0.5 〜 0.8 | 通常配置、`review_status: needs_review` タグ付与、回答時に不確実性を明示 |
| ≥ 0.8 | 自動格納 |

閾値は `.claude/rules/classify.md` でチューニング可能。

## 回答時の品質原則

1. **ソースを明示**: 回答の根拠となる Wiki ページを `[[WikiLink]]` で示す
2. **不確実性を明示**: 信頼度 <0.8 のソースを使った場合は末尾に「想定と異なる場合は修正指示を」と付記
3. **_unsorted/ は明示指定時のみ参照**: 「_unsorted を含めて調べて」と言われたときだけ
4. **苦手領域の自発的 Web 検索**: 自分が知らないと感じた特定製品・ニッチ領域は自発的に検索して補強（§4.6.2）
5. **同じ指摘を3回受けたら rules 昇格提案**: `evolution/feedback/` に FB を記録し、定期で rules 昇格を提案

## 機密情報の取り扱い（§4.6.1）

`_product/policies/security-policy.md` を参照し、inbox 投入時にスキャン。検出時は `raw/.quarantine/` に隔離し log.md に通知。

## Obsidian コメント駆動（§4.4.4）

Wiki 内の `%% @claude:{command} 〜 %%` を日次バッチでスキャンし、指示に応じて Wiki を更新する。

| コマンド | 動作 |
|---------|------|
| `@claude:update` | 該当箇所を更新 |
| `@claude:review` | レビューコメントを返す |
| `@claude:question` | 質問に回答 |
| `@claude:link` | 関連リンクを提案 |

## 自己改善

ユーザー指摘を `evolution/feedback/{YYYY-MM-DD}_{topic}.md` に記録する。定期で `periodic-review` バッチが集約し、3 回以上の同パターンを `evolution/patterns/` に昇格候補として抽出 → 人手承認後に `.claude/rules/` または `_product/policies/` に昇格させる。

### 自動記録の判定基準

Claude は対話中に以下のいずれかを検出したら、**ユーザー確認なく即座に** feedback を記録する。判定の曖昧さを排除し、記録漏れを防ぐための明示ルール。

1. **明示訂正**: ユーザーが「違う」「修正して」「やり直して」「~ではない」「間違ってる」「そうじゃなくて」等を発した
2. **設計・運用への異議申し立て**: 計画書・rules・動作仕様に対し「この設計はおかしい」「~の方がよい」「~は不要では」「~は重複しているのでは」等の指摘
3. **3 ターン以内の再修正指示**: Claude の出力に対し、3 ターン以内にユーザーから再修正の指示が来た（同テーマの連続修正）
4. **同趣旨の繰り返し**: 同じテーマで同趣旨の指摘が 2 回以上発生した

### 記録フォーマット

各 feedback ファイルは以下の最小構成で記録する。

```yaml
---
date: {YYYY-MM-DD}
topic: {短いトピック名（kebab-case）}
type: {訂正 / 異議 / 再修正 / 繰り返し}
related_tasks: [#NNN, ...]
---

## 指摘内容
{ユーザーの指摘の要約。元の発言を引用してもよい}

## Claude の対応
{当該対話で Claude がどう対応したか}

## 教訓
{次に活かすべき学び。1〜3 文で簡潔に}
```

### 記録の所在

- 個別記録: `evolution/feedback/{YYYY-MM-DD}_{topic}.md`
- 定期集約: `periodic-review` バッチ（`actions/A-periodic-review.bat`）が実行
- 昇格候補: `evolution/patterns/`
- 昇格済み: `evolution/promoted/`

詳細ルールは `.claude/rules/feedback.md` を参照。

---

本 Vault の全体設計は [`_planning/specs/`](_planning/specs/README.md)（Vault Archivist Specification）、project 単位の作業管理は `workspace/projects/<name>/` 配下。詳細運用ルール: `.claude/rules/planning.md`。
