# Vault Archivist

> **あなたが知識を集め、整理し、増幅するのを助ける AI エージェント。**

[![License](https://img.shields.io/badge/license-PolyForm--Noncommercial--1.0.0-blue.svg)](LICENSE.md)
[![Version](https://img.shields.io/badge/version-1.0.0-green.svg)](https://github.com/vault-archivist/vault-archivist/releases)
[![Languages](https://img.shields.io/badge/languages-🇬🇧%20EN%20|%20🇯🇵%20JA-orange.svg)](README.md)

**Languages: [🇬🇧 English](README.md) | 🇯🇵 日本語**

---

> **散らかった記録を、AI セカンドブレインへ。**

## Vault Archivist ってなに？

知識が増えるほど、こんな困りごとが大きくなりませんか?

- **情報がバラバラ**: メモ、ブックマーク、PDF、ChatGPT/Claude の対話履歴が別々の場所に散らばっている
- **AI との対話が使い捨て**: 昨日 AI と話して得た良いアイデア、もう見つからない
- **検索しても出てこない**: キーワードを覚えていないと辿り着けない
- **整理する時間がない**: 「あとで整理」の山がどんどん大きくなる
- **チームに渡せない**: 個人ナレッジを共有する仕組みがない

**Vault Archivist** はこれらを解決するために作られた **パーソナル AI エージェント** です。あなたの知識を捕まえ、整理し、呼び戻す — その手間を AI が代わりに引き受けます。あなたの本物の脳は「考えること」に集中できます。

## 何をしてくれるの？

| あなたがすること | Vault Archivist がしてくれること |
|---|---|
| `~/Obsidian-Inbox/` に **ファイルを置く**（Web 切り抜き、スクショ、音声メモ、文書）| 自動で分類、タグ生成、適切な場所に保存 |
| **Claude と会話する** | 過去の知識が自動的に文脈に入る — AI があなたの蓄積を覚えている |
| **「あの X の記事どこだっけ」** | タイトルを忘れても見つかる — AI のセマンティック検索 |
| **手動メンテをやめる** | 月次レビューで AI が「要確認」項目を抽出、ルーティン整理は AI 任せ |
| **Mac と Windows を行き来する** | Master/Sub モードでデバイス間を同期 |

## 仕組み

Vault Archivist は 3 つの基盤の上に作られています:

1. **Obsidian** をローカル知識ヴォルトに（あなたのファイル、あなたのマシン、SaaS ロックイン無し）
2. **Claude Code** を AI エージェントに（バックグラウンドで整理・要約・呼び戻し）
3. **Remotely Save** をクロスデバイス同期層に（OneDrive / S3 / WebDAV）

### 知識のライフサイクル

```
[投入] ~/Obsidian-Inbox/         なんでも放り込む
   ↓ ingest バッチ（AI が分類）
[アトミック層] wiki/atomic/        1 ファイル = 1 つの知識
   ↓ AI が関連付ける
[体系的層] wiki/systemic/          本の章のようにドメイン整理
   ↓ Q&A
[活用] Claude との対話、成果物生成
```

### 10 のモジュール構成

Vault Archivist は 9 のモジュール（必須 3 + 任意 6）で構成。必要なものだけ使えます:

- **core / ingest / launchers**（必須）: ファイル取込、frontmatter 生成、バッチ UI
- **wikilink / atomic-to-systemic**（知識構造化）
- **obsidian-comments / periodic-review**（品質管理）
- **output-mgmt / rules-mirror**（ワークフロー & マルチデバイス）

詳細は [_docs/architecture.ja.md](_docs/architecture.ja.md) を参照。

## クイックスタート

### macOS

1. 最新の [Release](https://github.com/vault-archivist/vault-archivist/releases) ページから **Source code (zip)** をダウンロード（GitHub 自動生成アーカイブ — 別途 build 不要）
2. ホームフォルダに展開（例: `~/Vault-Archivist/`）
3. `_onboarding/setup-mac.command` をダブルクリック → プロンプトで **M（Master）** を選択
4. 依存ツール導入: `brew install jq coreutils pandoc shellcheck`
5. Claude CLI 認証: `claude /login`
6. Obsidian を開き「フォルダを Vault として開く」→ `~/Vault-Archivist/` を選択
7. Remotely Save プラグインを導入 → OneDrive（または他クラウド）に接続
8. `.md` ファイルを `~/Obsidian-Inbox/` に置き、Obsidian 内で `actions/1-ingest.command` をクリック
9. 完了 — Vault Archivist があなたの最初の知識を捕えました

### Windows

1. Release ページから **Source code (zip)** をダウンロード（GitHub 自動生成アーカイブ）
2. `C:\Users\[username]\Vault-Archivist\` に展開
3. `_onboarding/setup-windows.bat` をダブルクリック → **M（Master）** を選択
4. Claude Code を npm でインストール: `npm install -g @anthropic-ai/claude-code`
5. 認証: `claude /login`
6. Obsidian を開き「フォルダを Vault として開く」→ 展開フォルダを選択
7. Remotely Save プラグインを導入 → OneDrive に接続
8. ファイルを `%USERPROFILE%\Obsidian-Inbox\` に置き、`actions/1-ingest.bat` をクリック
9. 完了

詳細セットアップ: [_onboarding/SETUP.ja.md](_onboarding/SETUP.ja.md) — クイックスタート / OS 別ガイド / プラグイン / AI ツール統合のメニュー

## ライセンス

Vault Archivist は **PolyForm Noncommercial License 1.0.0** で配布されます（[LICENSE.md](LICENSE.md)）。

- ✅ **個人利用、教育、研究、非営利団体は無料**
- ✅ 改変・再配布は同ライセンス継承で可
- ❌ 商用利用は別途ライセンスが必要

### 商用利用のお問い合わせ

商用導入、組織展開、別ライセンス交渉については以下までご連絡ください:

📧 **`hello.vault.archivist@gmail.com`**

## サポート & コミュニティ

- **Issues**: [GitHub Issues](https://github.com/vault-archivist/vault-archivist/issues) — バグ報告・機能要望
- **Discussions**: [GitHub Discussions](https://github.com/vault-archivist/vault-archivist/discussions) — Q&A、Tips、Showcase
- **Sponsor**: [GitHub Sponsors](https://github.com/sponsors/vault-archivist) — Vault Archivist が役立ったら

## ロードマップ

技術ロードマップとモジュール依存関係は [_docs/architecture.ja.md](_docs/architecture.ja.md) を参照。

## 謝辞

Vault Archivist は以下の素晴らしいツールに支えられています:
- [Obsidian](https://obsidian.md/) — ローカルファースト知識管理
- [Claude Code](https://docs.claude.com/en/docs/claude-code) — AI エージェント SDK
- [Remotely Save](https://github.com/remotely-save/remotely-save) — クロスクラウド同期

---

**Vault Archivist** — 散らかった記録を、AI セカンドブレインへ。
