---
title: Mac をメイン環境にするセットアップ手順
type: onboarding
audience: 採用者 / 開発元
last_updated: 2026-05-12
related_bl: [BL-9]
---

# Mac をメイン環境にするセットアップ手順

本書は **Mac でバッチ実行も含めた本格運用**を行うための環境セットアップ手順です。Mac を「閲覧サブ」として使うだけなら、Remotely Save の OneDrive 同期だけで完結し、本書のステップは不要です。

---

## 前提

- macOS 13 (Ventura) 以降推奨
- Apple Silicon (M1+) / Intel いずれも可
- Homebrew がインストール済み（後述の手順 1 でインストール）
- インターネット接続あり
- Vault は `~/Obsidian-Top/` に Remotely Save 経由で同期済み（Win 側がマスター）

## マスター運用方針の前提

`_instance/master.json` に **どのマシンがマスターか** が記録されています。Mac をメイン化する際は、以下のいずれかを選びます:

| 選択肢 | 動作 | 推奨度 |
|---|---|---|
| **A. Win マスター継続、Mac はサブ** | バッチは Win、Mac は閲覧 + Obsidian-Inbox 投下 | ◎ 当面の推奨 |
| **B. Mac マスターに切替、Win サブ** | バッチは Mac、Win は閲覧専用に降格 | ○ 完全 Mac 移行時 |
| **C. 並行運用** | 両方でバッチ実行可（衝突リスクあり）| ✗ 非推奨 |

本書は **B（Mac マスター切替）** を最終ゴールとし、その手前の **A（Mac サブ）** までは必ず動作する前提でセットアップ手順を構成します。

---

## 全体フロー

```
[1] Homebrew + 基本ツール（claude / jq / pandoc 等）
       ↓
[2] claude CLI 認証（claude /login）
       ↓
[3] Vault 同期確認（Remotely Save → ~/Obsidian-Top/）
       ↓
[4] .command ファイル実行権限付与（chmod +x）
       ↓
[5] ~/Obsidian-Inbox/ ディレクトリ作成
       ↓
[6] 動作確認テスト（gateway / ingest を 1 件で実証）
       ↓
[7]（オプション）Mac マスター切替（_instance/master.json 更新）
```

---

## Step 1: Homebrew + 基本ツールのインストール

### 1-1. Homebrew

未インストールなら:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

インストール後、ターミナルを再起動するか以下を実行:

```bash
# Apple Silicon (M1+)
eval "$(/opt/homebrew/bin/brew shellenv)"

# Intel Mac
eval "$(/usr/local/bin/brew shellenv)"
```

### 1-2. 必須パッケージ

```bash
brew install jq coreutils pandoc shellcheck
```

| ツール | 用途 | 必須 |
|---|---|---|
| `jq` | Claude CLI の JSON 応答 parse | ◎ 必須 |
| `coreutils` | `gtimeout` を提供（タイムアウト処理） | ◎ 必須 |
| `pandoc` | 作業計画書 MD → HTML 変換 | ○ PDF 再生成時 |
| `shellcheck` | `.sh` 構文チェック | ○ 開発時 |

### 1-3. MarkItDown（PDF / docx / pptx 変換、オプション）

Win 版 ingest-batch は MarkItDown でバイナリを Markdown 化しますが、Mac 版 MVP は **テキスト .md のみ対応**です。バイナリも処理したい場合:

```bash
brew install pipx
pipx install markitdown
pipx ensurepath
```

注: Mac の `ingest-batch.sh` は markitdown 呼び出しが未実装です。バイナリは当面 Win で処理してください。

### 1-4. Claude CLI（公式）

```bash
brew install claude
# または npm 経由
npm install -g @anthropic/claude-cli
```

詳細: https://docs.claude.com/en/docs/claude-code/setup

---

## Step 2: claude CLI 認証

```bash
claude /login
```

ブラウザが開いて Anthropic / Claude アカウントでログイン。Max プラン契約していれば定額で `-p` モードが使えます。

確認:

```bash
echo "Hello" | claude -p
```

短いレスポンスが返ってくれば認証成功。

---

## Step 3: Vault 同期確認

### 3-1. Obsidian + Remotely Save の前提

Vault が `~/Obsidian-Top/` に降りていること、Remotely Save の `ignore paths` 設定が Win 側と一致していることを確認。

### 3-2. 基本ファイルの存在確認

```bash
ls ~/Obsidian-Top/CLAUDE.md
ls ~/Obsidian-Top/_planning/specs/01-overview.md
ls ~/Obsidian-Top/_product/scripts/
ls ~/Obsidian-Top/actions/
```

すべて存在すれば同期 OK。

### 3-3. Vault パス記録

本書では Vault を `~/Obsidian-Top/` 前提で記述します。別のパスを使うなら、各スクリプトは `BASH_SOURCE` 起点でパス解決するため動作します。

---

## Step 4: .command ファイル実行権限付与

Remotely Save 経由で同期されるとファイルの実行属性 (`+x`) が落ちます。一度だけ実行:

```bash
cd ~/Obsidian-Top
chmod +x actions/*.command
chmod +x _product/modules/ingest/scripts/*.sh
chmod +x _product/modules/rules-mirror/mac/*.sh
chmod +x _product/scripts/*.sh
```

確認:

```bash
ls -l actions/*.command
# -rwxr-xr-x ... 1-ingest.command  ← x が立っていれば OK
```

### 4-1. Gatekeeper 警告への対処

初回ダブルクリック時、macOS が「開発元未確認」と警告することがあります:

1. **システム設定 → プライバシーとセキュリティ → セキュリティ**
2. 「`X-xxx.command` はブロックされました」の右の **「このまま開く」** をクリック
3. 認証ダイアログで承認

または、ターミナル起動で直接実行する方が手早い:

```bash
~/Obsidian-Top/actions/1-ingest.command
```

---

## Step 5: ~/Obsidian-Inbox/ ディレクトリ作成

Mac から Vault に投入したいファイルを置く場所:

```bash
mkdir -p ~/Obsidian-Inbox
```

ここに投下したファイルは `1-ingest.command` の Stage 1 (gateway-watch) で `~/Obsidian-Top/raw/inbox/` に転送されます。

---

## Step 6: 動作確認テスト

### 6-1. ダミーファイル投入

```bash
cat > ~/Obsidian-Inbox/test-mac-ingest.md << 'EOF'
# Mac セットアップ動作確認

本ノートは Mac 版 ingest-batch.sh の動作確認用です。

## 内容

- Mac で 1-ingest.command を初めて実行
- gateway → ingest → image-ocr の 3 段がすべて動くことを確認

EOF
```

### 6-2. 1-ingest.command 実行

ターミナルから:

```bash
~/Obsidian-Top/actions/1-ingest.command
```

期待出力:

```
=== 1-ingest manual run (Mac) ===
--- Stage 1: gateway-watch ---
gateway-watch: 1 file(s) moved to inbox.
--- Stage 2: ingest-batch ---
processing: test-mac-ingest.md
  -> wiki/atomic/insights/Mac セットアップ動作確認.md
=== ingest-batch done: ok=1 quarantine=0 skip=0 dup=0 ===
--- Stage 3: image-ocr ---
処理対象の画像が見つかりませんでした。
```

### 6-3. 結果確認

```bash
ls ~/Obsidian-Top/wiki/atomic/insights/Mac*
cat ~/Obsidian-Top/log.md | tail -5
```

`wiki/atomic/insights/Mac セットアップ動作確認.md` が生成され、frontmatter に `tags`、`summary`、`confidence`、`review_status` が入っていれば成功。

### 6-4. テストデータ片付け

```bash
rm ~/Obsidian-Top/wiki/atomic/insights/Mac*
rm ~/Obsidian-Top/raw/archive/$(date +%Y-%m)/test-mac-ingest.md
```

---

## Step 7: マスター / サブ モード切替（重要）

`setup-mac.command` 初回起動時に **M / S / Q プロンプト** が出ます:

- **M = Master**: このマシンを主系（バッチ実行可能）に
- **S = Sub**: このマシンを副系（閲覧専用、`actions/` にランチャー無し）に
- **Q = Quit**: モード選択をスキップ（後で `switch-to-master.command` / `switch-to-sub.command` で設定）

### 7-1. 自動セットアップ

setup-mac.command の中で以下が順次実行されます:

1. **`setup-new-device.sh` 自動実行**（2026-05-14 改修済み）:
   - 必要ディレクトリ作成（raw/, wiki/, evolution/ 等 25 個）
   - 各種スクリプトに実行権限付与（chmod +x）
   - **`_instance/` が未存在の場合、`_product/templates/_instance-init/` から初期テンプレート自動コピー**:
     - `_instance/master.json`（プレースホルダー版）
     - `_instance/プラグイン定義書.md`（空テンプレ）
     - `_instance/modules/periodic-review/README.md`
   - 既存ユーザー（`_instance/` がある場合）は `-d` 判定で **触らない**
   - グローバル `~/.claude/CLAUDE.md` への Vault 必読パッチ
2. **M/S/Q プロンプトに応じて apply-master-mode.sh / apply-sub-mode.sh を実行**:
   - **Master 選択時**: `_instance/master.json` を自デバイスに更新、`_product/launchers/mac/*.command` を `actions/` にコピー、`operations-menu-master-mac.{md,ja.md}` を `actions/operations-menu.{md,ja.md}` に配置
   - **Sub 選択時**: `actions/*.bat / *.command` を全削除、`operations-menu-sub.{md,ja.md}` を配置（`master.json` は変更しない）

### 7-2. 後から切り替える場合

Vault ルートで:

```bash
~/Obsidian-Top/switch-to-master.command   # マスター化
~/Obsidian-Top/switch-to-sub.command      # サブ化
```

確認プロンプト → apply-{master,sub}-mode.sh を呼ぶ。冪等。

### 7-3. Win 側との整合（Mac マスター化時）

Win 側で:

```cmd
C:\Users\<user>\Obsidian-Top\switch-to-sub.bat
```

これで Win 側 `actions/` がクリアされ、Win での誤実行が物理的に不可能になります。

加えて Remotely Save の **Sync Direction を Increment-pull** に変更（Win → クラウド方向を遮断）。

### 7-4. `actions/` の Remotely Save ignore

Win/Mac 両側の Remotely Save 設定で **「Regex of paths to ignore」** に以下を追加:

```
^actions($|/)
```

理由: `actions/` は各デバイスでローカル管理（マスター/サブで内容が異なる）。同期すると競合発生。


---

## 既知の制約と次のステップ

### Mac 対応状況（2026-05-12 全モジュール .sh 移植完了）

| 項目 | 状態 | 備考 |
|---|---|---|
| `.md` テキスト ingest | ✓ | gateway-watch / ingest-batch |
| 画像 OCR (BL-8) | ✓ | image-ocr.sh |
| タグ遡及付与 (BL-29) | ✓ | tags-backfill.sh |
| MarkItDown 変換 (PDF/docx/pptx) | △ Mac は未実装 | バイナリは Win で処理推奨 |
| BL-21 ADR テンプレ適用 | △ 簡略版 | decisions に `type: adr` 付与のみ、詳細抽出は Win |
| BL-24 本文要約・key_points | △ 簡略 summary のみ | 詳細抽出は Win |
| BL-28 ADR セクション抽出 | △ Win 版で実施 |
| BL-34 多言語翻訳ブロック | △ `original_language` のみ frontmatter 付与 | 翻訳本文挿入は Win |
| wikilink-batch (BL-27) | ✓ | wikilink-batch.sh（事前フィルタ + Claude スコアリング + 双方向）|
| auto-review-needs-review (BL-19) | ✓ | auto-review-needs-review.sh |
| quarantine-review (BL-37) | ✓ | quarantine-review.sh |
| periodic-review (BL-19/27/35) | ✓ Mac | summary/details 生成は対応、focused サマリ未実装は Win 推奨 |
| comment-scan | ✓ | comment-scan.sh（検出のみ、--apply 実処理は Win 版）|
| atomic-to-systemic | △ 提案ロジックは Win 版に委譲、Mac は approved 数列挙 |
| new-domain-suggester | ✓ | new-domain-suggester.sh |
| output-manage | ✓ | output-manage.sh（meta テンプレ自動生成）|
| lint-check | ✓ | lint-check.sh（bash -n + shellcheck + jq）|
| generate-pdf | ✓ | generate-pdf.sh（pandoc + Chrome ヘッドレス、ASCII ステージング）|
| build-distribution | ✓ | build-distribution.sh（_product + _onboarding + actions の zip 化）|
| git-daily-commit | ✓ | git-daily-commit.sh |
| notify-toast | ✓ | notify-toast.sh（osascript 経由 Notification Center）|
| detect-and-patch-claudemd | ✓ | detect-and-patch-claudemd.sh |
| enable-modules | ✓ | enable-modules.sh |
| setup-new-device | ✓ | setup-new-device.sh |
| rules-mirror | ✓ | mac/rules-mirror-pull.sh（既存）|

### .command ランチャー

Win .bat に対応する Mac .command を `actions/` 配下に配置済み:
- 1-ingest / 2-wikilink / 3-atomic-to-systemic / 5-comment-scan / 7-output / 8-rules-mirror / 9-lint
- A-periodic-review / B-git-commit / C-gateway / D-new-domain-suggester / E-auto-review / E2-quarantine-review / F-tags-backfill / G-image-ocr

### 推奨運用

- **Mac サブ運用**: 引き続き Win マスターで全バッチ実行、Mac は閲覧 + Obsidian-Inbox 投下
- **Mac メイン運用**: 上記 Step 7 で `_instance/master.json` を更新後、Mac で全 17 ランチャーを使用可能
- **詳細機能を要するバッチ**は Win 版を優先（atomic-to-systemic / periodic-review の詳細パターン抽出など）

### Mac と Win 版の差分（参考）

- ingest-batch: Mac はテキストのみ、Win は MarkItDown でバイナリも対応
- periodic-review: Mac は summary/details 生成までで完結、Win は focused プロンプト (Claude による「今月のレビュー 3 件のみ」)・rules-proposals (BL-19 feature B) を生成
- atomic-to-systemic: Mac は候補列挙、Win は詳細提案を Claude で生成

---

## トラブルシューティング

### `command not found: claude`

PATH に claude CLI が入っていない。Step 1-4 を再確認、または:

```bash
which claude
```

未インストールなら再インストール。

### `permission denied` on `.command`

`chmod +x` 漏れ。Step 4 を再実行。

### `gtimeout: command not found`

`brew install coreutils` 漏れ。再インストール。

### Claude CLI が `Authentication required` を返す

`claude /login` で再認証。

### `jq: command not found`

`brew install jq` 漏れ。

### Vault が `~/Obsidian-Top/` に降りていない

Remotely Save の同期未完了。Obsidian を開いて Remotely Save の Sync を手動実行。Abort Sync 閾値を一時的に大きく（99999）して再試行。

---

## 参照

- 作業計画書: `_planning/specs/05-operations.md` §5.1 同期・書込原則、§5.3 バッチ運用
- 機密情報ポリシー: `_product/policies/機密情報ポリシー.md`
- AI agent セキュリティ: `workspace/projects/AI-agent-security/ガイドブック.md`
- Mac 版スクリプト一覧: `_product/scripts/*.sh` / `_product/modules/ingest/scripts/*.sh`
- Win 版との対応表: 本書の「既知の制約」セクション参照
