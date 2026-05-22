# Vault Archivist — Obsidian Git セットアップ手順

**用途**: 推奨プラグイン Obsidian Git の導入と初期設定

> Obsidian Git は Vault 内 Git 操作の GUI です。Vault Archivist のマスター機（編集側）でローカル履歴管理に利用します。サブ機では原則無効化推奨。
**対象**: 開発元マスター PC（ユーザーの通常運用では非必須）
**作成**: 2026-05-09

---

## 用途

Obsidian Git は Vault 内の Git 操作（status / commit / pull / push）を Obsidian GUI から実行できるラッパー。本 Vault では **マスター PC のみ**で有効化する。開発元のローカル Git バージョン管理（`_planning/specs/05-operations.md` 運用ルール）と組み合わせて、`_product/` 配布物の改訂履歴を管理する用途を想定。リモートリポジトリは未設定（ローカル Git のみ）。

サブデバイス（マスター以外）で有効化する必要はない。複数デバイスで同時 commit するとマスター PC 単一書き込み原則に反するため、サブ側では Disable のままにする。

## 前提

- 本 Vault が動作している（core モジュールが導入済み）
- Vault ルートで `git init` 済み（マスター PC 側）
- Git がインストール済み（`git --version` で 2.30 以上推奨）

## 手順

1. Obsidian Settings → Community plugins → Browse
2. 検索窓に `Obsidian Git` と入力
3. 作者 `Vinzent` の **Obsidian Git** をクリック
4. Install → Enable
5. 設定画面に戻り、左サイドバーの「Obsidian Git」項目を開いて以下を設定

## 主要設定値

| 項目 | 推奨値 | 補足 |
|---|---|---|
| Vault backup interval (minutes) | 0（自動 backup を OFF）| 本 Vault は手動 commit 運用。誤コミット防止 |
| Auto pull interval (minutes) | 0 | リモート未設定のため不要 |
| Auto push interval (minutes) | 0 | 同上 |
| Commit message on auto backup/commit | デフォルト | 自動 commit を使わないため未使用 |
| List filenames affected by commit | ON | コミットメッセージにファイル名一覧を含める |
| Disable on this device | OFF（マスター PC のみ）/ ON（サブ） | 重要: サブデバイスでは ON にしてプラグインを実質無効化 |
| Show Status Bar | ON | コミット未済の変更件数が見える |

詳細は `_instance/プラグイン定義書.md` §4 を参照。

## 操作フロー（マスター PC 側）

1. サイドリボンの Git アイコン → `Open source control view` で変更ファイル一覧
2. 個別ファイルを Stage → Commit message を入力 → Commit
3. リモート連携が必要になった時点で、Settings → Obsidian Git → Authentication でリポジトリ URL と認証情報を追加

## デバイス間の同期挙動

| デバイス | 動作 |
|---|---|
| Win（マスター PC）| プラグイン本体・設定を Remotely Save で同期。Git 操作の実体はマスター PC のみで実行 |
| Mac（サブ）| プラグイン同期は受け取るが、Settings の `Disable on this device` を ON にして実質無効化 |
| iOS | デスクトップ専用機能（`isDesktopOnly: true`）のため、サイドバーから Git 操作は不可 |

## 参照

- 計画書: `_planning/specs/05-operations.md` 運用ルール、ローカル Git バージョン管理
- プラグイン台帳: `_instance/プラグイン定義書.md` §4
