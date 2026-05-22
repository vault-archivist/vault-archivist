# Vault Archivist — クイックスタート（30 分）

> **Languages: [🇬🇧 English](quickstart.md) | 🇯🇵 日本語**

ゼロから AI 分類された最初の知識ノートまで **30 分** で到達するガイドです。お使いの OS の手順に従ってください。

---

## 達成できること

このガイドを終えると:
1. ✅ Vault Archivist がマシンに導入されている
2. ✅ Obsidian が Vault Archivist を Vault として認識
3. ✅ Claude Code CLI 認証完了
4. ✅ Master/Sub モード設定済み
5. ✅ 最初のファイルが AI パイプラインを通過
6. ✅ クロスデバイス同期準備完了（任意）

## 前提条件

| 項目 | 必須 | 補足 |
|---|---|---|
| **macOS**（12 以降）または **Windows**（10/11） | ✅ | Linux 対応は今後 |
| **Obsidian** | ✅ | <https://obsidian.md/> — 無料、~150 MB |
| **Claude アカウント** | ✅ | <https://claude.ai/> — Max プランまたは従量課金 |
| **ディスク容量** | ~500 MB | Vault + Claude CLI + 依存ツール |
| **クラウドストレージ**（OneDrive、Dropbox 等） | 任意 | マルチデバイス同期する場合のみ |

## Claude との会話チャンネル

Vault Archivist は **3 種** の Claude インタフェースに対応。お好みで選んでください:

| インタフェース | 「Vault に保存して」動作 | セットアップ |
|---|---|---|
| **Claude Code（CLI）** | ✅ 内蔵 Read/Write でネイティブ動作 | 必須（本ガイド） |
| **Claudian（Obsidian プラグイン）** — Obsidian 内利用に推奨 | ✅ Vault 内で動作するためネイティブ | [setup-claudian.md](setup-claudian.md) 参照 |
| **Claude Desktop App**（Chat / Cowork） | ⚠️ デフォルトはコピペ運用、advanced で MCP filesystem を設定すれば直接書込可 | [ai-tools/new-user-setup.ja.md](ai-tools/new-user-setup.ja.md) Step 3 参照 |

3 つを併用可能です。本 30 分クイックスタートでは **CLI** ルートが最短です。

---

## Step 1: Vault Archivist のダウンロード（5 分）

1. [Releases](https://github.com/vault-archivist/vault-archivist/releases) ページへ
2. `Vault-Archivist-v1.0.0.zip`（最新版）をダウンロード
3. フォルダに展開:
   - **macOS**: `~/Vault-Archivist/`
   - **Windows**: `C:\Users\[username]\Vault-Archivist\`

## Step 2: 前提ツールの導入（10 分）

### Obsidian（必須）

公式サイト <https://obsidian.md/> からインストールしてください（無料、~150 MB）。

### Claude Code CLI（必須）

公式ガイド: <https://docs.claude.com/en/docs/claude-code> を参照してください。要約手順:

**macOS**:
```bash
# Homebrew 未導入なら先に <https://brew.sh/> から導入
brew install --cask claude          # または: npm install -g @anthropic-ai/claude-code
brew install jq coreutils pandoc    # Vault Archivist のバッチが依存
```

**Windows**:
```powershell
# Node.js を https://nodejs.org/ から先にインストール
npm install -g @anthropic-ai/claude-code
```

詳細手順とトラブルシュートは [_onboarding/platform/setup-mac-main.ja.md](platform/setup-mac-main.ja.md) (Mac) / [_onboarding/platform/windows-initial-setup.ja.md](platform/windows-initial-setup.ja.md) (Windows) を参照してください。

## Step 3: Claude 認証（2 分）

Terminal / PowerShell で:

```bash
claude /login
```

OAuth プロンプトに従ってください。「Logged in as <your-email>」と表示されれば完了です。

## Step 4: セットアップ実行（5 分）

### macOS

1. Finder で `~/Vault-Archivist/` を開く
2. `_onboarding/setup-mac.command` を右クリック → **開く**（セキュリティ確認は初回のみ）
3. プロンプトで **M（Master）** を選択
4. セットアップ完了まで待つ（約 30 秒）

### Windows

1. Explorer で `C:\Users\[username]\Vault-Archivist\` を開く
2. `_onboarding/setup-windows.bat` をダブルクリック
3. プロンプトで **M（Master）** を選択
4. セットアップ完了まで待つ

## Step 5: Obsidian を開く（3 分）

1. Obsidian を起動
2. **「フォルダを Vault として開く」** をクリック
3. `Vault-Archivist` フォルダを選択
4. プロンプトで Vault を信頼
5. マルチデバイス同期する場合は **Remotely Save** プラグインを導入:
   - Settings → Community plugins → Browse → "Remotely Save" → Install + Enable
6. Remotely Save をクラウド（OneDrive 推奨）に接続

## Step 6: 最初の ingest（5 分）

1. Finder/Explorer で `~/Obsidian-Inbox/`（自動作成済み）を開く
2. フォルダに `.md` ファイルを置く。例:
   ```markdown
   # テストノート
   Vault Archivist 用の最初の知識ノートです。
   ```
3. Obsidian で `actions/operations-menu.ja.md` を開く
4. **1-ingest** の「実行」リンクをクリック
5. ターミナルがポップアップして分類処理が走る
6. 約 10 秒後、`wiki/atomic/insights/`（または割り当てられたカテゴリ）を確認
7. 自動生成された frontmatter（タグ、サマリ、キーポイント）付きでノートが配置されています

🎉 **おめでとうございます。** Vault Archivist が最初の知識を捕まえました。

---

## 次のステップ

### 他のアクションを試す

`actions/operations-menu.ja.md` で他のバッチも:
- **2-wikilink** — アトミックノート間のリンク構築
- **A-periodic-review** — 月次レビュー（サマリレポート生成）
- **3-atomic-to-systemic** — atomic ノートを体系的知識へ昇格

### マルチデバイス設定

Mac と Windows の両方で使いたい? [_onboarding/setup-mac-メイン環境.md](setup-mac-メイン環境.md) で Remotely Save 経由のフル設定を参照。

### 推奨プラグインの導入

- **Claudian** — Obsidian 内で Claude と対話、Vault 文脈付き: [setup-claudian.md](setup-claudian.md)
- **Dataview** — 動的テーブルとクエリ: [setup-dataview.md](setup-dataview.md)
- **Mindmap Nextgen** — ノート階層の可視化: [setup-mindmap-nextgen.md](setup-mindmap-nextgen.md)

### ドキュメントを読む

- **アーキテクチャ概要**: [_docs/architecture.ja.md](../_docs/architecture.ja.md)
- **マスター運用ポリシー**: [_product/policies/マスター運用ポリシー.md](../_product/policies/マスター運用ポリシー.md)
- **トラブルシューティング**: [troubleshooting.ja.md](troubleshooting.ja.md)

## トラブルシューティング（簡易版）

| 症状 | 確認 |
|---|---|
| `_onboarding/setup-mac.command` が "permission denied" | ダブルクリックではなく右クリック → 「開く」 |
| `claude` コマンドが見つからない | CLI インストール後に Terminal を再起動 |
| Ingest が何もしない | ~/Obsidian-Inbox/ にファイルがあるか、ターミナルでエラーを確認 |
| 他デバイスへ同期されない | Remotely Save 設定を確認、setup-mac-メイン環境.md 参照 |

詳細トラブルシューティング: [troubleshooting.ja.md](troubleshooting.ja.md)

## サポート

- **バグ報告 / 機能要望**: [GitHub Issues](https://github.com/vault-archivist/vault-archivist/issues)
- **Q&A・コミュニティ Tips**: [GitHub Discussions](https://github.com/vault-archivist/vault-archivist/discussions)
- **商用利用お問い合わせ**: <hello.vault.archivist@gmail.com>

---

**Vault Archivist へようこそ。一度捕まえれば、ずっと呼び出せる。**
