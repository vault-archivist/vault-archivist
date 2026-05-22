# Claude Mobile ガイド

**配置**: Vault 内 `_system/`
**対象**: Claude モバイルアプリ経由の利用

---

## 接続方式

モバイルから本 Vault を参照する場合、`claude remote-control` でマスター PC の CLI セッションに接続する（計画書 §注3）。

1. マスター PC（通常は Windows PC）で `claude remote-control` を起動
2. モバイルの Claude アプリ（claude.ai）から同じセッション URL を開く
3. マスター PC の CLI が Vault を読み書きし、結果はモバイル側に表示

## 利用シーン

| シーン | 操作例 |
|-------|-------|
| 出先でサッと確認 | 「明日の打ち合わせに関連する Wiki ページをリストアップ」 |
| 移動中のアイデア保存 | iOS ショートカット経由で `raw/inbox/` または `workspace/memos/scratch/` に投入 |
| 短い質問 | 「前回の同期方式の比較、結論は？」 |

## モバイルで直接 Vault を編集する場合

Obsidian モバイルアプリ（iOS/iPadOS）を併用:
1. Remotely Save + OneDrive で同期設定
2. モバイルの Obsidian で Vault を開く
3. `workspace/memos/scratch/` や `raw/inbox/` に直接書き込み

マスター PC のバッチが次回実行時に差分を取り込む。

## 制約

- モバイル側ではバッチ処理は回らない（マスター PC のみ）
- 大きなファイル（Excel/PPT 等）の構造化抽出はマスター PC 側で行われる
- 長いチャットは Claude Mobile では履歴が切れやすい。重要な対話は F-D5a で `raw/dialogue/` に保存しておく

## 更新履歴

| 日付 | 変更 |
|------|------|
| 2026-04-18 | 初版 |
