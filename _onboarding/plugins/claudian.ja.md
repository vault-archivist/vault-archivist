# Vault Archivist — Claudian セットアップ手順（BRAT 込み）

**用途**: 推奨プラグイン Claudian の導入と初期設定（前提となる BRAT のセットアップを含む）

> Claudian は Obsidian 内から Claude Code を呼び出すための主要連携プラグインです。Vault Archivist の「AI と対話して過去の知識を引き出す」体験の中心になります。
**対象**: ユーザー（Obsidian 内で Claude Code を使いたい場合）
**作成**: 2026-05-09

---

## 用途

Claudian は Obsidian 内で Claude Code CLI を起動するフルエージェント型プラグイン。Claude Code SDK を内蔵し、ファイル操作・bash コマンド実行・検索・マルチステップ作業をプラグイン UI から自律実行できる。Wiki 知識の参照と編集を Obsidian を離れずに行いたいユーザー向け。

Claudian は Obsidian Community Plugins には掲載されていない beta プラグインのため、**BRAT (Beta Reviewer's Auto-update Tool)** を介して導入する。本手順は BRAT のセットアップから含めて記述する。BRAT は Claudian 導入のための前提ツールであり、独立した推奨プラグインとしては扱わない。

## 前提

- 本 Vault が動作している（core モジュールが導入済み）
- Claude Code CLI がインストール済み（`claude --version` で確認）
- Claude Code CLI で Max プランの OAuth ログイン済み（ターミナルで `claude` 起動 → `/login`）。API キー利用は本手順の対象外

## 手順

### Step 1: BRAT インストール

1. Obsidian Settings → Community plugins → Browse
2. 検索窓に `BRAT` と入力
3. 作者 `TfTHacker` の **Obsidian42 - BRAT** をクリック
4. Install → Enable

### Step 2: BRAT 経由で Claudian 追加

1. Settings → 左サイドバーの「BRAT」を開く
2. `Beta Plugin List` セクションの **Add Beta Plugin** をクリック
3. 入力欄に `YishenTu/claudian` と入力
4. **Add Plugin** をクリック → 自動でダウンロードとインストールが進む
5. インストール完了後、Settings → Community plugins に戻り、Claudian の Enable トグルを ON

### Step 3: Claudian 初期設定

Settings → 左サイドバーの「Claudian」を開く。タブは「一般 / Claude / Codex」の 3 構成。Codex タブは OpenAI Codex CLI 用で本手順では未使用。

「Claude」タブで以下を設定:

| セクション | 項目 | 推奨値 |
|---|---|---|
| Setup | Language | 日本語 |
| Setup | Claude CLI パス | 空（自動検出、`which claude` / `where claude` で解決）|
| Security | Safe mode | `acceptEdits` |
| Security | ユーザー Claude 設定読み込み（`~/.claude/settings.json`）| ON |
| Models | Opus 1M コンテキストウィンドウ | OFF |
| Models | Sonnet 1M コンテキストウィンドウ | OFF |
| Models | Custom models | `claude-opus-4-6`, `claude-opus-4-6[1m]`, `claude-opus-4-5-20251101`（必要に応じて追加）|

詳細は `_instance/プラグイン定義書.md` §6 を参照。

### Step 4: 動作確認

1. リボンの Claudian アイコン（または `Ctrl+P` → `Claudian: Open chat`）でチャット画面を開く
2. テストメッセージを送信し、応答が返ることを確認
3. 認証エラー `authentication_failed Not logged in · Please run /login` が出る場合: ターミナルで `claude` 起動 → `/login` → Max プラン OAuth で再認証

## 主要設定値（要約）

`_instance/プラグイン定義書.md` §6 と整合させること。設定値は両デバイスで同一に保つ（同台帳が Single Source of Truth）。

## デバイス間の同期挙動

| デバイス | 動作 |
|---|---|
| Win | プラグイン本体 (`.obsidian/plugins/claudian/`) を Remotely Save で同期。`data.json` は UI 一時状態 |
| Mac | 同上。Obsidian GUI のシェルとの PATH 差異により Claude CLI 自動検出が失敗する場合あり。失敗時は Claude CLI パス欄にフルパス指定 |
| iOS | デスクトップ専用機能（`isDesktopOnly: true`）のため非対応 |

**運用ルール**: 一方のデバイスで Claudian を使った直後にもう一方で使うと、Remotely Save の同期完了（5 分間隔）前のため Vault 状態が古い可能性がある。同期完了を待ってから操作すること。マスター PC 単一書き込み原則の例外運用となる点に留意。

## 参照

- 計画書: `_planning/specs/05-operations.md` §5.6 推奨プラグイン
- プラグイン台帳: `_instance/プラグイン定義書.md` §6 Claudian、§7 obsidian42-brat
- 関連ルール: `.claude/rules/wikilink.md`（wikilink-batch は Claudian ではなく PowerShell バッチで実装）
