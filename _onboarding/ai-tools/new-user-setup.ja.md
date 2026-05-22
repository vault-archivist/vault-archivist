# 新規ユーザー向けセットアップガイド（Claude 自動化版）

**対象**: 本 Second Brain システムを新たに自分の環境に導入したいユーザー
**方針**: 手作業を最小化。Claude Code に対話しながら自動実行させる
**所要時間目安**: 手動 GUI 操作 30 分 + Claude 自動実行 10 分

---

## 概要

このセットアップは 2 層に分かれる。

| 層 | 内容 | 誰がやるか |
|---|------|----------|
| **手動 GUI 層** | アプリインストール・OAuth 認証・Obsidian プラグイン操作 | ユーザー自身 |
| **自動化層** | 設定ファイル生成・CLAUDE.md 配置・動作確認（MCP 接続は任意） | Claude Code が実行 |

> **MCP filesystem 接続について**: Claude Code（CLI）と Claudian（Obsidian プラグイン）は内蔵ツールで Vault を直接読み書きするため MCP 不要。**Claude Desktop App の Cowork / Chat 機能** から Vault に書き込みたい場合のみ MCP セットアップ（advanced）が必要。本ガイドの Step 2-3 はこの advanced セットアップを含むため、必要に応じて実施を判断してください。

---

## Phase A: 手動 GUI 操作（先に完了させる）

### A-1. 必須アプリのインストール

**Windows:**
```powershell
winget install --id Obsidian.Obsidian --accept-source-agreements --accept-package-agreements
winget install --id Anthropic.Claude --accept-source-agreements --accept-package-agreements
winget install --id OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
```

**Mac:**
```bash
brew install --cask obsidian
brew install --cask claude
brew install node
```

**iOS:** App Store から「Obsidian - Connected Notes」をインストール

### A-2. Obsidian で Vault を開く

1. Obsidian を起動 → **「Open folder as vault」**
2. `~/Obsidian-Top/`（Mac）または `C:\Users\{username}\Obsidian-Top\`（Windows）を指定
3. 空の Vault として開く（中身は後で同期）

### A-3. Remotely Save プラグインと OneDrive 認証

Obsidian Settings → Community plugins → Browse → `Remotely Save` をインストール・有効化

**⚠ 重要: Auth の前に以下の Advanced Settings を先に設定すること（v1.7 教訓）**

Advanced Settings:
- Sync Direction: `Incremental Pull And Delete`
- Abort Sync If Modification Above Percentage: `100`
- Sync _ Files Or Folders: `Enable`
- Sync Config Dir: `Enable`

その後 Auth → 個人 OneDrive アカウントで認証

### A-4. OneDrive フォルダ名確認

https://onedrive.live.com でルートに `Apps`（英字）フォルダがあることを確認。
`アプリ` と表示されていたら英字にリネーム（日本語ロケール環境での既知問題）。

### A-5. Claude Code のインストールとログイン

```bash
npm install -g @anthropic-ai/claude-code
claude login   # ブラウザで Anthropic アカウント認証
```

---

## Phase B: Claude Code に自動実行させる

Phase A が完了したら、ターミナルで Vault ディレクトリを開いて Claude Code を起動し、以下のプロンプトを貼り付けるだけ。

```bash
cd ~/Obsidian-Top      # Mac
cd %USERPROFILE%\Obsidian-Top   # Windows PowerShell
claude
```

### Claude Code に貼り付けるセットアップ指示プロンプト

---

```
あなたは私の Second Brain システム（Obsidian × Claude）の新規デバイスセットアップを担当します。
以下の手順を順番に自動実行してください。各ステップ完了後に結果を報告し、次に進んでください。

## あなたが実行すべきタスク

### 1. Remotely Save 初回同期（OneDrive からダウンロード）
- Obsidian はすでに起動済み・Remotely Save 導入済みの前提
- ユーザーに「Obsidian の雲アイコンをクリックして初回同期を実行してください」と指示
- 同期完了の確認をユーザーに求める
- 同期後: Advanced Settings → Sync Direction を `Bidirectional`、Abort を `50` に戻すよう指示

### 2. MCP サーバー登録（Claude Code 用、**Optional / 通常不要**）

> **このステップは原則スキップしてください**。Claude Code は内蔵 Read/Write/Edit/Bash ツールで Vault を直接操作するため、MCP filesystem は不要。本ステップが意味を持つのは MCP 経由のアクセス方法を明示的に強制したい特殊用途のみ。

スキップする場合: ユーザーに「Step 2 はスキップしました（Claude Code は MCP 不要）」と報告し Step 3 へ。

実施する場合のみ:
- OS を判定して npx のフルパスを確認:
  - Mac: `which npx` を実行
  - Windows: `where npx` を実行
- `claude mcp add -s user obsidian-wiki -- {npxフルパス} -y @modelcontextprotocol/server-filesystem {Vaultパス}` を実行
- `claude mcp list` で Connected を確認

### 3. Claude Desktop MCP 設定ファイル作成（**Optional / Cowork/Chat 利用時のみ**）

> **このステップは Claude Desktop App の Cowork / Chat 機能から Vault に書き込みたい場合のみ実施**。
> - Claude Desktop は読むだけ・コピペ運用で OK の場合 → スキップ
> - Cowork / Chat から「これ保存」で Vault 自動書込を望む場合 → 実施

スキップする場合: ユーザーに「Step 3 はスキップしました（MCP 未設定の場合 Desktop Chat はコピペ運用）」と報告し Step 4 へ。

実施する場合のみ:
- OS を判定して設定ファイルパスを決定:
  - Mac: `~/Library/Application Support/Claude/claude_desktop_config.json`
  - Windows 通常版: `%APPDATA%\Claude\claude_desktop_config.json`
  - Windows MSIX版: `%LOCALAPPDATA%\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Roaming\Claude\claude_desktop_config.json`
  - MSIX判定: 上記パスが存在するか確認し、存在する方を使う
- 既存ファイルがあれば `mcpServers` ブロックのみ追記（既存の `preferences` は保持）
- なければ `mcpServers` のみで新規作成
- 「Claude Desktop を再起動してください」とユーザーに指示

### 4. グローバル CLAUDE.md の配置
- `~/.claude/CLAUDE.md`（Mac）または `%USERPROFILE%\.claude\CLAUDE.md`（Windows）に以下の Vault 参照ブロックを追記（既存内容は保持）:

```markdown
## 知識基盤: Second Brain (LLM-Wiki)

- **Vault Path**: {Vaultの絶対パス}
- 質問時はまず Vault の `index.md` を参照すること
- 詳細ルール: {Vaultパス}/CLAUDE.md
```

### 5. master.json の更新
- `_instance/master.json` の `current_master` を現在のホスト名・OS・日時に更新

### 6. 動作確認
- `_instance/master.json` を Read ツールで読んで内容を表示（Claude Code 内蔵 Read で OK、MCP 不要）
- `index.md` を読んで Vault 構造を確認
- Step 3 を実施した場合のみ: 「Claude Desktop を再起動して、新しいチャットで『_instance/master.json の内容を教えて』と確認してください」と指示

### 7. log.md に記録
- 今回のセットアップ完了を log.md に記録

以上が完了したら「セットアップ完了」と報告してください。
```

---

## Phase C: 確認チェックリスト

Claude が完了報告したら以下を手動確認:

- [ ] Obsidian ファイルツリーに `_product/`、`_instance/`、`_planning/`、`raw/`、`wiki/` が見える
- [ ] Claude Code を起動して `Read _instance/master.json` が成功する（MCP 不要）
- [ ] `_instance/master.json` に自分のホスト名が記録されている
- [ ] (Step 2 実施時のみ) `claude mcp list` で obsidian-wiki が `✓ Connected`
- [ ] (Step 3 実施時のみ) Claude Desktop 再起動後、Cowork / Chat で Vault を読み書きできる

---

## iOS 追加セットアップ（任意）

iOS での閲覧・inbox 書き込みが必要な場合は別手順書を参照:
→ `_onboarding/platform/ios-initial-setup.ja.md`

---

## トラブルシューティング

| 症状 | 原因 | 対処 |
|------|------|------|
| MCP Failed to connect（Mac） | Homebrew npx のフルパスが必要 | `which npx` でパス確認→フルパスで再登録 |
| MCP settings.json に mcpServers 追加できない | settings.json はスキーマ検証で拒否 | `claude mcp add` コマンドを使う（~/.claude.json に保存）|
| Remotely Save 同期後ファイルが消える | Bidirectional + 外部操作の同時実行 | Incremental Pull And Delete で同期→Bidirectional に戻す |
| iOS 同期後ファイルが見えない | Sync Direction が Push にリセットされた | Disable→Enable 後に Sync Direction を再確認 |
| .ps1 エンコーディングエラー | 日本語コメント含む .ps1 を PowerShell -File で実行 | Claude Code に直接実行させるか UTF-8 BOM で再保存 |
| Claude Desktop MCP が動かない（Windows） | MSIX 版は設定パスが異なる | %LOCALAPPDATA%\Packages\Claude_pzs8sxrjxfjjc\LocalCache\Roaming\Claude\ を確認 |

---

## 更新履歴

| 日付 | 変更 |
|------|------|
| 2026-04-20 | 初版作成（Claude 自動化版、実機知見反映）|
| 2026-05-14 | Step 2/3 を Optional 化（Claude Code は MCP 不要、Desktop MCP は Cowork/Chat 利用時のみ）。Step 6 動作確認を Read ツール経由に変更 |
