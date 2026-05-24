# Vault Archivist 操作マニュアル

**対象**: Windows / Mac ユーザー  
**前提**: 初回セットアップ（`setup-mac.command` / `setup-windows.bat`）完了済み、Claude Code（CLI）または Claudian（Obsidian プラグイン）が動作  
**最終更新**: 2026-05-21

> **MCP filesystem 接続について**: Claude Code / Claudian は内蔵ツールで Vault を直接読み書きするため MCP 不要。Claude Desktop App の Cowork / Chat 機能から Vault に書き込みたい場合のみ、MCP セットアップが任意（advanced）で必要（`_onboarding/ai-tools/new-user-setup.ja.md` Step 3 参照）。

<details>
<summary><strong>📖 OS 用語マッピング（参考、必要に応じて展開）</strong></summary>
<br>
本マニュアルは Windows / Mac 両対応で、各操作は OS 別サブセクション（Windows / Mac）に分けて記載しています。OS 固有の用語対応表を以下に示します。
<br><br>
<table>
<thead>
<tr><th>概念</th><th>Windows</th><th>Mac</th></tr>
</thead>
<tbody>
<tr><td>ファイラ</td><td>Explorer</td><td>Finder</td></tr>
<tr><td>シェル</td><td>PowerShell</td><td>Terminal (zsh / bash)</td></tr>
<tr><td>ホームディレクトリ変数</td><td><code>$env:USERPROFILE</code> / <code>%USERPROFILE%</code></td><td><code>$HOME</code> / <code>~</code></td></tr>
<tr><td>Vault パス（例）</td><td><code>%USERPROFILE%\Obsidian-Top\</code></td><td><code>~/Obsidian-Top/</code></td></tr>
<tr><td>ランチャー拡張子</td><td><code>.bat</code> / <code>.ps1</code></td><td><code>.command</code> / <code>.sh</code></td></tr>
<tr><td>OS 通知エリア</td><td>タスクトレイ</td><td>メニューバー</td></tr>
<tr><td>ホットキー Modifier</td><td>Ctrl / Alt</td><td>Cmd (⌘) / Option (⌥)</td></tr>
<tr><td>右クリック相当</td><td>右クリック</td><td>副ボタンクリック / Control + クリック</td></tr>
<tr><td>ファイル送付 UI</td><td>右クリック → 送る</td><td>クイックアクション / Drag &amp; Drop</td></tr>
</tbody>
</table>

</details>

---

## 📑 目次

- [バッチ運用方針](#バッチ運用方針)
  - [起動方法（2 種類）](#起動方法2-種類)
  - [初回クリック時の確認ダイアログ](#初回クリック時の確認ダイアログ)
  - [起動できる操作（11 ランチャー、ユーザー向け）](#起動できる操作11-ランチャーユーザー向け)
- [このシステムでできること](#このシステムでできること)
- [モジュール管理](#モジュール管理)
- [1. 情報を保存する](#1-情報を保存する)
  - [A. クリップボードから保存（最速）](#a-クリップボードから保存最速)
  - [B. Web ページを保存 — Web Clipper（Chrome / Edge）](#b-web-ページを保存--web-clipperchrome--edge)
  - [C. ファイルを直接 inbox に置く](#c-ファイルを直接-inbox-に置く)
  - [D. daily ノートを書く](#d-daily-ノートを書く)
  - [E. scratch ノートを書く](#e-scratch-ノートを書く)
  - [F. Claude に話しかけて保存](#f-claude-に話しかけて保存)
- [2. 自動処理の流れ](#2-自動処理の流れ)
- [3. メモを書く（workspace）](#3-メモを書くworkspace)
- [4. Wiki に質問する](#4-wiki-に質問する)
- [5. Wiki ダッシュボードで状態確認](#5-wiki-ダッシュボードで状態確認)
- [6. Output を管理する](#6-output-を管理する)
- [7. @claude: コメントで Wiki を更新する](#7-claude-コメントで-wiki-を更新する)
- [8. 処理結果を確認する](#8-処理結果を確認する)
- [9. 機密ファイルが隔離されたら](#9-機密ファイルが隔離されたら)
- [10. 手動でバッチを実行する](#10-手動でバッチを実行する)
- [11. 新ドメインの追加手順](#11-新ドメインの追加手順)
- [12. よくある質問](#12-よくある質問)

---

## バッチ運用方針

バッチ処理は **手動起動が基本** です。`actions/` フォルダ配下のランチャー（macOS は `.command`、Windows は `.bat`）をユーザーがダブルクリックして起動します。

**例外**: gateway-watch（`~/Obsidian-Inbox/` 監視機構）のみ、macOS では **ユーザーの任意で** LaunchAgent 経由の常駐自動起動を選択可能です（詳細は §1.C 方法 3）。ファイル投入の UX を向上させるオプション機能で、有効化しなくても `actions/C-gateway` の手動起動で同等機能を利用できます。

### 起動方法（2 種類）

1. **Obsidian 内から起動（推奨）**: `actions/operations-menu.ja.md` を開き、目的の操作の「実行」リンクをクリックする
2. **ファイラから起動**: Explorer (Win) / Finder (Mac) で `actions/` フォルダを開き、`.bat` (Win) / `.command` (Mac) をダブルクリックする

### 初回クリック時の確認ダイアログ

Obsidian 内のリンクから `.bat` / `.command` を起動すると、Obsidian のセキュリティ機能で確認ダイアログが表示される（Obsidian 標準動作、追加プラグイン・設定変更不要）。

> **Run executable file?**
> This link points to an executable file. Running it could harm your computer.
> File: ...\actions\X-xxx.bat  (Win) / .../actions/X-xxx.command  (Mac)
> [Run File] [キャンセル]

**Run File** をクリックすると スクリプトが起動する。クリック都度確認が出るのが正常。ファイラ起動を選んだ場合は確認ダイアログなしで直接実行される。

### 起動できる操作（11 ランチャー、ユーザー向け）

下表は Windows 用 `.bat` で表記（Mac ユーザーは拡張子 `.command` に読み替え）。

| 順序 | ランチャー | 実行内容 | 推奨実行タイミング |
|---|---|---|---|
| 1 | `1-ingest.bat` | raw/inbox/ → wiki/atomic/ 変換 | inbox にファイルが溜まったとき |
| 2 | `2-wikilink.bat` | atomic 間の関連リンク構築 | 定期レビュー時 |
| 3 | `3-atomic-to-systemic.bat` | atomic をユーザー定義ドメイン・章に自動分類（信頼度 ≥ 0.8 のみ確定）| 定期レビュー時 |
| 3a | `3a-atomic-to-systemic-synthesize.bat` | 章にアサインされた atomic 群を AI で章本文に統合執筆 → `wiki/systemic/{domain}/{NN}_{name}.md` 直接配置 | 3 の後 |
| 5 | `5-comment-scan.bat` | `@claude:*` コメント駆動スキャン | Wiki に `@claude` コメント書いたあと |
| 7 | `7-output.bat` | output/ ライフサイクル管理 | output 生成物のレビュー前 |
| 8 | `8-rules-mirror.bat` | `.claude/rules/` メイン → サブ同期 | rules 編集後 |
| 9 | `9-lint.bat` | Vault 整合性チェック | 定期レビュー時 / 構造変更後 |
| A | `A-periodic-review.bat` | 定期レビュー支援（needs_review 一覧 / feedback パターン抽出 / Git スナップショット）| 定期 |
| C | `C-gateway.bat` | ゲートウェイフォルダ → raw/inbox/ 移送 | ゲートウェイフォルダにファイル置いたあと |
| D | `D-new-domain-suggester.bat` | 新ドメイン候補を提案ファイルとして抽出 | 定期レビュー時 |
| D-adopt | `D-new-domain-suggester-adopt.bat` | 提案ファイル内の「採用: true」候補のみを `_instance/.../systemic-domains.md` に追記 + `wiki/systemic/{newdomain}/_MOC.md` 雛形作成 | 提案ファイル編集後 |

> **補助ランチャーについて**: `actions/` フォルダには上記以外にも `B-git-commit` / `E-auto-review` / `E2-quarantine-review` / `F-tags-backfill` / `G-image-ocr` 等の補助ランチャーが配置されています。これらは通常運用では使用不要のメンテナンス用です。

各ランチャーは ターミナル（Win: PowerShell / Mac: Terminal）ウィンドウを開いて完走後待機する。結果を確認後、任意のキーでウィンドウを閉じる。

---

## このシステムでできること

| 機能 | 操作 | 自動/手動 |
|------|------|-----------|
| クリップボード内容を保存 | **Ctrl+Alt+I**（Win/Mac 共通、**初回ホットキー設定が必要、§1.A 参照**）| 手動（ホットキー）|
| Web ページを inbox に保存 | ブラウザの Web Clipper 拡張ボタン（**初回 Web Clipper 拡張のインストールと設定が必要、§1.B 参照**）| 手動（Web Clipper）|
| ゲートウェイフォルダ経由で保存 | `~/Obsidian-Inbox/` (Mac) または `%USERPROFILE%\Obsidian-Inbox\` (Win) にファイルを置く + `actions/C-gateway` ダブルクリック（**初回 Inbox フォルダ作成が必要、§1.C 参照**）| 手動（ランチャー）|
| ファイルを inbox に送る | 右クリック → 送る → Obsidian Inbox（**初回ショートカット登録が必要、§1.C 参照**）| 手動 |
| daily ノート作成 | **Alt+D** → `daily-note` 選択 | 手動（Templater）|
| scratch ノート作成 | `workspace/memos/scratch/` 右クリック → New note | 手動（Templater）|
| inbox → Wiki 変換 | `actions/1-ingest`（Mac: `.command` / Win: `.bat`）ダブルクリック | 手動（ランチャー）|
| PDF/Word/Excel/PPT 変換 | inbox に置く + `actions/1-ingest`（MarkItDown で変換）| 手動（ランチャー）|
| @claude: コメント処理 | `actions/5-comment-scan` ダブルクリック | 手動（ランチャー）|
| output 管理・meta.md 作成 | `actions/7-output` ダブルクリック | 手動（ランチャー）|
| ヘルスチェック | `actions/9-lint` ダブルクリック | 手動（ランチャー）|
| Wiki を検索・質問 | Claude に話しかける | 手動（Claude）|
| Wiki ダッシュボード確認 | `wiki/atomic/_dashboard.md` を開く | 手動（Obsidian）|
| Output 一覧確認 | `output/index.md` を開く | 手動（Obsidian）|

---

## モジュール管理

初回セットアップ（`setup-mac.command` / `setup-windows.bat`）では **必須モジュールが有効化** された状態で配置されます。続いて `enable-modules` を実行すると、**任意モジュール 8 件全てがデフォルト Y の Y/n プロンプト** で提示されます。Enter 連打で全モジュール有効化、`N` を入力したものだけ無効化されます（**全モジュール標準有効化、不要は無効化** の opt-out 方式）。

**モジュール一覧（v1.0.0 全 11 件）**:
- 必須 3 件（無効化不可）: `core` / `ingest` / `launchers`
- 任意 8 件: `wikilink` / `atomic-to-systemic` / `obsidian-comments` / `periodic-review` / `quarantine-review` / `output-mgmt` / `handoff` / `rules-mirror`

選択結果は `_instance/enabled-modules.json` に永続化されます。無効化されたモジュールは `_product/modules/` にディスク上は残り、ランチャー類は `enabled-modules.json` を参照して呼び出されません。

> **Vault 名について**: 本マニュアル内のコマンド例では Vault 名 `Obsidian-Top` を使用しています。初回セットアップ時にユーザーが別の名前を選択した場合は、適宜置き換えてください。

### 対話モード（任意モジュールを Y/n で選択）

**Windows (PowerShell)**

```powershell
& "$env:USERPROFILE\Obsidian-Top\_product\scripts\enable-modules.ps1"
```

**Mac (Terminal)**

```bash
bash ~/Obsidian-Top/_product/scripts/enable-modules.sh
```

各任意モジュールごとに `[Y/n]` のプロンプトが出ます。Enter または `Y` で有効化、`N` で無効化。

### 非対話モード（全任意モジュールを自動有効化）

**Windows (PowerShell)**

```powershell
& "$env:USERPROFILE\Obsidian-Top\_product\scripts\enable-modules.ps1" -NonInteractive
```

**Mac (Terminal)**

```bash
bash ~/Obsidian-Top/_product/scripts/enable-modules.sh --non-interactive
```

### 設定の再選択

設定を変更したい場合は、対話モードを再実行してください。再実行時もデフォルトは「全任意 Y」です。

```bash
# Mac
bash ~/Obsidian-Top/_product/scripts/enable-modules.sh

# Windows
& "$env:USERPROFILE\Obsidian-Top\_product\scripts\enable-modules.ps1"
```

### 現在の有効化状態を確認する

`_instance/enabled-modules.json` を直接参照してください。

```bash
# Mac
cat ~/Obsidian-Top/_instance/enabled-modules.json

# Windows
type %USERPROFILE%\Obsidian-Top\_instance\enabled-modules.json
```

詳細は各モジュールの `_product/modules/{module}/README.md` を参照。

---

## 1. 情報を保存する

### A. クリップボードから保存（最速）

クリップボードのテキストをコピーしてホットキーを押すと、Vault の `raw/inbox/` に `{YYYY-MM-DD}_{HH-mm}_clip_<タイトル>.md` として自動保存されます。

| OS | ホットキー | ツール |
|---|---|---|
| Windows | **Ctrl + Alt + I** | AutoHotkey |
| Mac | **Cmd + Option + I** | Hammerspoon |

#### 初回セットアップ（一度だけ）

##### Windows

1. AutoHotkey をインストール（未インストールの場合）:
   ```powershell
   winget install AutoHotkey.AutoHotkey
   ```
2. スタートアップ登録＋即時有効化（PowerShell で実行）:
   ```powershell
   $startupDir = [Environment]::GetFolderPath("Startup")
   $ahkScript = "$env:USERPROFILE\Obsidian-Top\_product\scripts\inbox-hotkey.ahk"
   $wsh = New-Object -ComObject WScript.Shell
   $shortcut = $wsh.CreateShortcut("$startupDir\inbox-hotkey.lnk")
   $shortcut.TargetPath = $ahkScript
   $shortcut.Save()
   Start-Process $ahkScript
   ```
3. タスクトレイに緑の **H** アイコンが出れば成功

##### Mac

1. Hammerspoon をインストール:
   ```bash
   brew install --cask hammerspoon
   ```
2. Hammerspoon を起動 → 初回起動時はメニューバーにハンマーアイコンが追加されます（コンソールウィンドウが開いた場合は閉じて問題ありません）
3. メニューバーのハンマーアイコン → **Preferences** → **Enable Accessibility** をオン（システム設定でアクセシビリティ権限を付与）
4. メニューバーのハンマーアイコン → **Open Config** をクリック（既定のエディタで `~/.hammerspoon/init.lua` が開きます。ファイルが存在しない場合は Hammerspoon が自動で新規作成します）
5. 開いた `init.lua` に以下を追記して保存:
   ```lua
   local VAULT = os.getenv("HOME") .. "/Obsidian-Top"
   local SCRIPT = VAULT .. "/_product/scripts/clipboard-to-inbox.sh"
   hs.hotkey.bind({"cmd", "alt"}, "i", function()
       hs.task.new("/bin/zsh", nil, {SCRIPT}):start()
   end)
   ```
6. メニューバーのハンマーアイコン → **Reload Config** をクリック（設定が反映されます）

---

### B. Web ページを保存 — Web Clipper（Chrome / Edge）

ブラウザで気になるページを開いて **拡張アイコンをクリック → Clip** するだけで `raw/inbox/` に保存されます。

#### 初回セットアップ

1. Chrome / Edge の拡張機能ストアで「**Obsidian Web Clipper**」を検索してインストール
2. 拡張アイコン → テンプレート設定を開く
3. 以下を入力して保存:

   | 項目 | 値 |
   |------|-----|
   | 保管庫 | `Obsidian-Top`（あなたの Vault 名に置換） |
   | ノートの場所 | `raw/inbox` |
   | ファイル名 | `{{date}}_{{time}}_web_{{title}}` |

4. **ノートの内容** に以下を貼り付け:

   ```
   ---
   title: {{title}}
   source: {{url}}
   created: {{date}}
   tags: []
   confidence: 
   review_status: needs_review
   ---

   # {{title}}

   > **URL**: {{url}}
   > **保存日**: {{date}}

   {{content}}
   ```

5. 保存 → 任意のページでクリップして `raw/inbox/` にファイルが届くか確認

> **注意**: `{{date:YYYY-MM-DD}}` のようなフォーマット指定は Web Clipper では使えません。`{{date}}` / `{{time}}` のみ使用します。

#### 使い方（推奨: アイコンクリック）

1. 保存したいページをブラウザで開く
2. **拡張アイコンをクリック**（推奨。キーボードショートカット Alt+Shift+O は後述の制限あり）
3. **Clip** ボタンをクリック
4. Obsidian の確認ダイアログが出たら「Obsidian を開く」をクリック（初回のみ）
5. `raw/inbox/` にファイルが作成され、30分以内に自動で Wiki 変換される

> **キーボードショートカット（Alt+Shift+O）の制限**: 1回目の実行時に vault ルートへ空の untitled ファイルが作られる場合があります。2回目以降は正常動作します。詳細は FAQ を参照。

---

### C. ファイルを直接 inbox に置く

ファイル（PDF / Office / 画像 等）を Vault の `raw/inbox/` に置く方法は OS ごとに 3 種類あります。

#### 方法 1: 右クリックメニューから送る（推奨）

##### Windows

ファイルを右クリック → **送る → Obsidian Inbox**

初回セットアップ（PowerShell で実行）:

```powershell
$sendTo = [Environment]::GetFolderPath("SendTo")
$wsh = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut("$sendTo\Obsidian Inbox.lnk")
$shortcut.TargetPath = "$env:USERPROFILE\Obsidian-Top\raw\inbox"
$shortcut.Save()
```

##### Mac

ファイルを右クリック（または Control + クリック）→ **クイックアクション → Obsidian Inbox に送る**

###### 事前確認: あなたの Vault パスを把握する

Vault パスはユーザーごとに異なります。本マニュアルの例 `~/Obsidian-Top/` ではない場合、以下のいずれかの方法で正確なパスを確認してください:

- **方法 a**: Obsidian で Vault を開いた状態で、左サイドバーの Vault 名を右クリック → **Show in Finder / system explorer** → Finder のタイトルバーまたは「情報を見る (Cmd+I)」でフルパス確認
- **方法 b**: Obsidian の **Settings → About** に Vault path 表示
- **方法 c**: Terminal で `osascript -e 'tell application "Obsidian" to get path of front window'` 相当を実行（環境依存）

確認結果の例:
- `~/Obsidian-Top/` （デフォルト名）
- `~/Documents/MyVault/` （Documents 配下に作った場合）
- `~/iCloud Drive/Obsidian/MyVault/` （iCloud 配下）

→ 以下では仮に `<VAULT_PATH>` と表記します。あなたの環境に合わせて読み替えてください。

###### 初回セットアップ（Automator）

1. Automator を開く（Spotlight で `automator`）
2. **新規書類** → **クイックアクション** を選択
3. 左ペインで「シェルスクリプトを実行」をダブルクリック（右側の作業領域に配置されます）
4. 上部の設定エリアで以下を選択:
   - **ワークフローが受け取る現在の項目**: `ファイルまたはフォルダ`
   - **検索対象**: `Finder.app`
   - **シェル**: `/bin/zsh`
   - **入力の引き渡し方法**: `引数として`
5. スクリプト欄に以下を入力（`<VAULT_PATH>` をあなたの Vault フルパスに置換）:
   ```zsh
   /bin/zsh "<VAULT_PATH>/_product/scripts/send-to-inbox.sh" "$@"
   ```
   例（Vault が `~/Obsidian-Top/` の場合）:
   ```zsh
   /bin/zsh "$HOME/Obsidian-Top/_product/scripts/send-to-inbox.sh" "$@"
   ```
   例（Vault が `~/Documents/MyVault/` の場合）:
   ```zsh
   /bin/zsh "$HOME/Documents/MyVault/_product/scripts/send-to-inbox.sh" "$@"
   ```
6. **⌘S** で保存 → 名前「**Obsidian Inbox に送る**」を入力
7. Finder で任意のファイルを右クリック → **クイックアクション** に「Obsidian Inbox に送る」が表示されることを確認、クリックして実行

###### 初回実行時の通知許可

初回実行時、macOS から以下の許可を求められることがあります。すべて「OK / 許可」を選択してください:

- **通知**: 「Automator から通知を送信しますか？」→ 許可（成功/失敗の通知が表示されるようになります）
- **ファイルとフォルダへのアクセス**: 「Vault フォルダへのアクセスを許可しますか？」→ 許可

###### 動作確認

1. Finder で任意のファイルを右クリック → クイックアクション → **Obsidian Inbox に送る**
2. 「Saved N file(s) to ...」の通知が表示されれば成功
3. Obsidian で `raw/inbox/` を開き、コピーされたファイルが入っていることを確認

###### トラブルシューティング

| 症状 | 対処 |
|---|---|
| クイックアクションが表示されない | Finder メニュー → 表示 → 「クイックアクションを表示」を有効化、または System Settings → Privacy & Security → Extensions → Finder Extensions で「Obsidian Inbox に送る」をオン |
| 通知に「Vault root not found」が表示 | Step 5 のパスが間違っている。`send-to-inbox.sh` の親の親 (`_product` の親) が Vault root と認識されるため、Vault フルパスを再確認 |
| 通知に「No files passed in」が表示 | ワークフローの「入力の引き渡し方法」が `引数として` になっていない、Automator 設定で修正 |
| 何も起きない（通知も出ない）| Console.app で「Automator」「osascript」を検索してエラー確認 |

> **補足**: `send-to-inbox.sh` 内部ではスクリプト自身の位置から Vault root を自動検出します（`_product/scripts/send-to-inbox.sh` の 2 階層上を Vault と判断）。そのため Vault 名が `Obsidian-Top` 以外でも問題なく動作しますが、**Automator スクリプト欄から呼び出すパスは絶対パスを明示する必要があります**（Quick Action 実行時の作業ディレクトリが Finder のデフォルトで Vault と無関係なため）。

---

#### 方法 2: ファイラから Drag & Drop

##### Windows

Explorer のアドレスバーに `%USERPROFILE%\Obsidian-Top\raw\inbox` を入力して Enter → 開いたフォルダに ファイルをドラッグ&ドロップ

##### Mac

Finder のメニューから **移動 → フォルダへ移動...** （Cmd + Shift + G）→ `~/Obsidian-Top/raw/inbox` を入力 → 開いたフォルダに ファイルをドラッグ&ドロップ

---

#### 方法 3: ゲートウェイフォルダ経由（`~/Obsidian-Inbox/`）

Vault 外の便利な投入口として、ホームディレクトリに `Obsidian-Inbox/` フォルダを用意し、ファイルを置いた後に `actions/C-gateway` ランチャーで `raw/inbox/` へ移送する方法です。

##### 初回セットアップ

**Windows (PowerShell)**

```powershell
mkdir "$env:USERPROFILE\Obsidian-Inbox"
```

クイックアクセス（Explorer サイドバー）に登録しておくと便利です。

**Mac (Terminal)**

```bash
mkdir -p ~/Obsidian-Inbox
```

Finder サイドバーに登録しておくと便利です。

##### 運用方法（Win/Mac 共通）

1. ファイルを `~/Obsidian-Inbox/`（Mac）または `%USERPROFILE%\Obsidian-Inbox\`（Windows）に置く
2. `actions/C-gateway` ランチャー（Win: `.bat` / Mac: `.command`）をダブルクリック → `raw/inbox/` に移動
3. 続けて `actions/1-ingest` を起動して atomic 化

##### Mac オプション: 常駐自動起動（LaunchAgent、任意）

毎回 `C-gateway` ランチャーを起動する手間を省きたい場合、Mac では LaunchAgent で gateway-watch を常駐起動できます。30 秒間隔で `~/Obsidian-Inbox/` を監視し、自動的に `raw/inbox/` に移送します。

```bash
cp ~/Obsidian-Top/_product/scripts/com.obsidian.gateway-watch.plist ~/Library/LaunchAgents/
launchctl load ~/Library/LaunchAgents/com.obsidian.gateway-watch.plist
```

無効化は次のコマンドで:

```bash
launchctl unload ~/Library/LaunchAgents/com.obsidian.gateway-watch.plist
```

常駐起動するのはファイル移送（軽量）のみで、ingest 等の重い処理は手動起動のままです。Windows には同等のオプションはありません（Windows ユーザーは手動 `C-gateway.bat` で運用）。

---

#### 対応ファイル形式

| 形式 | 自動処理 |
|------|---------|
| `.md` / `.txt` | ✅ 自動で wiki/atomic/ に変換 |
| `.pdf` | ✅ MarkItDown で自動変換 |
| `.docx` / `.doc` | ✅ MarkItDown で自動変換 |
| `.xlsx` / `.xls` | ✅ MarkItDown で自動変換 |
| `.pptx` / `.ppt` | ✅ MarkItDown で自動変換 |
| `.png` / `.jpg` / `.jpeg` / `.gif` / `.webp` / `.bmp` / `.tiff` | ✅ `wiki/assets/YYYY-MM/` に保存（内容抽出なし）|

---

### D. daily ノートを書く

Templater プラグインの **Alt + D**（Win/Mac 共通、Templater 設定で割当）でテンプレート選択画面を開き、`daily-note` を選ぶと `YYYY-MM-DD_daily.md` が `workspace/memos/daily/` に自動作成されます。

| OS | ホットキー |
|---|---|
| Windows | **Alt + D** |
| Mac | **Option + D** |

> 上記は Templater プラグインのデフォルト設定。Obsidian の **Settings → Hotkeys** から「Templater: Open Insert Template modal」を任意のキーに割り当て可能。

---

### E. scratch ノートを書く

Obsidian で `workspace/memos/scratch/` フォルダを表示し、フォルダを右クリック（Mac は副ボタンクリックまたは Control + クリック）→ **New note** → タイトルを入力すると、Templater テンプレートにより `YYYY-MM-DD_HH-mm_scratch_タイトル.md` として自動命名されます。

---

### F. Claude に話しかけて保存

Claude Code または Claude Desktop で：

```
これ保存
```
```
md で保存
```

---

## 2. 自動処理の流れ

```
raw/inbox/ にファイル置く（または Ctrl+Alt+I / Web Clipper）
    ↓ `actions/1-ingest` を手動起動（ダブルクリック）
ファイル種別の判定
    ├─ 画像（.png/.jpg/.jpeg/.gif/.webp/.bmp/.tiff）
    │       → wiki/assets/YYYY-MM/ に保存（内容抽出なし）
    │       → log.md に記録
    │
    └─ テキスト / Office / PDF
            ↓
        MarkItDown で変換（PDF/Word/Excel/PPT の場合）
            ↓
        機密スキャン
            ├─ 機密検出 → raw/.quarantine/ に隔離（要確認）
            └─ 問題なし → 自動分類
                ├─ 調査・比較・分析系 → wiki/atomic/analysis/
                ├─ 決定・方針・ADR系  → wiki/atomic/decisions/
                └─ その他             → wiki/atomic/insights/
                    ↓
                フロントマター付与（title / source / created / confidence / review_status）
                    ↓
                WikiLink 自動付与（既存 Wiki ページへのリンク）
                    ↓
                raw/archive/YYYY-MM/ にオリジナル保存
                    ↓
                log.md・index.md 更新
```

---

## 3. メモを書く（workspace）

`workspace/` はユーザーが自由に編集できる作業領域で、用途別に 3 つのサブフォルダがあります。

| サブフォルダ | 用途 | 操作 | 保存先 |
|---|---|---|---|
| **daily** | 時間軸メモ（日次の作業記録）| `Alt + D`（Win）/ `Option + D`（Mac）→ `daily-note` | `workspace/memos/daily/YYYY-MM-DD_daily.md` |
| **scratch** | 一時メモ（思いつき、議事録、下書き）| `workspace/memos/scratch/` を右クリック → New note | `workspace/memos/scratch/YYYY-MM-DD_HH-mm_scratch_タイトル.md` |
| **projects** | テーマ別の長期作業領域（プロジェクト別の設計資料、計画書、進捗管理など）| `workspace/projects/{プロジェクト名}/` フォルダを手動作成して自由に編集 | `workspace/projects/{name}/00-index.md` 等 |

### projects フォルダの使い方

プロジェクト単位で長期間にわたって編集する資料は `workspace/projects/{name}/` 配下にまとめます:

- **設計資料・計画書**: `00-index.md`（ハブ）/ `10-plan.md`（計画）/ `20-progress.md`（進捗）/ `30-decisions.md`（決定事項）
- **テーマ別の調査メモ・議事録**: プロジェクトに紐づく派生資料

projects 内のファイルは ingest 自動処理の対象外（長期編集ゾーン）。Wiki 化したい場合は手動で `raw/inbox/` にコピーしてください。

### workspace を Wiki 化する場合

workspace 内のメモを wiki 化したい場合は、手動で `raw/inbox/` にコピーして `actions/1-ingest` を実行してください。

---

## 4. Wiki に質問する

Claude Code または Claude Desktop で自然言語で質問：

```
〇〇について wiki に何かありますか？
```
```
先週決定したことを教えて
```
```
分析系のページを全部教えて
```

Claude は `wiki/atomic/` を検索して回答します。  
confidence < 0.8 のページを参照した場合は「想定と異なる場合は修正指示を」と付記されます。

---

## 5. Wiki ダッシュボードで状態確認

Obsidian で `wiki/atomic/_dashboard.md` を開くと：

- レビュー待ちページ一覧
- 低信頼度ページ（_unsorted）一覧
- 最近追加されたページ（直近30件）
- 分類別件数

---

## 6. Output を管理する

Claude が生成した成果物は `output/YYYY-MM/` に保存し、`_meta.md` で状態管理します。

- `output/index.md` を Obsidian で開くと Dataview で一覧表示
- 新バージョンを追加すると `supersedes` が自動設定される
- status: `draft` → `review` → `approved` と手動で更新

---

## 7. @claude: コメントで Wiki を更新する

Wiki ページ内に以下のコメントを書くと、`actions/5-comment-scan` を起動するとバッチで処理されます：

| コマンド | 動作 |
|---------|------|
| `%% @claude:update 〜 %%` | 該当箇所を更新 |
| `%% @claude:review 〜 %%` | レビューコメントを返す |
| `%% @claude:question 〜 %%` | 質問に回答 |
| `%% @claude:link 〜 %%` | 関連リンクを提案 |

---

## 8. 処理結果を確認する

### log.md を見る

`log.md`（Vault ルート）に全処理ログが記録されます。

```
{YYYY-MM-DD HH:mm} | ingest       | ファイル名 -> wiki\atomic\insights\タイトル.md (confidence: 0.75)
{YYYY-MM-DD HH:mm} | quarantine   | ファイル名 -> raw/.quarantine/ (pattern: email)
{YYYY-MM-DD HH:mm} | wikilink     | wiki\atomic\analysis\タイトル.md related: 3 件追加
{YYYY-MM-DD HH:mm} | comment-scan | @claude:update in wiki\atomic\...
```

### ヘルスチェックを手動実行

```powershell
& "C:\Users\[USERNAME]\Obsidian-Top\_product\scripts\lint-check.ps1"
```

---

## 9. 機密ファイルが隔離されたら

`raw/.quarantine/` にファイルが入った場合：

1. `log.md` で隔離理由を確認（`pattern: email` 等）
2. `raw/.quarantine/` のファイルを開いて内容確認
3. **誤検知の場合**: `raw/inbox/` に戻す → 次の自動処理で再変換
4. **本当に機密の場合**: ファイルを削除またはポリシー更新

> **オプション**: `actions/E2-quarantine-review` で Claude による自動レビュー支援を実行可能（再 ingest 可 / 確定機密 / 要ユーザー判断の 3 区分に自動振り分け）。

---

## 10. 手動でバッチを実行する

### 推奨: 操作メニューから起動

通常運用では、Obsidian で `actions/operations-menu.ja.md` を開き、目的の操作の「実行」リンクをクリックする方法が最も簡単です（§バッチ運用方針「起動方法」参照）。操作メニューは現在のマスター/サブモードに応じて表示内容が変わり、ユーザーが混乱せず・誤実行も起きにくい設計です。

| 操作 | 操作メニュー上の項目 |
|---|---|
| inbox → wiki 変換 | **1 ingest** |
| atomic 間リンク構築 | **2 wikilink** |
| 体系化（atomic → systemic） | **3 atomic-to-systemic** + **3a synthesize** |
| @claude コメント処理 | **5 comment-scan** |
| output 管理 | **7 output** |
| 定期レビュー | **A periodic-review** |
| 新ドメイン追加 | **D new-domain-suggester** |

### 直接シェルから実行（上級者向け）

操作メニューを介さず、シェルから直接スクリプトを呼ぶこともできます（自動化スクリプトや CI 連携などで利用）。

#### Windows (PowerShell)

```powershell
# inbox 変換
& "$env:USERPROFILE\Obsidian-Top\_product\modules\ingest\scripts\ingest-batch.ps1"

# @claude コメントスキャン
& "$env:USERPROFILE\Obsidian-Top\_product\modules\obsidian-comments\scripts\comment-scan.ps1"

# output 管理
& "$env:USERPROFILE\Obsidian-Top\_product\modules\output-mgmt\scripts\output-manage.ps1"
```

#### Mac (Terminal: zsh / bash)

```bash
# inbox 変換
bash ~/Obsidian-Top/_product/modules/ingest/scripts/ingest-batch.sh

# @claude コメントスキャン
bash ~/Obsidian-Top/_product/modules/obsidian-comments/scripts/comment-scan.sh

# output 管理
bash ~/Obsidian-Top/_product/modules/output-mgmt/scripts/output-manage.sh
```

> Vault 名 `Obsidian-Top` は §モジュール管理の注記を参照、ユーザーの Vault 名に置き換えてください。

---

## 11. 新ドメインの追加手順

ドメイン（`wiki/systemic/{domain}/` 配下の体系的知識ゾーン）はユーザーごとに自由に追加できます。手動編集ではなく、**4 ステップの半自動フロー** を推奨します。

### Step 1: 新ドメイン候補を AI に提案させる

`actions/D-new-domain-suggester`（Mac: `.command` / Win: `.bat`）をダブルクリックすると、`evolution/patterns/{YYYY-MM}_新ドメイン候補.md` を入力に、Claude が新ドメインを提案します。

- 入力ファイルが空（未分類 atomic がない）の場合: 提案は不要なので何もせず終了
- 信頼度 0.7 以上の候補のみ `evolution/patterns/{YYYY-MM}_新ドメイン提案.md` に出力
- 各候補に **「採用: false」** フィールド付き（初期値、編集前）

> 前提: 先に `3-atomic-to-systemic.bat` を実行し、信頼度 < 0.8 の atomic が `evolution/patterns/{YYYY-MM}_新ドメイン候補.md` に集約されていること

### Step 2: 提案ファイルをレビュー・編集

Obsidian で `evolution/patterns/{YYYY-MM}_新ドメイン提案.md` を開きます。各候補は次の形式:

```markdown
### ドメイン名: data-science

- **採用**: false                          ← ここを true にすると採用される
- **日本語ラベル**: データサイエンス
- **信頼度**: 0.85
- **根拠**: ...
- **分類キーワード**: data, statistics, ml-pipeline
- **除外キーワード**: legacy, deprecated

#### 章構成

| NN | 章名 | キーワード |
|---|---|---|
| 01 | 概論と全体像 | 概論, 全体像 |
| 02 | 統計基礎 | 統計, 検定 |
```

採用したい候補は **「採用」を `true` に変更**。必要なら以下も編集:
- ドメイン名（英小文字 + ハイフン）
- 分類キーワード（カンマ区切り）
- 章構成（行追加・削除可）

不採用にしたい候補は `false` のまま保存、または該当 `### ドメイン名: ...` セクション全体を削除。

### Step 3: 採用バッチを実行

`actions/D-new-domain-suggester-adopt`（Mac: `.command` / Win: `.bat`）をダブルクリック、または `D-new-domain-suggester` を採用モードで直接実行（Win: `D-new-domain-suggester.bat -Adopt` / Mac: `D-new-domain-suggester.command --adopt`）すると、**採用: true の候補のみ** が自動的に:

1. `_instance/modules/atomic-to-systemic/systemic-domains.md` に新ドメインセクション追記
2. `wiki/systemic/{newdomain}/` フォルダ作成
3. `wiki/systemic/{newdomain}/_MOC.md` 雛形作成
4. 提案ファイルを `_新ドメイン採用済_{YYYY-MM-DD}.md` にリネーム（履歴保持）

同名ドメインが既に存在する場合はスキップ（衝突回避）。**採用: false の候補は処理されません**。

### Step 4: 次回 atomic-to-systemic で新ドメイン分類

次回 `actions/3-atomic-to-systemic` 実行時から、新ドメインも分類対象に含まれます。続けて `actions/3a-atomic-to-systemic-synthesize` で章本文を AI 執筆。

### 直接編集も可能

`_instance/modules/atomic-to-systemic/systemic-domains.md` を Obsidian で直接編集することも可能です（ドメイン定義 Markdown ファイル）。新規ドメイン追加は `## ドメイン: <name>` セクションを増やすだけ。詳細は同ファイルの「## 使い方」を参照。

## 12. よくある質問

**Q: inbox に置いたのに処理されない**  
A: `actions/1-ingest` を手動実行してください（ダブルクリック）。画像形式は現時点で非対応。

**Q: Web Clipper（Alt+Shift+O）で1回目に vault ルートに空の untitled ファイルが作られる**  
A: キーボードショートカットは「即時クリップ」モードで動作するため、1回目の呼び出し時に Web Clipper の初期化が間に合わず Obsidian のデフォルト保存先（保管庫直下）に空ファイルが作られる。2回目以降は正常に inbox に保存される。**推奨操作: 拡張アイコンをクリックして Clip ボタンを押す方法を使う**（こちらは1回目から正常動作）。キーボードショートカットを使う場合は vault ルートに残った空の untitled ファイルを手動削除してください。

**Q: wiki とarchive にあるのに inbox にファイルが残っている**  
A: Remotely Save の再同期で処理済みファイルが inbox に戻ることがある。次回バッチ実行（最大30分）で自動的に archive へ移動される。手動削除は不要。

**Q: Ctrl+Alt+I を押しても何も起きない**  
A: Windows はタスクトレイに緑の H アイコンがあるか確認。なければ `Start-Process "$env:USERPROFILE\Obsidian-Top\_product\scripts\inbox-hotkey.ahk"` を実行。Mac は Hammerspoon のハンマーアイコンを確認。

**Q: 同じファイルを2回 inbox に置いたら？**  
A: SHA-256 ハッシュで重複チェックされるため、2回目はスキップされます。

**Q: daily ノートが重複して作られる**  
A: `Alt+D` を押す前に同日の daily ノートが既に存在する場合、Templater が別ファイルを作ります。既存ファイルを開いて使ってください。

**Q: PDF の変換精度が低い**  
A: テキストが画像として埋め込まれた PDF（スキャン PDF）は MarkItDown では変換できません。テキスト形式の PDF のみ対応。

**Q: confidence が低い**  
A: 短い・構造のないノートは confidence が 0.65 になります。見出しや箇条書きを使うと 0.75 になります。

**Q: OneDrive / Dropbox / iCloud 等のクラウドストレージへの同期は？**  
A: Remotely Save（Obsidian プラグイン）が 5 分間隔で自動同期します。手動同期はリボンの雲アイコンをクリック。対応ストレージは Remotely Save の設定で選択可能。

---
