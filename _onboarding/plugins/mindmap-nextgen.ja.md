# Vault Archivist — Mindmap Nextgen セットアップ手順

**用途**: 推奨プラグイン Mindmap Nextgen の導入と初期設定

> Mindmap Nextgen は既存ノート（特に `_MOC.md` 等の階層構造）を Markmap ベースのマインドマップとして可視化します。Vault Archivist の体系的知識ヴォルトを俯瞰する用途に有効です。
**対象**: ユーザー（wiki 構造をマインドマップで可視化したい場合）
**作成**: 2026-05-09

---

## 用途

Mindmap Nextgen は既存 wiki ノート（特に `wiki/systemic/{ドメイン}/_MOC.md` などの階層構造を持つノート）を Markmap ベースのマインドマップとして可視化するプラグイン。読む用途専用で、編集は元の Markdown ファイルで行う。Vault 全体構造の俯瞰、`_MOC.md` の階層レビュー、daily note の振り返り構造把握等に利用する。

## 前提

- 本 Vault が動作している（core モジュールが導入済み）
- 階層構造を表現する Markdown ノート（`#` `##` などの見出し階層）が存在する

## 手順

1. Obsidian Settings → Community plugins → Browse
2. 検索窓に `Mindmap Nextgen` と入力
3. 作者 `James Tindal` の **Mindmap Nextgen** をクリック
4. Install → Enable
5. 設定画面に戻り、左サイドバーの「Mindmap Nextgen」項目を開いて初期設定値を確認

## 主要設定値

デフォルト値で運用可。カスタム変更時は `_instance/プラグイン定義書.md` §9 を更新する。

| 項目 | デフォルト | 補足 |
|---|---|---|
| Color freeze level | 自動 | ブランチ毎の色付け深度 |
| Coloring | branch ベース | ブランチ別色分け |
| Default split direction | Horizontal | マインドマップを開く際の分割方向 |
| Initial expand level | 全展開 | 初期表示時に展開する階層数 |
| Use theme font | ON | Obsidian テーマフォントを継承 |
| Line thickness | 標準 | ブランチ線の太さ |
| Animation duration | 標準 | 展開・折りたたみアニメ |
| Toolbar visible by default | ON | マインドマップ上部のツールバー表示 |

## コマンドとホットキー

コマンドパレット（`Ctrl+P`）から呼び出し:

| コマンド | 動作 |
|---|---|
| `Mindmap: Open as mindmap (pinned)` | 固定マインドマップ表示（元ノート編集中も内容固定）|
| `Mindmap: Open as mindmap (unpinned)` | フォーカス追従モード（アクティブノートに連動）|

ホットキー割当はデフォルトでは未設定。必要に応じて Settings → Hotkeys から割当（例: `Ctrl+Shift+M`）。

## 推奨ユースケース

1. `wiki/systemic/{ドメイン}/_MOC.md` の階層可視化
2. `workspace/projects/{project-name}/00-index.md` のプロジェクト構造把握
3. daily note の階層レビュー（見出し構造を俯瞰）

## デバイス間の同期挙動

| デバイス | 動作 |
|---|---|
| Win | プラグイン本体 (`.obsidian/plugins/obsidian-mindmap-nextgen/`) を Remotely Save で同期、設定も同期される |
| Mac | 同上 |
| iOS | 未検証（Markmap は Web 技術ベースのため動作する可能性が高いが、本 Vault では動作確認対象外。Backlog 候補）|

`community-plugins.json` の有効化エントリも同期されるため、両デバイスで Enable 状態を保つこと（`_instance/プラグイン定義書.md` 共通運用規約「有効化状態の維持」参照）。

## 参照

- 計画書: `_planning/specs/05-operations.md` §5.6 推奨プラグイン
- プラグイン台帳: `_instance/プラグイン定義書.md` §9 Mindmap Nextgen
