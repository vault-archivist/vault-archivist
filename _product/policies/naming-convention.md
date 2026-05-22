# 命名規則 — Vault Archivist

**最終更新**: 2026-05-15

---

## 公開対象ファイルの命名ポリシー（v1.0.0 追加）

### 配置別の命名

| 配置 | 想定読者 | ファイル名 | 言語 |
|---|---|---|---|
| Vault root, `_onboarding/`, `_docs/`, `_product/policies/master-operation-policy.*` | 採用者（人）| 英語名（kebab-case）| 日英 2 ファイル（`*.md` + `*.ja.md`）|
| `_product/rules/*`, `_product/policies/{naming-convention, security-policy, operation-rules}.md` | Claude（AI）| 英語名 | 英語名のみ（内容は日本語可）|
| `_planning/*`, `workspace/*`, `wiki/*`, `raw/*` | vendor 内部 | 日本語名 OK | 自由 |
| 自動生成（`index.md`, `log.md` 等）| システム | 英語固定 | – |

### 公開対象の英語ファイル名 命名規則

- **kebab-case** 推奨（例: `master-operation-policy.md`）
- 小文字統一（拡張子含む）
- 単語間はハイフン（アンダースコアではない）
- 日本語版は `<name>.ja.md` 形式

### bilingual 化の段階的方針

- v1.0.0: 公開対象は完全 bilingual 化（17 ファイル英語名 + 15 ファイル英訳）
- v1.0.1+: 翻訳精度向上、新規ファイル追加時も両言語同時作成

### 例外

- システム予約ファイル名（`index.md`, `log.md`, `master.json` 等）は変更しない
- Wiki / raw / workspace 配下の個人記録は日本語タイトル可（命名規則の既存ルール）

---

## ゾーン別テンプレート

| ゾーン | テンプレート | 例 |
|--------|------------|-----|
| `raw/inbox/` | `{YYYY-MM-DD}_{HH-MM}_{種別}_{タイトル}.md` | `2026-04-21_15-30_clip_AI活用メモ.md` |
| `workspace/memos/daily/` | `{YYYY-MM-DD}_daily.md` | `2026-04-21_daily.md` |
| `workspace/memos/scratch/` | `{YYYY-MM-DD}_{HH-MM}_scratch_{先頭10文字}.md` | `2026-04-21_15-30_scratch_アイデアメモ.md` |
| `workspace/projects/{project-name}/` | 各プロジェクト自由裁量。推奨: `{NN-section}/{topic}-v{X.Y}.md`、frontmatter `version/status/updated` | `workspace/projects/quarterly-review/30-business-plan/overview-v1.0.md` |
| `raw/dialogue/{YYYY-MM}/` | `{YYYY-MM-DD}_{HH-MM}_claude_{題名}.md` | `2026-04-21_15-30_claude_AI設計相談.md` |
| `wiki/atomic/analysis/` | `{YYYY-MM-DD}_{タイトル}.md` | `2026-04-21_競合他社比較.md` |
| `wiki/atomic/decisions/` | `{YYYY-MM-DD}_{決定内容}.md` | `2026-04-21_フレームワーク選定.md` |
| `wiki/atomic/insights/` | `{タイトル}.md` | `ゾーンオブジェネラス思考法.md` |
| `wiki/systemic/{ドメイン}/` | `{NN}_{章名}.md` | `01_概論.md` |
| `output/{YYYY-MM}/` | `{YYYY-MM-DD}_{成果物名}_v{バージョン}.{拡張子}` | `2026-04-21_提案書_v1.pdf` |
| `evolution/feedback/` | `{YYYY-MM-DD}_{topic}.md` | `2026-04-21_inbox-残留バグ修正.md` |
| `evolution/patterns/` | `{pattern_id}.md`（kebab-case ASCII）+ 集計版 `{YYYY-MM}_候補.md` | `inbox-residual-bug.md`, `2026-05_候補.md` |
| `evolution/reviews/{YYYY-MM}/` | 月次レビュー成果物（固定名 2 ファイル + JSON サイドカー） | `summary.md`, `details.md`, `.auto-review-state.json` |
| `evolution/reviews/{YYYY-MM}/rules-proposals/` | rules 昇格提案 1 ファイル/提案 | `inbox-residual-bug.md` |
| `evolution/promoted/` | 昇格済みパターンの履歴 | `{pattern_id}.md` |

**evolution/reviews/{YYYY-MM}/ の構造（2026-05-11 確定、外販対応のため英語固定）**:
- `summary.md` — ユーザー確認用サマリ（focus / user_review_required / 実行結果 / ファイル索引）
- `details.md` — 証跡（auto-review 全件 / needs_review 全件 / lint / git log·status）
- `.auto-review-state.json` — auto-review-needs-review.ps1 が出力する JSON サイドカー。periodic-review.ps1 が読み込んで summary/details にマージ
- `rules-proposals/` — rules 昇格提案ディレクトリ（提案がある月のみ）

---

## 種別コード（inbox 用）

| 種別コード | 意味 | 例 |
|-----------|------|-----|
| `clip` | クリップボードから保存 | `_clip_` |
| `file` | ファイル直接投入 | `_file_` |
| `web` | Web Clipper から | `_web_` |
| `ios` | iOS ショートカットから | `_ios_` |
| `voice` | 音声入力から | `_voice_` |
| `diff` | workspace 差分検出 | `_diff_` |
| `mail` | メール由来 | `_mail_` |

---

## 必須ルール

- **スペースは `_` に統一**（ファイル名中のスペース禁止）
- **禁止文字**: `/` `:` `\` `*` `?` `<` `>` `|`
- **日本語使用 OK**（可読性優先）
- **タイトルは 40 文字で切る**
- **システム予約フォルダ名**（`raw/` `wiki/` `_product/` `_instance/` `_planning/` `_onboarding/` `evolution/` 等）は英語固定
- **大文字小文字**: ファイル名は小文字統一（拡張子含む）。ただし YYYY-MM-DD の数字部分はそのまま

---

## バージョン管理ルール（output 用）

- 初版: `v1`
- 改訂: `v2`, `v3`, ... （マイナー改訂は `v1.1`, `v1.2`）
- `supersedes` フィールドに旧バージョンのファイル名を記載（output-manage.ps1 が自動設定）

---

## 特殊ファイル（変更禁止）

以下はシステム管理ファイルのため、ファイル名・パスを変更しないこと:

| ファイル | 用途 |
|--------|------|
| `log.md` | 全処理ログ（Vault ルート）|
| `index.md` | Wiki カタログ（Vault ルート）|
| `raw/.processed/hashes.txt` | 重複排除ハッシュ |
| `_instance/master.json` | マスターデバイス管理 |
| `wiki/atomic/_dashboard.md` | Dataview ダッシュボード |
| `output/index.md` | Output Dataview 一覧 |
