---
title: 操作メニュー (サブ環境)
type: launcher-hub-sub
created: 2026-05-12
updated: 2026-05-20
---

> **Languages: 🇬🇧 [English](operations-menu-sub.md) | 🇯🇵 日本語**

# 操作メニュー — サブ環境

このデバイスは **サブ環境** として設定されています。バッチランチャーは表示されません（誤実行による不整合防止）。

## 現在のマスター環境

`_instance/master.json` の `master_device` フィールドを参照してください。

```
ファイル: _instance/master.json
```

## サブ環境でできること

- **閲覧**: `wiki/` `_planning/` `output/` などすべて読み取り可能
- **メモ投下**: `~/Obsidian-Inbox/`（Mac）または `%USERPROFILE%\Obsidian-Inbox\`（Win）にファイルを置けば、次回マスター環境で `1-ingest` 実行時に取り込まれる
- **編集** (workspace 範囲): `workspace/memos/scratch/` への一時メモは可能。ただし wiki/ への直接編集は避ける（マスター単一書き込み原則）

## サブ環境ではできないこと

- バッチ実行（ingest / wikilink / auto-review / periodic-review 等）
- wiki/ への構造的変更（Claude による自動修正、配置変更）
- Git コミット（マスター環境で実施推奨）

## マスター切替（必要なら）

このデバイスをマスター環境に切り替える場合:

```
（Windows）Vault ルートで:  switch-to-master.bat
（Mac）   Vault ルートで:  switch-to-master.command
```

切替後、`actions/` にランチャー一式がコピーされ、本ファイルは `操作メニュー_master.md` の内容に置き換わります。

**注意**: 元のマスター環境は自動的にサブ化されるわけではありません。元マスター環境で `switch-to-sub.{bat,command}` を実行して明示的にサブ化してください。両環境がマスターを名乗ると `_instance/master.json` は後勝ちになりますが、`actions/` の中身は各デバイスでローカル管理されるため、誤実行の物理的可能性が残ります。

## 参照

- マスター/サブ運用方針: `_planning/specs/05-operations.md` §5.1 同期・書込原則
- Mac セットアップ: `_onboarding/platform/setup-mac-main.ja.md`
- Win 初回セットアップ: `_onboarding/platform/windows-initial-setup.ja.md`
