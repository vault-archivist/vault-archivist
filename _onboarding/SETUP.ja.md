---
title: Vault Archivist セットアップメニュー
last-updated: 2026-05-15
---

# Vault Archivist セットアップメニュー

> [🇬🇧 English](SETUP.md) | 🇯🇵 日本語

採用者の方の入口ハブです。順序を追って進めれば、最短 30 分で稼働します。

## 🚀 はじめての方（必読）

1. [クイックスタート（30 分）](quickstart.ja.md) — まずはここから
2. [トラブルシューティング FAQ](troubleshooting.ja.md) — 詰まったら参照

## 🖥 OS 別 詳細セットアップ

- [Mac メイン環境](platform/setup-mac-main.ja.md)
- [Windows 初回セットアップ](platform/windows-initial-setup.ja.md)
- [iOS 同期セットアップ](platform/ios-initial-setup.ja.md)

## 🔌 推奨プラグイン

- [Claudian（Obsidian 内で Claude 対話）](plugins/claudian.ja.md) ⭐ 推奨
- [Dataview（クエリ・テーブル）](plugins/dataview.ja.md)
- [Obsidian Git（自動 commit、マスター機のみ）](plugins/obsidian-git.ja.md)
- [Mindmap Nextgen（階層可視化）](plugins/mindmap-nextgen.ja.md)

## 🤖 AI ツール別 ガイド

- [Claude Code（CLI）](ai-tools/claude-cli.ja.md)
- [Claude Desktop Projects](ai-tools/claude-desktop-projects.ja.md)
- [Claude Mobile](ai-tools/claude-mobile.ja.md)
- [新規ユーザー自動セットアップ（Claude Code に貼り付け）](ai-tools/new-user-setup.ja.md)

## 🔧 日常運用

- [操作マニュアル](operations-manual.ja.md)（バッチ運用）
- [`actions/operations-menu.ja.md`](../actions/operations-menu.ja.md) — Obsidian 内バッチハブ（`switch-to-master` で runtime 生成）

## 💼 マスター/サブ切替

複数端末で利用する場合:
- マスターに昇格: `_onboarding/switch-to-master.command`（Mac）/ `_onboarding/switch-to-master.bat`（Win）をダブルクリック
- サブに降格: `_onboarding/switch-to-sub.command` / `_onboarding/switch-to-sub.bat`

詳細: [マスター運用ポリシー](../_product/policies/master-operation-policy.ja.md)

## 📂 セットアップスクリプト（参考）

本フォルダ直下:
- `setup-mac.command` — Mac 初回セットアップ launcher
- `setup-windows.bat` — Windows 初回セットアップ launcher
- `switch-to-master.command` / `switch-to-master.bat` — このマシンをマスター化
- `switch-to-sub.command` / `switch-to-sub.bat` — このマシンをサブ化

> **ヒント**: これらを Obsidian 内に表示するには Settings → Files & Links → 「Detect all file extensions」を有効化。それ以外の場合は Finder / Explorer から実行してください。
