# Vault Archivist への貢献

Vault Archivist にご興味をお持ちいただきありがとうございます。本ドキュメントは貢献方法を説明します。

**Languages: [🇬🇧 English](CONTRIBUTING.md) | 🇯🇵 日本語**

---

## 貢献の方法

| あなたが持っているもの | 投稿先 |
|---|---|
| 🐛 **バグ報告** | [Issue を開く](https://github.com/vault-archivist/vault-archivist/issues/new?template=bug-report.yml) → Bug Report テンプレート |
| ✨ **機能アイデア** | [Issue を開く](https://github.com/vault-archivist/vault-archivist/issues/new?template=feature-request.yml) → Feature Request テンプレート、または [Discussions › Ideas](https://github.com/vault-archivist/vault-archivist/discussions/categories/ideas) |
| ❓ **セットアップ・使い方・トラブルシューティングの質問** | [Discussions › Q&A](https://github.com/vault-archivist/vault-archivist/discussions/categories/q-a) |
| 🎉 **利用事例やワークフローの共有** | [Discussions › Show & Tell](https://github.com/vault-archivist/vault-archivist/discussions/categories/show-and-tell) |
| 💼 **商用利用・組織導入のご相談** | [Commercial Inquiry Issue](https://github.com/vault-archivist/vault-archivist/issues/new?template=commercial-inquiry.yml) または <hello.vault.archivist@gmail.com> |
| 🛡️ **セキュリティ問題** | <hello.vault.archivist@gmail.com> へ直接メール（公開 Issue は使わない） |

## 投稿前のチェック

1. **既存の [Issue](https://github.com/vault-archivist/vault-archivist/issues?q=is%3Aissue) と [Discussions](https://github.com/vault-archivist/vault-archivist/discussions) を検索** して重複を避けてください。
2. **[トラブルシューティングガイド](https://github.com/vault-archivist/vault-archivist/blob/main/_onboarding/troubleshooting.md)** を確認してください（セットアップ・同期・認証など）。
3. **[クイックスタートガイド](https://github.com/vault-archivist/vault-archivist/blob/main/_onboarding/quickstart.md)** で基本動作を確認してください。

## Pull Request

以下の Pull Request を歓迎します:

- **ドキュメント改善**（誤字・明確化・翻訳）
- **バグ修正**（再現手順が明確なもの）
- **小規模な機能拡張**（[アーキテクチャ](https://github.com/vault-archivist/vault-archivist/blob/main/_docs/architecture.md) と整合するもの）

**大規模な変更**（新規モジュール、後方互換性に影響する変更、アーキテクチャ変更）については、作業前に **Discussions で方針を相談** してください。

### PR チェックリスト

- [ ] `main` からブランチを切り、わかりやすい名前を付ける（例: `fix/ingest-quarantine-edge-case`, `docs/typo-quickstart`）
- [ ] フォーカスが明確なコミットを心がける
- [ ] 動作が変わる場合は `_onboarding/` のドキュメントも更新
- [ ] `_product/scripts/build-distribution.sh` の個人情報スキャナに引っかからないことを確認
- [ ] 関連 Issue / Discussion を PR 本文で参照

### 貢献のライセンス上の取り扱い

Pull Request を提出することで、あなたの貢献が本プロジェクトの [PolyForm Noncommercial 1.0.0](LICENSE.md) ライセンスの下で利用可能になることに同意したものとみなします。著作権はあなたに残り、本プロジェクトに対して恒久的かつロイヤルティフリーの利用ライセンスを付与する形となります。

別の条件をご希望の場合は、提出前にご相談ください。

## コード・ドキュメント スタイル

- **シェルスクリプト**: Mac/Linux 互換性のため `zsh` より `bash` を優先。`shellcheck` をローカルで実行できればなお良し。
- **PowerShell**: PowerShell 5.1+（Windows 10/11 標準）を対象。ユーザーパスは `Join-Path $env:USERPROFILE` を使い、`C:\Users\<名前>\` をハードコードしない。
- **Markdown**: 散文より見出し・テーブル・箇条書きで簡潔に。
- **多言語ドキュメント**: `*.md`（英）と `*.ja.md`（日）は構造を揃える（同じ見出し・同じ例示、表現は各言語で自然に）。

## 行動規範

敬意、忍耐、包容を持って参加してください。本プロジェクトはあらゆるバックグラウンドと経験レベルの貢献者を歓迎します。ハラスメント・差別・敵対的行為は許容されません。問題を目撃または経験した場合は <hello.vault.archivist@gmail.com> までご連絡ください。

## 謝辞

非自明な貢献者は全員リリースノートに掲載し、`README.md` で謝意を示します。Vault Archivist をより良いプロダクトにしてくださりありがとうございます。

---

**貢献についての質問は** [Discussions › Q&A](https://github.com/vault-archivist/vault-archivist/discussions/categories/q-a) または <hello.vault.archivist@gmail.com> へ。
