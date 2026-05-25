# Security Policy

**Languages: 🇬🇧 English | 🇯🇵 [日本語](#日本語)**

## Supported Versions

Vault Archivist follows Semantic Versioning. Security fixes are applied to the latest released version. Older versions are not patched.

| Version | Supported |
|---|---|
| 1.0.x | ✅ |
| < 1.0 | ❌ |

## Reporting a Vulnerability

If you believe you have found a security vulnerability in Vault Archivist, **please do NOT open a public GitHub Issue**. Instead, report it privately so we can investigate and fix it before public disclosure.

### Preferred channel

**GitHub Private Vulnerability Reporting** (recommended):

1. Go to https://github.com/vault-archivist/vault-archivist/security/advisories/new
2. Fill in the form with the vulnerability details
3. Submit privately to the maintainers

### Alternative channel

Email: **hello.vault.archivist@gmail.com**

Please include:

- A clear description of the vulnerability
- Steps to reproduce (proof of concept welcome)
- Affected version(s)
- Your assessment of impact (data exposure / RCE / etc.)
- (Optional) Suggested fix

### What to expect

- **Acknowledgement**: within 7 days
- **Initial assessment**: within 14 days
- **Fix timeline**: depends on severity — critical issues fixed in a patch release as soon as possible, lower-severity in the next minor release
- **Public disclosure**: coordinated with the reporter, typically after the patch is released

We do not currently offer monetary bug bounties.

## Scope

In scope:

- The Vault Archivist codebase in this repository (`_product/` `_onboarding/` `_docs/` `.github/` and root scripts)
- Setup and runtime scripts (`setup-*.{command,bat}`, `_product/scripts/*`, `_product/launchers/*`, `actions/*` runtime-generated launchers)

Out of scope:

- Vulnerabilities in third-party dependencies (Obsidian, Claude Code CLI, Anthropic API, OneDrive, Remotely Save plugin, etc.) — report to those vendors directly
- Adopter-specific configurations or modifications under `_instance/` or `workspace/`
- Issues in the user's own private knowledge data (`wiki/` `raw/` `output/` `workspace/`)

## What We Care About

| Category | Examples |
|---|---|
| 🔴 Critical | Arbitrary code execution via setup scripts, privilege escalation, data exfiltration |
| 🟡 Important | Sensitive data leak via Markdown frontmatter / Wiki content, secret scanner bypass |
| 🟢 Informational | Hardcoded paths, missing input validation in non-privileged code paths |

---

## 日本語

### サポート対象バージョン

Vault Archivist は Semantic Versioning に従います。セキュリティ修正は最新リリース版にのみ適用されます。古いバージョンへの patch は行いません。

| バージョン | サポート |
|---|---|
| 1.0.x | ✅ |
| < 1.0 | ❌ |

### 脆弱性報告

Vault Archivist に脆弱性を発見した場合、**GitHub Issue で公開せず**、プライベートに報告してください。パッチ提供前の公開を避けるためです。

### 推奨チャネル

**GitHub Private Vulnerability Reporting**（推奨）:

1. https://github.com/vault-archivist/vault-archivist/security/advisories/new にアクセス
2. 脆弱性詳細をフォームに記入
3. メンテナへプライベート送信

### 代替チャネル

メール: **hello.vault.archivist@gmail.com**

報告内容に含めてください:

- 脆弱性の明確な説明
- 再現手順（PoC があれば歓迎）
- 影響を受けるバージョン
- 影響度の評価（情報漏洩 / RCE 等）
- （任意）修正案

### レスポンス目標

- **受領確認**: 7 日以内
- **初期評価**: 14 日以内
- **修正タイミング**: 重大度による — 致命的な問題は patch リリースで可能な限り早期、軽微な問題は次の minor リリース
- **公開**: 報告者と協調、通常はパッチリリース後

現時点で金銭的なバグバウンティは提供していません。

### 対象範囲

対象:

- 本リポジトリのコードベース（`_product/` `_onboarding/` `_docs/` `.github/` および root スクリプト）
- セットアップ・ランタイムスクリプト（`setup-*.{command,bat}`, `_product/scripts/*`, `_product/launchers/*`, `actions/*` ランタイム生成ランチャー）

対象外:

- サードパーティ依存（Obsidian, Claude Code CLI, Anthropic API, OneDrive, Remotely Save プラグイン等）の脆弱性 — 各ベンダへ直接報告
- 採用者個別の `_instance/` `workspace/` 配下の設定・改変
- ユーザー個人ナレッジデータ（`wiki/` `raw/` `output/` `workspace/`）に関する問題
