# Vault Archivist — トラブルシューティング

> **Languages: [🇬🇧 English](troubleshooting.md) | 🇯🇵 日本語**

よくある問題と解決策。ここに無い問題は [GitHub Issues](https://github.com/vault-archivist/vault-archivist/issues) で報告するか、[Discussions](https://github.com/vault-archivist/vault-archivist/discussions) で質問してください。

---

## セットアップ関連

### `_onboarding/setup-mac.command` が「permission denied」または「開発元未確認」

**原因**: macOS Gatekeeper が未署名の実行ファイルをブロック。
**解決**: ファイルを右クリック → **開く** → ダイアログで確認。初回のみ必要。

### Claude CLI: `command not found`

**原因**: インストール後の PATH が反映されていない。
**解決**:
- Terminal を閉じて開き直す
- macOS: `source ~/.zshrc` または `source ~/.bash_profile`
- Windows: 再起動またはサインアウト / イン

### `brew install` が失敗

**原因**: Homebrew 未導入または古い。
**解決**:
```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew update
```

### Windows で npm install が失敗

**原因**: Node.js 未導入または PATH 問題。
**解決**:
- <https://nodejs.org/> から Node.js LTS をインストール
- インストール後に PowerShell を開き直す
- `npm install -g @anthropic-ai/claude-code` を再実行

---

## Ingest 関連

### 1-ingest をクリックしても何も起きない

**確認**:
1. `~/Obsidian-Inbox/`（Win は `%USERPROFILE%\Obsidian-Inbox\`）にファイルがあるか
2. ターミナルがポップアップするか? 出なければ実行権限を確認:
   ```bash
   chmod +x ~/Vault-Archivist/actions/*.command
   ```
3. Claude CLI 認証済みか? `claude --version` と `claude /login` で確認
4. ターミナル出力にエラーがないか

### Ingest で「Claude CLI failed」または rate limit

**原因**: API クォータ超過または一時的なネットワーク問題。
**解決**:
- 5-10 分待って再試行
- Claude 利用状況を確認: <https://claude.ai/settings/usage>
- 大量バッチを頻繁に実行するなら Claude Max にアップグレード

### ファイルが `wiki/atomic/` ではなく `wiki/_unsorted/` に入る

**原因**: 信頼度スコアが 0.5 未満（自動分類が不確実）。
**解決**: 想定通りの挙動。`wiki/_unsorted/` を定期的に見て、手動で適切なカテゴリに移動。または frontmatter のキーワード改善で将来の分類精度を上げる。

### ファイルが `raw/.quarantine/` に入る

**原因**: 機密情報を検出（メール、電話、クレジットカード等）。
**解決**: 安全機能です。`raw/.quarantine/` を確認:
- 問題ないなら手動で `raw/inbox/` に戻して ingest 再実行
- 本当に機密なら隔離維持または削除
- 検出ルールは `_instance/policies-override/機密情報ポリシー.md` でカスタマイズ可能

---

## マルチデバイス同期関連

### Mac と Windows 間で同期しない

**確認**:
1. Remotely Save が **両デバイス** で導入 + Enable 済みか
2. **同じ** クラウドサービスに接続しているか（例: 同じ OneDrive アカウント）
3. 手動 Sync を実行したか（左リボンの雲アイコン）
4. `.obsidian/plugins/remotely-save/data.json` が **ignore リスト** に入っているか（認証トークンの上書き防止）

### Obsidian 再起動後に Sync Direction が Bidirectional に戻る

**原因**: Remotely Save の `data.json` 自体が同期され、設定が上書きされる。
**解決**: Remotely Save の「Regex Of Paths To Ignore」に追加:
```
\.obsidian/plugins/remotely-save/data\.json
```

### `_instance/master.json` が繰り返し上書きされる

**原因**: 2 つのデバイスが同時にマスターを名乗っている。
**解決**:
- どちらをマスターにするか決める（通常は書き込みが多い側）
- もう一方で `_onboarding/switch-to-sub.command` を実行
- サブ機の Remotely Save Sync Direction を `Increment-pull only` に

### 「actions/ に置いた覚えのないファイルが入る」

**原因**: 別 OS のランチャーが別デバイスから同期されている。
**解決**: Remotely Save の「Regex Of Paths To Ignore」に追加:
```
^actions($|/)
```
その後、`_onboarding/switch-to-master.command`（または `_onboarding/switch-to-sub.command`）を再実行して正しい OS のランチャーで埋め直す。

---

## Obsidian 表示関連

### actions/ に `operations-menu.ja.md` しか見えない

**原因**: Obsidian のファイルエクスプローラーがデフォルトで `.command` `.bat` を非表示。
**解決**: 正常な仕様です。メニュー内の「実行」リンクからバッチを起動できます。すべて表示したい場合は Settings → Files & Links → 「Detect all file extensions」を ON。

### `.command` ファイルが Obsidian から起動しない（Gatekeeper 警告）

**原因**: macOS Gatekeeper が未署名シェルスクリプトをブロック。
**解決**:
1. Finder で `actions/` を開く
2. `.command` ファイルを右クリック → **開く** → ダイアログで確認
3. 以降は通常起動可（初回のみ必要）

### プラグインの Enable / Disable が同期後にリセット

**原因**: `community-plugins.json` が同期され上書きされる。
**解決**: ignore リストに追加:
```
\.obsidian/community-plugins\.json
```
その後、各デバイスで手動 Enable。

---

## アップデート関連

### アップデート後、カスタマイズが消えた

**原因**: `_product/` を直接編集していた（アップデートで上書きされる）。
**解決**:
- カスタマイズを `_instance/policies-override/`（ポリシー）または `_instance/modules/{module}/overrides/`（モジュール挙動）に移行
- [マスター運用ポリシー](../_product/policies/マスター運用ポリシー.md) § 6 カスタマイズ経路を参照

### `_instance/` バージョン不一致エラー

**原因**: 古いバージョンで作った `_instance/` で、スキーマ変更があった。
**解決**:
- 新バージョンのリリースノートで移行手順を確認
- 破壊的変更（MAJOR バージョンアップ）はアップグレードガイドに従う
- MAJOR バージョンアップ前は `_instance/` をバックアップ

---

## パフォーマンス関連

### ノートが多くなって Obsidian が重い

**原因**: Vault サイズ肥大（特に画像や `raw/archive/`）。
**解決**:
- `raw/archive/` を Obsidian 検索から除外: Settings → Files & Links → Excluded files
- 大規模 Vault ではグラフビューを無効化
- 古い `output/{YYYY-MM}/` を外部ストレージに退避検討

### `1-ingest` がとても遅い

**原因**: `raw/inbox/` のファイル数が多い、または大きなファイル。
**解決**:
- バッチに分けて処理（一部を一時フォルダに退避してから）
- 画像 OCR が不要なら無効化: `_instance/modules/ingest/overrides/...`
- Claude API レスポンスタイム: <https://status.anthropic.com/>

---

## ライセンス / 商用利用

### 会社で Vault Archivist を使えますか?

**短い答え**: 使い方次第ですが、おそらく別途ライセンスが必要です。

**詳細**:
- **個人利用、教育、研究、非営利団体は無料**
- **商用利用**（有料製品、SaaS、営利企業の社内ツール）は別途ライセンスが必要
- **連絡先**: 商用条件のお問い合わせは <hello.vault.archivist@gmail.com>

### Vault Archivist を改変・再配布できますか?

**はい**、PolyForm Noncommercial 1.0.0 の条件下で:
- 改変版も非商用に限定
- 著作権表記の維持
- ライセンスの同梱

商用再配布は事前にご相談ください。

---

## それでも解決しない場合

1. **GitHub Discussions の FAQ を確認**: <https://github.com/vault-archivist/vault-archivist/discussions>
2. **既存 Issues を検索**: <https://github.com/vault-archivist/vault-archivist/issues?q=is%3Aissue>
3. **新規 Issue を起票**: 以下を含めてください:
   - OS とバージョン
   - Vault Archivist のバージョン
   - 再現手順
   - 期待される動作 vs 実際の動作
   - ターミナル出力 / スクリーンショット
4. **機密性が高い問題はメールで**: <hello.vault.archivist@gmail.com>

---

**ほとんどの問題は設定で解決できます。あきらめずに — セットアップの先には価値があります。**
