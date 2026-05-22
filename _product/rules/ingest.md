# ingest.md — inbox 処理・workspace 差分検出ルール

**読み込みタイミング**: inbox 処理バッチ実行時、workspace 差分検出時のみ
**最終更新**: 2026-04-21

---

## 1. inbox 処理フロー（`raw/inbox/` → wiki）

### ステップ
1. `raw/inbox/` 内の未処理ファイルを列挙（`.processed/hashes.txt` で重複排除）
2. 各ファイルに対して機密スキャン（§2）
3. 機密なし → コンテンツ抽出 → アトミック知識化（§3）
4. 処理済みファイルを `raw/archive/{種別}/` に移動
5. `log.md` に処理結果を記録

### 対応ファイル形式

| 形式 | 処理 | 出力先 |
|------|------|--------|
| `.md` / `.txt` | そのまま読み込み | `wiki/atomic/` |
| `.pdf` / `.docx` / `.doc` / `.xlsx` / `.xls` / `.pptx` / `.ppt` | MarkItDown で Markdown 変換 | `wiki/atomic/` |
| `.png` / `.jpg` / `.jpeg` / `.gif` / `.webp` / `.bmp` / `.tiff` / `.tif` | ファイルとして保存（内容抽出なし） | `wiki/assets/YYYY-MM/` |
| 上記以外 | スキップ・ログに記録 | — |

画像の内容テキスト化（OCR / Vision AI）は BL-8 として Backlog に登録済み。

---

## 2. 機密情報スキャン

判定基準は `_product/policies/機密情報ポリシー.md` を参照。

- 正規表現パターンにマッチ → `raw/.quarantine/` に即隔離、`log.md` に通知
- セマンティック基準に該当の疑い → LLM 判定実施
  - 信頼度 ≥0.8 で機密 → 隔離
  - 信頼度 0.5〜0.8 → ユーザー確認待ちとして保留、`log.md` に通知
  - 信頼度 <0.5 → 通常処理続行

---

## 3. アトミック知識化（最小版）

### 出力先
- `wiki/atomic/analysis/` — 分析・考察・調査結果
- `wiki/atomic/decisions/` — 意思決定記録
- `wiki/atomic/insights/` — 気づき・学び

### フロントマター（最小）
```yaml
---
title: {タイトル}
source: {元ファイル名またはURL}
created: {YYYY-MM-DD}
tags: []
confidence: 0.XX
review_status: needs_review
---
```

### 信頼度（confidence）
- 一次情報（自分の体験・実験結果）: 0.8〜1.0
- 二次情報（記事・書籍の要約）: 0.5〜0.8
- 推測・断片情報: 0.5 未満 → `wiki/_unsorted/` に保留

### WikiLink クロスリファレンス（最小版）
- 既存 wiki ページのタイトルと一致するキーワードを検出したら `[[タイトル]]` に変換
- 3語以上の完全一致のみ対象（誤リンク防止）

---

## 4. workspace の Wiki 化（手動方式）

`workspace/` 配下のメモを wiki 化したい場合、ユーザーが手動で `raw/inbox/` にコピーして 1-ingest を実行する。

**対象**: `workspace/memos/` のメモを wiki 化したい場合のみ、ユーザー判断で手動コピー。

**対象外**: `workspace/projects/{project-name}/` は長期編集ゾーン。プロジェクト完了時に手動で `raw/inbox/` 経由で wiki 化する。

**対象外（副次）**: `workspace/files/` はバイナリのため自動 ingest 対象外。

---

## 5. 処理後の記録

`log.md` に以下の形式で追記:
```
{YYYY-MM-DD HH:MM} | ingest | {ファイル名} → {出力先} (confidence: {値})
{YYYY-MM-DD HH:MM} | quarantine | {ファイル名} → raw/.quarantine/ ({理由})
```
