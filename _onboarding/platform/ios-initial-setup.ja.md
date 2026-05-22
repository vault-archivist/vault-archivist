# 引き継ぎ手順: iOS 初回セットアップ

**想定**
- Windows PC（マスター）でVault 構築・OneDrive 同期済みの状態を前提とする
- iOS は**閲覧・軽量入力専用**（バッチ処理・書き込み権限はマスター PC のみ）
- Vault は OneDrive `/Apps/remotely-save/Obsidian-Top/` に存在している前提

**推定所要時間**: 15〜20 分

---

## Step 1: Obsidian iOS をインストール

1. App Store で「**Obsidian**」を検索
2. **Obsidian - Connected Notes**（開発元: Obsidian）をインストール
3. アプリを起動

---

## Step 2: 新規 Vault を作成（ローカル）

Obsidian iOS はデフォルトで iCloud に保存しようとするが、**Remotely Save で OneDrive と同期**するため、ローカルストレージに作成する。

1. ようこそ画面で **「Create new vault」**
2. Vault name: `Obsidian-Top`
3. **「Store in iCloud」を OFF にする**（重要。ローカルに作る）
4. **「Create」** をタップ
5. 空の Vault が開かれる

---

## Step 3: Community Plugins を有効化

1. 左下の **歯車アイコン** → Settings
2. 左メニューの **「Community plugins」**
3. **「Turn on community plugins」** をタップ → **「Turn on」** で確認

---

## Step 4: Remotely Save プラグインを導入

1. Settings → Community plugins → **「Browse」** をタップ
2. 検索窓に `Remotely Save` と入力
3. 結果から **Remotely Save** を選び **「Install」**
4. インストール後 **「Enable」** をタップ
5. Settings 左メニュー下部に **「Remotely Save」** が現れる

---

## Step 5: Remotely Save 設定

### 5-1. 安全設定を先に入れる（Auth 前に必須・v1.7 教訓）

⚠ **Auth より前に以下を設定すること**。Auth 後に設定すると初回同期が Bidirectional で走り、空 Vault がリモートを上書きするリスクがある（v1.7 インシデントと同様の条件）。

**Advanced Settings** まで下にスクロールして:

| 設定項目 | 値 |
|--------|-----|
| **Sync Direction** | **`Incremental Pull And Delete`** |
| **Abort Sync If Modification Above Percentage** | **`100`** |
| **Sync _ Files Or Folders** | **Enable** |
| **Sync Config Dir** | **Enable** |

**Basic Settings** の **「Regex Of Paths To Ignore」** に以下を入力（1行ずつ）:

```
\.DS_Store
\.obsidian/workspace\.json
\.obsidian/workspace-mobile\.json
\.obsidian/app\.json
work/
```

### 5-2. OneDrive 認証

1. Settings → **「Remotely Save」** を開く
2. **「Remote service」** → **「OneDrive (App Folder)」** を選択
   - ⚠ `OneDrive (Full)` は PRO 有料機能 → 選ばない
3. **「Auth」** をタップ → Safari が開く
4. **個人 Microsoft アカウント**（Windows PC と同じアカウント）でサインイン
   - ⚠ 職場アカウントではなく個人アカウントで認証
5. 「許可」をタップ → Obsidian に戻る
   - Safari から自動で戻らない場合は手動で Obsidian アプリに切り替える

### 5-3. OneDrive フォルダ名の確認

1. ブラウザで https://onedrive.live.com を開く
2. ルートに **`Apps` フォルダ**（英字）があることを確認
3. もし **`アプリ`** と表示されている場合:
   - 長押し → **「名前の変更」** → `Apps`（英字）にリネーム
   - ⚠ 日本語ロケールで Microsoft アカウントを使うと発生する既知問題（v1.6 で発見）

### 5-3. 基本設定

Settings → Remotely Save 画面で以下を設定:

| 設定項目 | 値 |
|--------|-----|
| Change The Remote Base Directory | `Obsidian-Top` を入力 → **Confirm をタップ**（必須）|
| Empty File Handling | **Skip** |
| Encryption Password | **空のまま** |

### 5-4. Basic Settings

| 設定項目 | 値 |
|--------|-----|
| Schedule For Auto Run | `every 5 minutes` |
| Run Once On Start Up Automatically | `sync once after 10 seconds of start up` |
| Show Last Successful Sync In Status Bar | **ON** |
| Regex Of Paths To Ignore | 下記 5 行を入力（改行区切り）|

**Regex Of Paths To Ignore の内容**（コピペ用）:

```
\.DS_Store
\.obsidian/workspace\.json
\.obsidian/workspace-mobile\.json
\.obsidian/app\.json
work/
```

### 5-5. Advanced Settings

| 設定項目 | 値 |
|--------|-----|
| **Sync _ Files Or Folders** | **Enable**（`_system/` 同期のため必須）|
| **Sync Config Dir (experimental)** | **Enable**（プラグイン同期のため）|
| Deletion Destination | `system trash (default)` |
| Action For Conflict | `newer version survives (default)` |
| **Abort Sync If Modification Above Percentage** | **`100`**（初回ダウンロードのため一時解除）|
| **Sync Direction (experimental)** | **`Incremental Pull And Delete`**（初回は Pull Only。成功後に変更）|

---

## Step 6: 初回同期（ダウンロード）

1. Obsidian を一度**完全に終了**（ホームボタン or スワイプで閉じる）→ 再起動
2. Vault を再度開く
3. 左サイドバーの **雲アイコン（Remotely Save）** をタップ → 同期実行
4. OneDrive から全ファイルがダウンロードされる（`_system/`、`wiki/`、`raw/` 等）
5. ステータスバーに **「Synced xx files」** が表示されれば成功

**⚠ トラブル: ファイルが同期されない場合（実機確認済み）**

Remotely Save を Disable → Enable し直した際、Sync Direction が **`Push`（アップロード）にリセットされる**場合がある。この状態ではファイルが iOS にダウンロードされない。

対処:
1. Settings → Remotely Save → Sync Direction が `Incremental Pull And Delete` になっているか確認
2. `Push` になっていたら `Incremental Pull And Delete` に変更
3. Advanced Settings → **「Reset local internal cache/databases」** を実行
4. 雲アイコンで再同期

---

## Step 7: 初回成功後の設定戻し（重要）

| 設定項目 | 戻す値 |
|--------|-------|
| Abort Sync If Modification Above Percentage | **`50`**（デフォルトに戻す、保護再有効化）|
| Sync Direction | **`Bidirectional`**（双方向同期に戻す）|

---

## Step 8: 動作確認

1. ファイルツリーに `_system/`、`raw/`、`wiki/` 等が見えることを確認
2. `_planning/specs/01-overview.md` を開いて内容が表示されることを確認
3. `raw/inbox/` フォルダを開いて、新規ノートを 1 件作成してみる
4. 5 分後（または雲アイコンをタップ）→ PC 側 Obsidian にも反映されることを確認

---

## iOS での推奨ゾーン

| ゾーン | 用途 |
|-------|------|
| `raw/inbox/` | アイデア・メモを投入 → PC 側バッチで処理 |
| `workspace/memos/scratch/` | 作業中の一時メモ |
| `wiki/`、`_system/` | **閲覧のみ**（編集はマスター PC で行う）|

---

## 更新履歴

| 日付 | 変更 |
|------|------|
| 2026-04-20 | 初版作成 |
| 2026-04-20 | Step 6 にトラブルシュート追記（Disable→Enable で Sync Direction が Push にリセットされる問題）|
