---
title: マスター運用ポリシー（採用者向け）
type: policy
version: 2.0
created: 2026-05-14
updated: 2026-05-14
applies-to: 採用者の Vault 運用
---

# マスター運用ポリシー

本ポリシーは、本ツールを採用してご利用いただく方が、複数のデバイスで Vault を安全に運用するための **「マスター/サブ」概念** とその運用ルールを定めます。

## 1. 用語定義

| 用語 | 意味 |
|---|---|
| **マスター機 (Master Device)** | Vault の **編集・バッチ実行** を担当するデバイス。各自の利用環境で必ず 1 台のみ |
| **サブ機 (Sub Device)** | Vault の **閲覧** のみ可能なデバイス（書き込み・バッチ実行不可） |
| **`_product/`** | ツール本体のフォルダ。アップデートで上書きされるため、直接編集はしない |
| **`_instance/`** | あなたの個別データ（マスター宣言、プラグイン設定、タスク引き継ぎ等）。アップデートで温存される |
| **`workspace/` / `wiki/` / `raw/` / `output/`** | あなたの知識データ。アップデート対象外、完全にあなたの所有物 |

## 2. なぜマスター/サブの仕組みが必要か

本ツールはマルチデバイス対応で、Mac と Windows の両方で同じ Vault を利用できます。ただし、複数のデバイスが同時に Vault を編集すると、変更が衝突して情報が壊れるリスクがあります。

**「マスターは 1 機のみ」原則** を設けることで:

- 編集・バッチ実行は常時 1 台のマスター機が担当
- 他のデバイス（サブ機）は最新の Vault を閲覧するのみ
- 編集箇所の衝突が物理的に発生しない設計

## 3. マスター/サブ切替の仕組み

### 3.1 切替コマンド

各デバイスのターミナル / コマンドプロンプトから:

| シナリオ | macOS | Windows |
|---|---|---|
| このマシンをマスターにする | `switch-to-master.command` をダブルクリック | `switch-to-master.bat` をダブルクリック |
| このマシンをサブにする | `switch-to-sub.command` をダブルクリック | `switch-to-sub.bat` をダブルクリック |

### 3.2 切替時の内部処理

**マスター適用時**:
1. `_instance/master.json` を現在のマシンのホスト名で更新
2. `actions/` フォルダをクリア
3. OS 別のランチャー（Mac: `.command` / Windows: `.bat`）17 本を `actions/` にコピー
4. OS 別の「操作メニュー（マスター版）」を `actions/operations-menu.ja.md` に配置

**サブ適用時**:
1. `actions/` フォルダのランチャーを全削除
2. 「操作メニュー（サブ版）」を `actions/operations-menu.ja.md` に配置（バッチ起動リンクなし）
3. `_instance/master.json` は変更しない（マスター宣言は他機が保持）

## 4. 「マスターは 1 機のみ」原則

### 4.1 原則の核

本ツールの中核原則の一つです。同時に複数機がマスターを名乗ると、`_instance/master.json` が最終書込優先（Last-Write-Wins）で上書きされ、混乱が発生します。

### 4.2 切替時の推奨手順

マスター機を A から B に変更する場合の安全手順:

1. **旧マスター機 A** で `switch-to-sub` を実行（先にサブ化）
2. **旧マスター機 A** の Remotely Save Sync Direction を `Increment-pull only` に変更（書き込みを物理的に止める）
3. **新マスター機 B** で `switch-to-master` を実行
4. **新マスター機 B** の Remotely Save Sync Direction を `Bidirectional` に設定（書き込み権限が必要）

## 5. アップデート手順

### 5.1 新版の入手

公式 GitHub Repository の Releases ページから最新版 zip をダウンロード:
- https://github.com/[user]/[repo]/releases （リポジトリ公開後に正式 URL）

### 5.2 上書き範囲

zip の中身を Vault に展開し、以下のフォルダ・ファイルを **上書き**:

- `_product/`（ツール本体）
- `_onboarding/`（ガイド類）
- `setup-mac.command` / `setup-windows.bat`（セットアップランチャー）
- `switch-to-master.{command,bat}` / `switch-to-sub.{command,bat}`（切替ランチャー）
- ルートの `README.md` / `LICENSE.md` / `DISCLAIMER.md`

### 5.3 触らない（あなたのデータ）

以下のフォルダは **絶対に上書きしない** ようにしてください:

- `_instance/`（あなたのマスター宣言、プラグイン設定、タスク引き継ぎ）
- `workspace/`（あなたの個人プロジェクト、メモ）
- `wiki/`（あなたの知識データ）
- `raw/`（あなたが投入した素材）
- `output/`（あなたが生成した成果物）
- `evolution/`（あなたのフィードバック履歴）

これらは zip に含まれていないので、上書きの心配はありません。万が一の事故防止のため、アップデート前に Vault のバックアップを取ることを推奨します。

## 6. カスタマイズ経路

`_product/` を直接編集すると、次回アップデートで変更が失われます。カスタマイズは以下の **override（上書き優先）フロー** を使ってください:

| カスタマイズ対象 | 編集先 | 優先順位 |
|---|---|---|
| ポリシー（命名規則、機密情報ポリシー等） | `_instance/policies-override/{ファイル名}` | instance → product（先勝ち） |
| モジュール挙動 | `_instance/modules/{module}/overrides/{ファイル名}` | instance → product（先勝ち） |
| プラグイン設定 | `_instance/プラグイン定義書.md`（記入版） | instance のみ |

### 例: 機密情報ポリシーをカスタマイズしたい

1. `_product/policies/機密情報ポリシー.md` の内容をコピー
2. `_instance/policies-override/機密情報ポリシー.md` を作成し貼り付け
3. instance 側で編集（例: 検出パターン追加）
4. アップデート時、`_product/` 側は上書きされても、`_instance/` 側の編集は保持される

## 7. よくある質問

### Q1: マスター機が壊れた / 紛失したらどうする？

サブ機のいずれかでクラウド側 Vault データは無事です（Remotely Save 同期済み）。新しいマシンに本ツールを導入して `switch-to-master` を実行すれば、新マスターとして稼働を引き継げます。

### Q2: マスターが 2 機になってしまった

それぞれのマシンで `_instance/master.json` を確認し、サブにするべき機で `switch-to-sub` を実行してください。最も新しい変更を持つ機をマスターとして残すのが基本です。

### Q3: アップデートしたら自分のカスタマイズが消えた

`_product/` 直接編集してしまっている可能性があります。§6 のカスタマイズ経路を確認し、`_instance/policies-override/` 等へ移行してください。

## 8. 関連ドキュメント

- [`_product/LICENSE.md`](../LICENSE.md) — PolyForm Noncommercial 1.0.0 ライセンス
- [`_product/DISCLAIMER.md`](../DISCLAIMER.md) — 免責事項
- [`_product/policies/security-policy.md`](security-policy.md) — 採用者 Vault 内の機密情報スキャン規約
- [`_product/policies/naming-convention.md`](naming-convention.md) — フォルダ・ファイル命名規約
- [`_onboarding/platform/setup-mac-main.ja.md`](../../_onboarding/platform/setup-mac-main.ja.md) — Mac 詳細セットアップ

## 9. 改訂履歴

| 日付 | バージョン | 変更内容 |
|---|---|---|
| 2026-05-14 | 1.0 | 初版策定（v1.0.0 リリース準備の一環）|
| 2026-05-14 | 2.0 | 採用者向けに全面再構成（製造側情報を `_planning/製造側マスター運用ガイド.md` に分離、専門用語を平易化、よくある質問を追加） |
