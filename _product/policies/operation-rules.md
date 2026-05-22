# 運用ルール

**管理主体**: ユーザー＋AI
**最終更新**: 2026-04-18

Vault の日常運用における共通ルール。計画書 v1.0 の抜粋＋実運用で気付いた細則を記録する。

---

## 更新権限マトリクス（§4.3.2 より）

| ゾーン | ユーザー | AI |
|-------|---------|----|
| `raw/inbox/` | 投下 | 処理後 archive へ移動 |
| `workspace/memos/` | 直接編集（主体）| Wiki 化のみ |
| `workspace/files/` | 直接編集（主体）| 構造化抽出のみ |
| `workspace/projects/{project-name}/` | 直接編集（主体）| 差分提案のみ（自動 Wiki 化しない、§4.6.2 feedback 境界3）|
| `raw/dialogue/` | 閲覧＋注釈 | 生成・差分反映 |
| `raw/archive/` | 閲覧のみ | AI 管理 |
| `raw/.quarantine/` | 確認後に復帰 | 隔離 |
| `wiki/` | 直接編集可＋コメント | バッチ生成（マスター PC のみ書き込み）|
| `wiki/_unsorted/` | 正式ドメインへ移動 | 配置 |
| `output/` | レビュー（status 記入）| 生成＋状態遷移 |
| `work/` | なし | バッチ中間 |

## バッチスケジュール（マスター PC のみ）

- 30 分ごと: raw/inbox → アトミック知識変換、workspace/ 差分検出
- 日次: ドメイン体系統合、Obsidian コメント駆動、lint、Git 自動コミット
- 週次: review / unsorted 件数サマリ通知
- 月次: feedback 集約、rules 昇格提案

## マスター切替手順（§4.5.4）

1. 現マスターで `scripts/os/{win,mac}/release-master.{ps1,sh}` 実行
2. 新マスターで `scripts/os/{win,mac}/setup-new-device.{ps1,sh}` 実行
3. `_instance/master.json` が自動更新

## 命名・言語方針

- システム予約フォルダ: 英語統一（`raw`, `workspace`, `archive`, `wiki/atomic`, `wiki/systemic` 等）
- ドメイン名（ユーザー可変）: 日本語可
- ファイル名: `_product/policies/命名規則.md` に従う
- Markdown 内: 日本語が主、技術用語は英語のまま

## Git 運用

- マスター PC のみが Git コミット（日次自動）
- 対象: `wiki/`, `output/`, `_product/`, `_instance/`, `_planning/`, `_onboarding/`, `evolution/`, `.claude/`, `CLAUDE.md`, `index.md`, `log.md`
- 対象外: `raw/` の大部分（バイナリ肥大化回避）

## インストール済みプラグイン

各プラグインの設定値・同期挙動・デバイス別差異は **[プラグイン定義書](プラグイン定義書.md)** を参照。

現在登録: Remotely Save / Templater / Dataview / Git / Custom File Explorer sorting / Claudian / obsidian42-brat / Periodic Notes（8 プラグイン）

### ファイルツリー順序定義（_sort.md）

並び替え設定は `_sort.md`（sorting-spec: frontmatter）で管理。Remotely Save で全デバイス同期。

| ファイル | 対象フォルダ | 内容 |
|--------|-----------|------|
| `/_sort.md` | Vault ルート | workspace > raw > wiki > output > _system > … |
| `/raw/_sort.md` | raw/ 内 | inbox > dialogue > archive > .quarantine |

## インフラ情報

- OneDrive 同期: Remotely Save プラグイン経由（マスター PC のみ）
- 詳細は計画書 §4.5.1

## 月次レビュー

毎月 1 回:
1. `evolution/feedback/` を集約
2. 同一トピック 3 件以上は `.claude/rules/` 昇格候補
3. Backlog（§9.3）を見直し、昇格判断
4. `wiki/_unsorted/` の滞留件数チェック → 必要に応じ手動整理
5. Progress Tracking を更新

## 更新履歴

| 日付 | 変更 |
|------|------|
| 2026-04-18 | 初版 |
| 2026-04-20 | インストール済みプラグイン一覧・_sort.md 管理方針追記 |
| 2026-04-23 | プラグイン節を `プラグイン定義書.md` への参照に短縮（二重管理排除）|
| 2026-04-23 | 権限マトリクスに `workspace/projects/{project-name}/` 行追加（Mac Claude 2026-04-22 提案、feedback `2026-04-22_workspace-projects-convention.md` 参照）|
| 2026-04-23 | プラグイン一覧に Periodic Notes を追加（8 プラグイン体制、daily note 自動生成用）|
