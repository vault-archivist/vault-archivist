# 引き継ぎ手順: Windows 初回セットアップ

**想定**
- Mac 側で Vault 構造と初期ファイルは作成済み（自動化部分は完了）
- Mac 側で Remotely Save プラグインを導入し、**個人 OneDrive に初回アップロード済み** の状態を前提とする
- Windows PC を **正式マスター** として本格運用開始
- 本手順書は Windows で作業する際、上から順に実行すれば初回セットアップが完了するよう構成
- **PowerShell でコマンド化できる箇所は全てコマンド化**（手入力ミス防止）。GUI 操作が残る箇所は具体的な押下順を記載

**推定所要時間**: 45〜60 分（各種インストール時間含む）

**正式パス（v1.4 で確定、App Folder 版）**
- Vault 実体: `C:\Users\{username}\Obsidian-Top\`
- OneDrive 同期先: **個人 OneDrive** の **`/Apps/remotely-save/Obsidian-Top/`**（`C:\Users\{username}\OneDrive\Apps\remotely-save\Obsidian-Top\` にローカル同期される）
- Remotely Save モード: **OneDrive (App Folder)**（無料版で利用可能、Full は PRO 有料機能）

**PowerShell の起動方法（本手順書全般）**
- スタートメニュー → `PowerShell` 検索 → **右クリック → 管理者として実行**
- または Windows Terminal の PowerShell タブを管理者権限で開く
- `winget` は Windows 10/11 標準搭載（未導入の場合は Microsoft Store から `App Installer` を更新）

---

## Step 0: Mac 側で事前に済ませておくこと（前提）

本手順書を Windows で実行する前に、Mac 側で以下が完了している必要がある:

1. Mac 側 Obsidian を起動し、`~/Obsidian-Top/` を Vault として開く
2. Settings → Community plugins → Remotely Save を Install + Enable
3. Remotely Save の Settings:
   - Remote service: **OneDrive (App Folder)**（無料版、Full は PRO 有料のため採用せず）
   - Auth ボタンで **個人 Microsoft アカウント** で OAuth 認証（業務アカウントではない個人用）
   - Remote base folder: `Obsidian-Top`（App Folder 配下への相対パス）
   - Empty files: **skip**（OneDrive API 制約対応）
4. **【日本語ロケール必須対応、v1.6 追加】** 初回 OAuth 直後、OneDrive Web（https://onedrive.live.com）でルートを開き、`アプリ` フォルダがある場合は **右クリック → 名前の変更 → `Apps`（英字）** にリネームする。個人 Microsoft アカウントが日本語設定だと OneDrive API が `/drive/root:/アプリ/remotely-save/` を返し、Remotely Save が英字プレフィックス `/Apps/` を前提にしているため同期エラー（`no idea how to deal with it without known prefix`）が発生する。リネーム後、Obsidian を再起動し Remote Base Directory を `Obsidian-Top` に再設定（Confirm 必須）
5. 初回同期を実行 → Vault 全内容が個人 OneDrive **`/Apps/remotely-save/Obsidian-Top/`** にアップロードされる
6. OneDrive Web で `/Apps/remotely-save/Obsidian-Top/` が見えることを確認
   - 稀に `/Application/Graph` として作成される場合あり → その時は `/Application/remotely-save` にリネーム
7. 同期成功後、Abort Sync If Modification Above Percentage を `50 (default)` に戻す（保護再有効化）

以降、Windows 側で以下を実行する。

---

## Step 1: 必須アプリのインストール（PowerShell 一括コマンド）

PowerShell（管理者権限）を起動し、以下を**順番に実行**。

### 1-1. Obsidian / Claude Desktop / Node.js / Git / AutoHotkey を winget で導入

```powershell
winget install --id Obsidian.Obsidian --accept-source-agreements --accept-package-agreements
winget install --id Anthropic.Claude --accept-source-agreements --accept-package-agreements
winget install --id OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
winget install --id Git.Git --accept-source-agreements --accept-package-agreements
winget install --id AutoHotkey.AutoHotkey --accept-source-agreements --accept-package-agreements
```

→ AutoHotkey は Ctrl+Alt+I のクリップボード保存ホットキー（Step 5-B）に使用する。

### 1-2. PATH 再読込（新しい PowerShell 窓を開かなくても npm を使えるように）

```powershell
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
```

### 1-3. Node.js と npm の動作確認

```powershell
node --version
npm --version
```

→ それぞれバージョン番号が表示されれば OK。

### 1-4. Claude Code（CLI）導入とログイン

```powershell
npm install -g @anthropic-ai/claude-code
claude --version
claude login
```

`claude login` はブラウザが開いて Anthropic アカウントで認証する。完了したら PowerShell に戻る。

### 1-5. フォールバック（winget で失敗した場合）

`winget install` で個別に失敗したアプリがあれば、以下 URL からダウンロード・インストール:

| アプリ | ダウンロード URL |
|---|---|
| Obsidian | https://obsidian.md |
| Claude Desktop | https://claude.ai/download |
| Node.js LTS | https://nodejs.org |
| Git for Windows | https://git-scm.com/download/win |

---

## Step 2: 空の Vault ディレクトリを作成

```powershell
New-Item -ItemType Directory -Path "$env:USERPROFILE\Obsidian-Top" -Force
```

→ `C:\Users\{username}\Obsidian-Top\` が空のフォルダとして作成される。中身は Step 3 で Remotely Save 経由でダウンロードされる。

---

## Step 3: Obsidian で空 Vault を開き、Remotely Save 経由で初回同期

### 3-1. Obsidian 起動と Vault 指定

1. スタートメニューから Obsidian を起動
2. ようこそ画面で **「Open folder as vault」**
3. `C:\Users\{username}\Obsidian-Top\` を指定して **Open**
4. 空の Vault として開かれる（ファイルツリーに何もない状態）
5. **「Trust author and enable plugins」**ダイアログが出たら OK

### 3-2. Remotely Save プラグインを導入

1. 左下の **歯車アイコン** → Settings
2. 左メニュー **「Community plugins」**
3. **「Turn on community plugins」** をクリック → **「Turn on」** で確認
4. **「Browse」** ボタンをクリック
5. 検索窓に `Remotely Save` と入力
6. 結果から Remotely Save を選び **「Install」**
7. インストール後 **「Enable」** をクリック
8. Settings 画面に戻る（左メニュー下部に **「Remotely Save」** が現れる）

⚠ **重要: 3-3a-2〜3-3d の全設定を完了してから 3-3e の初回同期を実行すること。** Auth 後に設定が中途半端な状態で同期すると Bidirectional + 空 Vault の組み合わせでリモートを上書きするリスクがある（v1.7 インシデントと同種の条件）。

### 3-3a. OneDrive (App Folder) への OAuth 認証

1. Settings 左メニューから **「Remotely Save」** を開く
2. **「Remote service」** ドロップダウン → **「OneDrive (App Folder)」** を選択（⚠ `OneDrive (Full)` は PRO 有料機能、選ばない）
3. **「Auth」** ボタンをクリック → ブラウザが開く
4. **個人 Microsoft アカウント**でサインイン（Mac で使ったのと同じアカウント）
   - ⚠ 業務アカウントが使われないよう注意。**シークレット/InPrivate ウィンドウ推奨**
   - 各デバイスで個別に OAuth 認証する（refresh token の転送不要）
5. 「許可」クリック → ブラウザに成功メッセージ表示 → Obsidian に戻る

### 3-3a-2. OneDrive フォルダ名の確認（v1.6 追加、重要）

1. ブラウザで https://onedrive.live.com を開く（同じ個人アカウントでサインイン）
2. ルート階層に **`Apps` フォルダ**が存在することを確認（Mac 側でリネーム済みのはず）
3. もし **`アプリ`** として日本語表示されている場合（Windows 側 Microsoft アカウント言語設定に引きずられた場合）:
   - `アプリ` を右クリック → **名前の変更** → `Apps`（英字）にリネーム
4. `Apps/remotely-save/Obsidian-Top/` 配下に Mac 側でアップロードしたファイル一式が見えることを確認（ファイル数 20+ 想定）

本工程を飛ばすと Windows 側の初回同期が「no idea how to deal with it without known prefix」エラーで失敗する。

### 3-3b. 上部セクション設定

Settings → Remotely Save 画面の上部で以下を設定:

| 設定項目（実画面の表示名）| 値 |
|--------|-----|
| Change The Remote Base Directory (experimental) | `Obsidian-Top` を入力 → **Confirm ボタンをクリック**（必須、これを忘れると反映されない）|
| Empty File Handling | **Skip** を選択 |
| Encryption Password | **空のまま** |

### 3-3c. Basic Settings

下にスクロールし **Basic Settings** セクションで:

| 設定項目 | 値 |
|--------|-----|
| Schedule For Auto Run | `every 5 minutes` |
| Run Once On Start Up Automatically | `sync once after 10 seconds of start up` |
| Sync On Save (experimental) | `Disable (default)` |
| Skip Large Files | `(not set)` |
| Show Last Successful Sync In Status Bar | **ON**（トグル有効化）|
| Regex Of Paths To Ignore | 下記 5 行を入力（改行区切り）|
| Regex Of Paths To Allow | 空 |

**Regex Of Paths To Ignore の内容**（コピペ用）:

```
\.DS_Store
\.obsidian/workspace\.json
\.obsidian/workspace-mobile\.json
\.obsidian/app\.json
work/
```

### 3-3d. Advanced Settings（**v1.7 安全策重要**）

さらに下にスクロールし **Advanced Settings** セクションで:

| 設定項目 | 値 |
|--------|-----|
| Concurrency | `5 (default)` |
| **Sync _ Files Or Folders** | **Enable**（必須、`_system/` 同期のため）|
| **Sync Config Dir (experimental)** | **Enable**（`.obsidian/plugins/` 同期のため）|
| Sync Bookmarks (experimental) | `Disable` |
| Deletion Destination | `system trash (default)` |
| Action For Conflict | `newer version survives (default)` |
| **Abort Sync If Modification Above Percentage** | **`100`**（初回ダウンロードのため一時解除）|
| **Sync Direction (experimental)** | **`Incremental Pull And Delete`**（v1.7 安全策、Remote → Local 一方向）|

**v1.7 安全策の理由**: Bidirectional のまま空 Vault で同期すると、稀に Local の空状態が Remote に反映されて Mac 側を破壊するリスクがある（Mac 側で v1.7 に同種のインシデントが発生）。初回成功後に Bidirectional に戻す（Step 3-3f）。

### 3-3e. 初回同期実行

1. Obsidian を一度**完全に終了** → 再起動（Sync Config Dir Enable 後の推奨手順）
2. Vault を再度開く
3. 左サイドバーの **Remotely Save アイコン（雲マーク）** をクリック → **初回ダウンロード実行**
4. OneDrive `/Apps/remotely-save/Obsidian-Top/` から Mac で作った全ファイルが Windows にダウンロードされる（`_system/`、`.obsidian/plugins/`、`_planning/archive/作業計画書/作業計画書_v0.7.{md,pdf}` 等すべて含む）
5. 画面下のステータスバーで **「Synced xx files」**完了メッセージを確認

### 3-3f. 初回成功後の**必須戻し作業**（v1.7 恒久ルール）

Settings → Remotely Save → **Advanced Settings** に戻り、以下を**必ず戻す**:

| 設定項目 | 戻す値 |
|--------|-----|
| **Sync Direction (experimental)** | **`Bidirectional (default)`** |
| **Abort Sync If Modification Above Percentage** | **`50 (default)`** |

→ 戻し忘れると次の事故の原因になる（v1.7 インシデントの一因）。

### 3-4. 同期完了確認

エクスプローラで `C:\Users\{username}\Obsidian-Top\` を開き、以下が存在することを確認（計画書 §4.3.1 準拠）:

- `CLAUDE.md`、`index.md`、`log.md`
- `_system/`（内部に `archive/`、`feedback/`、`prompts/`、`作業計画書.md`、`master.json` 等）
- `.claude/`（`rules/` 配下 4 ファイル）
- `.obsidian/`（`plugins/` 配下に Remotely Save 等）
- `workspace/`（`memos/{daily,scratch}`、`files/`）
- `raw/`（`inbox/`、`dialogue/`、`archive/{email,web,meetings,files,voice,misc}`）
- `wiki/`（`atomic/{analysis,decisions,insights}`、`systemic/`、`_unsorted/`）
- `output/`、`templates/`（6 ファイル）、`scripts/os/{win,mac}/`
- `work/`（空、バッチ中間用）
- `setup-windows.bat`、`setup-mac.command`

Obsidian のサイドバーでもファイルツリーが表示されるはず。

PowerShell で一括確認:

```powershell
Get-ChildItem -Path "$env:USERPROFILE\Obsidian-Top" -Force | Format-Table Name, Mode, Length
Get-ChildItem -Path "$env:USERPROFILE\Obsidian-Top\_system" -Force | Format-Table Name
Get-ChildItem -Path "$env:USERPROFILE\Obsidian-Top\templates" | Format-Table Name
```

---

## Step 4: setup スクリプトの実行（Windows を正式マスターに確定）

### 4-1. バッチファイルをダブルクリック

エクスプローラで `C:\Users\{username}\Obsidian-Top\setup-windows.bat` をダブルクリック。

### 4-2. または PowerShell で直接実行

```powershell
cd $env:USERPROFILE\Obsidian-Top
powershell -ExecutionPolicy Bypass -File .\_product\scripts\setup-new-device.ps1
```

⚠ **エンコーディングエラーが発生した場合（v1.9 発見）**: Mac 側で作成した .ps1 ファイルに日本語コメントが含まれると `powershell -File` 実行時にエンコーディングエラーが出る場合がある。対処法:

```powershell
# 方式A: UTF-8 BOM 付きで再保存してから実行
$content = Get-Content "$env:USERPROFILE\Obsidian-Top\_product\scripts\setup-new-device.ps1" -Raw
Set-Content -Path "$env:TEMP\setup-new-device-utf8.ps1" -Value $content -Encoding UTF8
powershell -ExecutionPolicy Bypass -File "$env:TEMP\setup-new-device-utf8.ps1"
```

方式 A でも失敗する場合は、Claude Code にセッション内で直接 master.json を更新させることで代替できる。

### 4-3. 完了確認

以下が実行される:
- フォルダ構造の確認（既存を維持）
- `_instance/master.json` の更新（Windows を **正式マスター** に記録）
- 残りの手動ステップを案内

`_instance/master.json` の確認:

```powershell
Get-Content "$env:USERPROFILE\Obsidian-Top\_instance\master.json" | ConvertFrom-Json | Select-Object -ExpandProperty current_master
```

→ `hostname` と `os: "Windows"` が表示されれば OK。

---

## Step 5: Obsidian プラグイン導入（基本セット）

Obsidian → Settings → Community plugins → Browse で以下を**順番に Install + Enable**:

| プラグイン | 用途 |
|----------|------|
| Remotely Save | 同期（Step 3 で導入済み、確認のみ）|
| Templater | ファイル自動テンプレート展開（F-B2a）|
| Dataview | 動的テーブル（Output 状態一覧等）|
| Git | ローカル Git 連携（マスター PC のみ）⚠ Community plugins での正式名称は「Git」（「Obsidian Git」では検索でヒットしない）|
| Custom File Explorer sorting | ファイルツリーの表示順序をカスタマイズ（_sort.md で定義）|

全て有効化後、**Obsidian を再起動**。

### Custom File Explorer sorting の設定

プラグイン有効化後、ファイルツリーの表示順序を設定する:

1. Settings → Custom File Explorer sorting → **「sorting spec file name」** 欄に `_sort.md` を入力
2. ファイルツリー上部のソートアイコンをクリックして **Custom sorting をON** にする

**Vault ルートの _sort.md**（すでに存在、Remotely Save で同期済み）:
```
---
sorting-spec: |
  workspace
  raw
  wiki
  output
  _system
  .claude
  scripts
  templates
  work
  < a-z
---
```

**raw/ フォルダ内の _sort.md**（すでに存在、Remotely Save で同期済み）:
```
---
sorting-spec: |
  inbox
  dialogue
  archive
  .quarantine
---
```

⚠ インストール時にファイルが Remotely Save で同期されていれば設定は自動反映される。

### Templater の設定

1. Settings → Templater
2. **Template folder location** → `templates` と入力
3. **Trigger Templater on new file creation** → **ON**（トグル有効）

**注意**: 現行の `_product/templates/*.md` は Obsidian コア Templates 記法で書かれている。Templater 記法への書き換えは §9.3 BL-8 として Backlog 登録済み。

---

## Step 5-B: Ctrl+Alt+I ホットキー設定（クリップボード → Inbox 保存）

テキストをコピーして Ctrl+Alt+I を押すだけで `raw/inbox/` に保存できるホットキーを設定する。

> **PowerShell の権限について**
> - 5-B-1（スタートアップ登録）と 5-B-2（今すぐ有効化）は **管理者権限不要**。
> - スタートアップフォルダはユーザー個人フォルダのため、通常の PowerShell で実行できる。
> - PowerShell を「管理者として実行」**しない**こと（管理者で実行すると別ユーザーのスタートアップに登録され、ログイン後に自動起動されない場合がある）。

**通常の PowerShell の起動方法**:
- スタートメニュー → `PowerShell` 検索 → **そのままクリック**（右クリック → 管理者として実行は使わない）

### 5-B-1. AHK スクリプトをスタートアップに登録（**通常の PowerShell** で実行）

PC 起動時に自動でホットキーが有効になるよう、スタートアップフォルダにショートカットを作成する。

```powershell
# スタートアップフォルダのパスを確認
$startupDir = [Environment]::GetFolderPath("Startup")
Write-Host "Startup フォルダ: $startupDir"

# inbox-hotkey.ahk へのショートカットを作成
$ahkScript = "$env:USERPROFILE\Obsidian-Top\_product\scripts\inbox-hotkey.ahk"
$shortcutPath = Join-Path $startupDir "inbox-hotkey.lnk"

$wsh = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut($shortcutPath)
$shortcut.TargetPath = $ahkScript
$shortcut.WorkingDirectory = Split-Path $ahkScript
$shortcut.Save()

Write-Host "ショートカット作成完了: $shortcutPath"
```

→ `Startup フォルダ: C:\Users\{username}\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup` と表示され、`ショートカット作成完了:` が出れば成功。

### 5-B-2. 今すぐ有効化（再起動しなくても使えるようにする）（**通常の PowerShell** で実行）

```powershell
$ahkScript = "$env:USERPROFILE\Obsidian-Top\_product\scripts\inbox-hotkey.ahk"
Start-Process $ahkScript
Write-Host "AutoHotkey 起動完了"
```

→ タスクバー右下のシステムトレイ（通知領域）に緑の **H** アイコンが表示されれば正常起動。
→ アイコンが見えない場合は「^ （隠れているインジケーターを表示）」をクリックして確認。

### 5-B-3. 動作テスト

1. メモ帳などで適当な文字を入力し、全選択（Ctrl+A）→ コピー（Ctrl+C）
2. **Ctrl+Alt+I** を押す
3. 「Saved: raw/inbox/2026-...\_clip\_....md」のポップアップが表示されれば成功
4. `raw/inbox/` に .md ファイルが作成されていることを確認:

```powershell
Get-ChildItem "$env:USERPROFILE\Obsidian-Top\raw\inbox" | Sort-Object LastWriteTime -Descending | Select-Object -First 3
```

### 5-B-4. 既存の inbox-hotkey.ahk が見つからない場合

Remotely Save 同期で `_product/scripts/inbox-hotkey.ahk` が存在するはずだが、ない場合は Claude Code で再生成する:

```powershell
cd $env:USERPROFILE\Obsidian-Top
claude
```

Claude に「inbox-hotkey.ahk を再生成して」と依頼する。

---

## Step 5-C: 右クリック「送る」に Inbox を登録

ファイルを右クリック → 送る → Obsidian Inbox で `raw/inbox/` に直接送れるようにする。

> **PowerShell の権限**: **管理者権限不要**。`送る` フォルダはユーザー個人フォルダのため、通常の PowerShell で実行できる。

### 5-C-1. 「送る」メニューに登録（**通常の PowerShell** で実行）

```powershell
$sendTo = [Environment]::GetFolderPath("SendTo")
$inboxPath = "$env:USERPROFILE\Obsidian-Top\raw\inbox"

$wsh = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut("$sendTo\Obsidian Inbox.lnk")
$shortcut.TargetPath = $inboxPath
$shortcut.Save()

Write-Host "登録完了: $sendTo\Obsidian Inbox.lnk"
```

→ `登録完了: C:\Users\{username}\AppData\Roaming\Microsoft\Windows\SendTo\Obsidian Inbox.lnk` と表示されれば成功。

### 5-C-2. 動作テスト

1. 任意のファイルを右クリック
2. **「送る」** をクリック
3. 一覧に **「Obsidian Inbox」** が表示されることを確認
4. クリックして `raw/inbox/` にファイルがコピーされることを確認:

```powershell
Get-ChildItem "$env:USERPROFILE\Obsidian-Top\raw\inbox" | Sort-Object LastWriteTime -Descending | Select-Object -First 3
```

### 5-C-3. その他の Inbox へのファイル投入方法

| 方法 | 手順 |
|------|------|
| 右クリック → 送る | 右クリック → 送る → **Obsidian Inbox** |
| D&D | エクスプローラーで `raw\inbox\` フォルダを開き、ファイルをドラッグ&ドロップ |
| アドレスバー | エクスプローラーのアドレスバーに `%USERPROFILE%\Obsidian-Top\raw\inbox` を入力してEnter |
| クリップボード | テキストをコピーして **Ctrl+Alt+I**（Step 5-B）|

> **注意**: 現在 ingest-batch.ps1 が自動処理できるのは `.md` / `.txt` のみ。PDF・Excel・画像は inbox に置けるが自動処理はスキップされる（将来対応予定）。

---

## Step 6 (Optional / Advanced): Claude Desktop の MCP 設定（PowerShell で一括作成）

> **このステップは Cowork / Chat 機能から Vault に書き込みたい場合のみ実施してください**。
>
> - **Claude Code CLI** 利用者: 不要（CLI が内蔵 Read/Write で Vault を直接操作）
> - **Claudian (Obsidian プラグイン)** 利用者: 不要（プラグインが Obsidian 内で動作）
> - **Claude Desktop の Cowork / Chat** から「これ保存」「memo に残して」等で Vault 自動書込したい: **本ステップ実施**
> - **Claude Desktop は read-only でコピペ運用で OK**: 本ステップ不要
>
> MCP 未設定の場合、Claude Desktop Chat / Cowork は出力をテキストで返すのみで、ユーザーがコピペして Vault に保存する形になります。

以下を PowerShell にそのまま貼り付けて実行。`{username}` の置換も自動化されている:

```powershell
$claudeConfigDir = Join-Path $env:APPDATA "Claude"
New-Item -ItemType Directory -Path $claudeConfigDir -Force | Out-Null

$vaultPath = (Join-Path $env:USERPROFILE "Obsidian-Top").Replace("\", "\\")

$mcpConfig = @"
{
  "mcpServers": {
    "obsidian-wiki": {
      "command": "npx",
      "args": [
        "-y",
        "@modelcontextprotocol/server-filesystem",
        "$vaultPath"
      ]
    }
  }
}
"@

$configPath = Join-Path $claudeConfigDir "claude_desktop_config.json"
Set-Content -Path $configPath -Value $mcpConfig -Encoding UTF8
Write-Host "Created: $configPath"
Get-Content $configPath
```

### 既存の MCP 設定がある場合

上のスクリプトは既存 `claude_desktop_config.json` を上書きする。他の MCP サーバーが既に設定されている場合は、事前にバックアップを取り、手動で `mcpServers` オブジェクトに `obsidian-wiki` エントリを追記する:

```powershell
# バックアップ
Copy-Item "$env:APPDATA\Claude\claude_desktop_config.json" "$env:APPDATA\Claude\claude_desktop_config.backup.json"
# 既存設定を表示（手動マージ用）
Get-Content "$env:APPDATA\Claude\claude_desktop_config.json"
```

### Claude Desktop 再起動

設定後、**Claude Desktop を完全終了 → 再起動**。タスクトレイからも終了すること。

### ⚠ Windows 版の設定パス注意（v1.9 発見）

Claude Desktop の MSIX 版（Microsoft Store 経由インストール）は設定パスが通常と異なる:

| インストール方法 | 設定ファイルのパス |
|---------------|----------------|
| 通常版（.exe） | `%APPDATA%\Claude\claude_desktop_config.json` |
| **MSIX 版（Store）** | `%LOCALAPPDATA%\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Roaming\Claude\claude_desktop_config.json` |

インストール方法が不明な場合は両方のパスを確認すること。

---

## Step 6-Mac: Mac での Claude Desktop MCP 設定（サブデバイス用）

**Mac は閲覧・入力用のサブデバイス**。Windows と同様に Claude Desktop MCP を設定することで、Mac からも Vault を参照できる。

### Mac の設定パス

| 項目 | パス |
|------|------|
| Claude Desktop 設定 | `~/Library/Application Support/Claude/claude_desktop_config.json` |
| Vault パス | `~/Obsidian-Top/` |

### Mac ターミナルで実行

```bash
# 設定ディレクトリ作成（存在しない場合）
mkdir -p ~/Library/Application\ Support/Claude

# 既存設定を確認
cat ~/Library/Application\ Support/Claude/claude_desktop_config.json 2>/dev/null || echo "ファイルなし"
```

**npx のパス確認（必須）**

```bash
which npx
```

Homebrew 版の場合 `/opt/homebrew/bin/npx`、nvm 版の場合 `~/.nvm/versions/node/.../bin/npx` 等が返る。以降のコマンドでは `<NPX_PATH>` をこのフルパスに置き換える。

**既存設定がない場合**: 新規作成

```bash
cat > ~/Library/Application\ Support/Claude/claude_desktop_config.json << 'EOF'
{
  "mcpServers": {
    "obsidian-wiki": {
      "command": "<NPX_PATH>",
      "args": ["-y", "@modelcontextprotocol/server-filesystem", "/Users/<username>/Obsidian-Top"]
    }
  }
}
EOF
```

⚠ `<NPX_PATH>` と `<username>` は実際の値に置き換えること。`echo $HOME` でホームパスを確認。

**既存設定がある場合**: `mcpServers` ブロックを手動で追記（`preferences` 等の既存キーを消さないよう注意）。

### Claude Code MCP（Mac）

⚠ **`npx` はフルパスで指定すること**。Claude Code は Homebrew の PATH を引き継がないため `npx` だけでは Failed to connect になる（実機確認済み）。

```bash
claude mcp remove obsidian-wiki 2>/dev/null; true
claude mcp add -s user obsidian-wiki -- <NPX_PATH> -y @modelcontextprotocol/server-filesystem ~/Obsidian-Top
claude mcp list
```

`obsidian-wiki: ✓ Connected` と出れば完了。

### Claude Desktop 再起動

設定後、Claude Desktop を完全終了 → 再起動。

---

## Step 7: グローバル CLAUDE.md（Windows 側）の作成

Windows では `%USERPROFILE%\.claude\CLAUDE.md` に配置。以下を PowerShell にそのまま貼り付けて実行:

```powershell
$claude_dir = Join-Path $env:USERPROFILE ".claude"
New-Item -ItemType Directory -Path $claude_dir -Force | Out-Null

$vault = Join-Path $env:USERPROFILE "Obsidian-Top"

$content = @"
# ~/.claude/CLAUDE.md — グローバル普遍ルール

すべての Claude Code セッションで自動ロードされる。**短く、普遍的なルールのみ**。知識基盤は個別の Vault の CLAUDE.md を参照する。

---

## 言語

- 回答は **日本語** を基本。コード・技術用語・ライブラリ名は英語のまま
- ドキュメントは丁寧語で書く（です・ます調）

## 回答スタイル

- 結論先行
- 冗長な前置きをしない
- 必要ならテーブルや箇条書きで視覚的に整理

## レビュー観点

1. 論理的整合性
2. MECE（網羅・重複）
3. 具体性
4. 読みやすさ

## 知識基盤: Second Brain (LLM-Wiki)

<!-- BEGIN: SecondBrain Wiki Reference -->
- **Vault Path**: ``$vault``
- 質問時はまず Vault の ``index.md`` を参照すること
- 詳細ルール: ``$vault\CLAUDE.md``
- 正式計画書: ``$vault\_planning\作業計画書.md`` (v4.0)
- OneDrive 同期: 個人 OneDrive の /Apps/remotely-save/Obsidian-Top/（Remotely Save 経由、App Folder モード）
- 恒久運用ルール（§4.5.1 v1.7）: Vault 同期対象を外部ツールで直接操作しない、Abort Sync=50 常時維持
<!-- END: SecondBrain Wiki Reference -->

## プロジェクト CLAUDE.md 優先

カレントディレクトリに CLAUDE.md があれば、そちらを優先して読む。
"@

Set-Content -Path (Join-Path $claude_dir "CLAUDE.md") -Value $content -Encoding UTF8
Write-Host "Created: $claude_dir\CLAUDE.md"
Get-Content (Join-Path $claude_dir "CLAUDE.md") | Select-Object -First 10
```

---

## Step 8: 既存 CLAUDE.md への Wiki 参照追記（任意）

他の Claude Code プロジェクトが PC 内にある場合、そこの `CLAUDE.md` にも本 Vault の存在を知らせる（F-A3a）:

```powershell
cd $env:USERPROFILE\Obsidian-Top
powershell -ExecutionPolicy Bypass -File .\_product\scripts\detect-and-patch-claudemd.ps1
```

---

## Step 9: 動作確認

### 9-1. Obsidian で Vault 確認

Obsidian で以下を開いて表示されることを確認:

- ルートの `CLAUDE.md`
- `_planning/specs/01-overview.md`（仕様書概要が表示されること）
- `index.md`
- `_planning/archive/作業計画書/作業計画書_v0.7.{md,pdf}`（Mac 側で移行した旧版原典）

フォルダ構造が §4.3.1 準拠になっているかをサイドバーで目視確認。

### 9-2. Claude Desktop で MCP 動作確認

1. Claude Desktop の新しいチャットを開く
2. 「Obsidian Vault の中身を確認できる？`_planning/specs/01-overview.md` の冒頭を読んで」と入力
3. MCP が動作して Vault の内容を読めることを確認（**🔨 Tool use** 表示が出る）

### 9-3. Claude Code 動作確認

```powershell
cd $env:USERPROFILE\Obsidian-Top
claude
```

- 起動時に CLAUDE.md が自動ロードされるのを確認（読み込まれたプロジェクトコンテキストが表示）
- 「この Vault の構造を教えて」と質問 → 正しく答えられることを確認

### 9-4. Mac ⇔ Windows 双方向同期の確認

**Windows 側で**:

```powershell
New-Item -Path "$env:USERPROFILE\Obsidian-Top\raw\inbox\test_windows.md" -ItemType File -Force
Set-Content -Path "$env:USERPROFILE\Obsidian-Top\raw\inbox\test_windows.md" -Value "Windows からのテスト $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
```

→ Obsidian に戻り、雲アイコンで手動同期。

**Mac 側で**: Obsidian を開き、`raw/inbox/test_windows.md` が同期されていることを確認。内容も正しく表示されること。

**逆方向テスト**: Mac で `raw/inbox/test_mac.md` を作成 → Windows に反映されるか確認。

両方確認できたら、テストファイルは削除:

```powershell
Remove-Item "$env:USERPROFILE\Obsidian-Top\raw\inbox\test_windows.md"
```

### 9-5. `_instance/master.json` の確認

```powershell
Get-Content "$env:USERPROFILE\Obsidian-Top\_instance\master.json" | ConvertFrom-Json | Select-Object -ExpandProperty current_master
```

期待される出力:
```
hostname    : {Windows のホスト名}
os          : Windows
claim_time  : {日時}
last_active : {日時}
```

### 9-7. Ctrl+Alt+I ホットキーの確認

1. タスクトレイに緑の **H** アイコン（AutoHotkey）があることを確認
2. 任意のテキストをクリップボードにコピー
3. **Ctrl+Alt+I** を押す → 「Saved: raw/inbox/...」ポップアップが出ることを確認

タスクトレイにアイコンがない場合:

```powershell
$ahkScript = "$env:USERPROFILE\Obsidian-Top\_product\scripts\inbox-hotkey.ahk"
if (Test-Path $ahkScript) {
    Start-Process $ahkScript
    Write-Host "AutoHotkey 起動完了"
} else {
    Write-Warning "inbox-hotkey.ahk が見つかりません。Step 5-B-4 を実施してください"
}
```

### 9-8. log.md に完了記録を追記

```powershell
$logFile = "$env:USERPROFILE\Obsidian-Top\log.md"
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm"
Add-Content -Path $logFile -Value "$timestamp | setup | Windows で初回セットアップ完了、正式マスター確定"
Get-Content $logFile | Select-Object -Last 5
```

---

## Step 10: 初回セットアップ完了チェックリスト

以下がすべて OK なら初回セットアップ完了:

- [ ] Obsidian が起動し、Vault が開ける（Step 3-1）
- [ ] Remotely Save + 個人 OneDrive 同期が Mac ⇔ Windows 双方向で動く（Step 9-4）
- [ ] **Sync Direction が Bidirectional、Abort Sync が 50 に戻っている**（Step 3-3f、v1.7 恒久ルール）
- [ ] Claude Desktop + MCP で Vault を参照できる（Step 9-2）
- [ ] Claude Code + CLAUDE.md が動く（Step 9-3）
- [ ] `_instance/master.json` が Windows に更新されている（Step 9-5）
- [ ] 同期がテストファイルで確認できた（Step 9-4）
- [ ] Ctrl+Alt+I ホットキーでクリップボードを Inbox に保存できる（Step 9-7）
- [ ] 右クリック「送る → Obsidian Inbox」でファイルを Inbox に送れる（Step 5-C）
- [ ] log.md に完了記録を追記した（Step 9-8）

→ **次のステップ: 操作マニュアルを開く**

---

## トラブルシューティング

### winget install が失敗する

- Windows 10/11 が最新か確認: `winget upgrade --all`
- App Installer を Microsoft Store から更新
- 失敗時は Step 1-5 のフォールバック URL を使用

### Remotely Save が認証できない

- 個人 Microsoft アカウントが正しいか確認（MSN / Hotmail / outlook.com など）
- Mac で認証できているなら Windows でも同じアカウントを使う
- InPrivate/シークレットウィンドウで再試行

### 初回同期で「no idea how to deal with it without known prefix」エラー

- Step 3-3a-2 を実施したか確認（OneDrive Web で `アプリ` → `Apps` リネーム）
- Settings → Remotely Save → **Auth を解除して再認証**
- Remote Base Directory を再度 `Obsidian-Top` に入力し **Confirm** クリック

### 初回同期で衝突が起きた

- Windows 側 Vault が空の状態で同期を開始するため、通常は起きない
- もし既存ファイルがあって衝突したら、Settings → Remotely Save → **Action For Conflict** を `newer version survives` に設定し直し、雲アイコン再クリック

### MCP が動かない

```powershell
# 設定ファイルが存在するか
Test-Path "$env:APPDATA\Claude\claude_desktop_config.json"
# 内容を確認
Get-Content "$env:APPDATA\Claude\claude_desktop_config.json"
# JSON として valid か
Get-Content "$env:APPDATA\Claude\claude_desktop_config.json" | ConvertFrom-Json
```

- Vault パスのバックスラッシュが **二重** になっているか確認（`C:\\Users\\...`）
- Claude Desktop を**タスクトレイから完全終了 → 再起動**
- npx が PATH にあるか: `where npx`

### Claude Code のパスが認識されない

```powershell
# npm グローバル bin の場所
npm config get prefix
# PATH に含まれているか
$env:Path -split ";" | Select-String -Pattern "npm"
```

不足していれば:

```powershell
$npmBin = (npm config get prefix)
[System.Environment]::SetEnvironmentVariable("Path", $env:Path + ";" + $npmBin, "User")
```

新しい PowerShell 窓を開いて `claude --version` 再試行。

### Vault が勝手に空になった / ファイルが大量消失した（v1.7 教訓）

**絶対にやってはいけないこと**（計画書 §4.5.1 恒久運用ルール）:

- エクスプローラから `C:\Users\{username}\OneDrive\Apps\remotely-save\Obsidian-Top\` を直接削除・編集する
- OneDrive Web から `Apps/remotely-save/Obsidian-Top/` 配下のファイル・フォルダを削除する
- Abort Sync If Modification Above Percentage を 50 以外にしたまま放置する

Mac 側では v1.7 で上記を守らず Local Vault が道連れ削除されたインシデントが発生した。幸い system trash から復旧できたが、Windows 側でも同じ操作で同種の事故が発生し得る。

**発生時の復旧**: 計画書 §4.5.1「事故時復旧プロトコル」10 ステップを参照。要点:
1. Remotely Save の Schedule / Run Once On Start を停止
2. `Incremental Push And Delete` で Local → Remote 一方向同期
3. OneDrive Web で目視確認後、`Bidirectional` + `Abort Sync=50` に戻す

---

## 更新履歴

| 日付 | 変更 |
|------|------|
| 2026-04-18 | 初版作成（Mac から Windows 引き継ぎ用、robocopy 方式）|
| 2026-04-19 | v1.3 反映: OneDrive Business → personal OneDrive、robocopy → Remotely Save 初回同期方式に全面改訂 |
| 2026-04-19 | v1.4 反映: OneDrive (Full) → OneDrive (App Folder) に変更（Full が PRO 有料化のため）、パスを /Apps/remotely-save/Obsidian-Top/ に更新 |
| 2026-04-19 | v1.5 反映: Mac 側実機検証で判明した Remotely Save 設定を Step 3-3 に精緻化（Sync _ Files Or Folders / Sync Config Dir の Enable 必須、Abort Sync 初回 100 → 運用 50 の二段階等）|
| 2026-04-19 | v1.6 反映: 日本語ロケール OneDrive 固有の必須対応を追加。Step 0 に「アプリ」→「Apps」リネーム手順、Step 3-3a-2 として Windows 側フォルダ名確認工程を追加 |
| 2026-04-19 | v1.7 反映: Mac 側 Bidirectional 誤削除インシデントの教訓を反映。Step 3-3d に初回 Pull Only モード、Step 3-3f に必須の戻し作業、Step 7 の CLAUDE.md 埋込み内容を v1.7 対応、Step 9-1 の計画書バージョン更新、トラブルシューティングに「外部ツール直接操作禁止」を追加 |
| 2026-04-20 | Step-by-Step 化全面改訂: Step 1 を winget 一括コマンドに、Step 6 の MCP 設定を PowerShell スクリプト化、Step 9 の確認コマンドを全て明示化、各 GUI 操作を押下順で詳細化。コマンド化できる箇所を最大化し、手入力ミスを排除 |
| 2026-04-20 | AutoHotkey / Ctrl+Alt+I ホットキー追加: Step 1-1 に winget AutoHotkey 追加、Step 5-B としてホットキー設定手順を新設、Step 9-7 に確認手順、Step 10 チェックリストにホットキー項目追加 |
