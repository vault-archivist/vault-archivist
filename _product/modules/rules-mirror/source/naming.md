# naming.md — ファイル命名規則ルール

**読み込みタイミング**: ファイル生成・移動・命名が必要なとき
**最終更新**: 2026-04-20

---

命名規則の詳細定義は `_product/policies/命名規則.md` を参照すること。

本ファイルはその要約と、AI が命名時に守るべき原則をまとめる。

---

## ゾーン別テンプレート（要約）

| ゾーン | テンプレート |
|--------|------------|
| `raw/inbox/` | `{YYYY-MM-DD}_{HH-MM}_{種別}_{タイトル}.md` |
| `workspace/memos/daily/` | `{YYYY-MM-DD}_daily.md` |
| `workspace/memos/scratch/` | `{YYYY-MM-DD}_{HH-MM}_scratch_{先頭10文字}.md` |
| `workspace/projects/{project-name}/` | 各プロジェクト自由裁量。推奨: `{NN-section}/{topic}-v{X.Y}.md` + frontmatter `version/status/updated` |
| `raw/dialogue/{YYYY-MM}/` | `{YYYY-MM-DD}_{HH-MM}_claude_{題名}.md` |
| `wiki/atomic/analysis/` | `{YYYY-MM-DD}_{タイトル}.md` |
| `wiki/atomic/decisions/` | `{YYYY-MM-DD}_{決定内容}.md` |
| `wiki/atomic/insights/` | `{タイトル}.md` |
| `wiki/systemic/{ドメイン}/` | `{NN}_{章名}.md` |
| `output/{YYYY-MM}/` | `{YYYY-MM-DD}_{成果物名}_v{バージョン}.{拡張子}` |
| `evolution/feedback/` | `{YYYY-MM-DD}_{topic}.md` |

---

## 命名時の必須ルール

- スペースは `_` に統一
- `/` `:` `\` `*` `?` `<` `>` `|` は使わない
- 日本語使用 OK（可読性優先）
- タイトルは 40 文字で切る
- システム予約フォルダ名（`raw/` `wiki/` `_system/` 等）は英語固定
