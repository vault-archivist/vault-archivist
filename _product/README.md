# `_product/` — Vault Archivist 配布物（編集禁止）

**Vault Archivist** — Your AI agent that helps you capture, organize, and amplify your knowledge.

> Transforming everything you capture into your AI Second Brain.

## このフォルダと root README.md との違い（重要）

| ファイル | 対象読者 | 役割 |
|---|---|---|
| **Vault ルート `README.md` / `README.ja.md`** | GitHub 訪問者 / 採用検討者 | ランディングページ、ブランド訴求、Quickstart |
| **本ファイル `_product/README.md`** | 採用者（既に Vault を展開した人）| `_product/` サブツリーの内部説明、保護機構（§3.7.1 規約明文化）|

→ root README は「Vault Archivist とは何か」を訴求する **広報ドキュメント**、本ファイルは「`_product/` の中身は何か / なぜ編集禁止か / カスタマイズ経路」を伝える **運用ドキュメント**です。

## このフォルダの役割

`_product/` は **Vault Archivist の配布物 SSoT** です。Vault のコア機能を実現するポリシー、rules、テンプレート、スクリプト、モジュール一式を保持します。

**重要**: このフォルダ配下のファイルを **直接編集しないでください**。Vault Archivist のアップデートで上書きされ、変更が失われます。カスタマイズは `_instance/` 配下の override 経路を使ってください（詳細は後述）。

## 依存する Obsidian プラグイン（必須）

本配布物全体（core 機能）が前提とする Obsidian プラグイン:

| プラグイン | 役割 |
|---|---|
| **Templater** | テンプレート駆動のノート生成（daily / scratch / inbox-note 等）|
| **Custom File Explorer sorting** | `_sort.md` で定義したフォルダ順序の実現 |

マルチデバイス利用時は加えて **Remotely Save** が必須（rules-mirror モジュールおよびマルチデバイス同期の前提）。

推奨プラグイン（任意導入）と各プラグインのセットアップ手順は `_planning/specs/05-operations.md` §5.6「推奨プラグイン」、および `_onboarding/plugins/` 配下の各 setup-{plugin}.md を参照。

## カスタマイズしたい場合

| カスタマイズ対象 | 経路 |
|---|---|
| ポリシー（命名規則 / 機密ポリシー / 運用ルール）| `_product/policies/{ファイル名}` を `_instance/policies-override/{ファイル名}` にコピーして編集 |
| モジュール挙動（バッチスクリプト等）| `_product/modules/{module}/` を `_instance/modules/{module}/overrides/` にコピーして編集 |
| プラグイン定義書（ユーザー個別の導入台帳） | `_product/templates/プラグイン定義書テンプレート.md` をコピーして `_instance/プラグイン定義書.md` に記入 |

詳細: `.claude/rules/product-readonly.md` を参照。

## 構造

```
_product/
├── README.md                  ← このファイル
├── policies/                  横断: 命名規則 / 機密ポリシー / 運用ルール
├── rules/                     横断: .claude/rules/ の SSoT
├── templates/                 横断: 共有テンプレート（wiki-page / decision-record 等）
├── scripts/                   横断: 共有スクリプト（Invoke-ClaudeCli / lint-check / generate-pdf 等）
└── modules/                   機能モジュール（9 モジュール）
    ├── ingest/                必須: inbox → wiki/atomic 変換
    ├── wikilink/              任意: frontmatter related: 自動構築
    ├── atomic-to-systemic/    任意: F-C1f atomic → systemic 統合
    ├── rules-mirror/          任意: .claude/rules/ マスター → サブ単方向同期
    ├── output-mgmt/           任意: output/ ライフサイクル管理
    ├── obsidian-comments/     任意: @claude:* コメント駆動
    └── periodic-review/       任意: 定期レビュー支援（月次が代表例）
```

**注**: Obsidian プラグインは独立モジュールではなく、各モジュールの前提（Templater / Custom File Explorer sorting / Remotely Save）または推奨プラグイン（Dataview / Obsidian Git / Claudian / Mindmap Nextgen）として `_planning/specs/02-architecture.md` / `_planning/specs/05-operations.md` で管理する。Claude 入口別ガイド（CLI / Mobile / Desktop Projects）は `_onboarding/` 配下に配置。

## ユーザー向け read-only 属性化（任意）

`_product/scripts/protect-product.{ps1,sh}` を実行すると、`_product/` 配下に OS の read-only 属性が付与され、意図しない編集が OS レベルでブロックされます。

```powershell
# Windows
& "C:\Users\{user}\Obsidian-Top\_product\scripts\protect-product.ps1"
```

```bash
# Mac
~/Obsidian-Top/_product/scripts/protect-product.sh
```

解除も同スクリプトで可能（`-Unlock` オプション）。

## ライフサイクル

- **アップデート**: 開発元が `_product/` を更新したパッチを配布。ユーザーは受け取って上書き
- **`_instance/` は影響なし**: アップデート時、`_instance/` 配下のカスタマイズは保持される
- **互換性**: 開発元はメジャーバージョン跨ぎでの破壊的変更を最小化、`_planning/specs/06-backlog.md` / `_planning/specs/07-history.md` で予告

## 参照

- 設計: `_planning/specs/02-architecture.md`（アーキテクチャ全体）/ `_planning/specs/03-modules.md`（モジュール詳細仕様）
- ルール: `.claude/rules/product-readonly.md`
- ユーザー向けセットアップ: `_onboarding/platform/setup-mac-main.ja.md`（Mac）/ `_onboarding/platform/windows-initial-setup.ja.md`（Win）
- マスター運用ポリシー（マルチデバイス・アップデート手順）: `_product/policies/マスター運用ポリシー.md`
- ライセンス: [LICENSE.md](LICENSE.md)（PolyForm Noncommercial 1.0.0）
- 免責事項: [DISCLAIMER.md](DISCLAIMER.md)

## 連絡先

- **商用利用・組織導入のお問い合わせ**: `hello.vault.archivist@gmail.com`
- **バグ報告・機能要望**: GitHub Issues（リポジトリ公開後の URL を本配布物次版で記載）
- **コミュニティ**: GitHub Discussions（同上）
