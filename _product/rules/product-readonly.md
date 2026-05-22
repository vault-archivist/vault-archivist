# product-readonly.md — `_product/` 配下の編集ブロックルール

**読み込みタイミング**: Claude が `_product/` 配下のファイルを編集しようとしたとき
**最終更新**: 2026-05-04

---

## 1. 目的

`_product/` は **開発元配布物**（全ユーザー共通の固定構造）であり、開発元がアップデートで上書きする対象。Claude / ユーザーは `_product/` 配下を **直接編集してはならない**。

カスタマイズが必要な場合は **`_instance/` 配下の override ファイル** で行う。

---

## 2. ブロック対象

以下のパスの Read は許可、Edit / Write は **拒否**:

- `_product/policies/`（命名規則 / 機密ポリシー / 運用ルール）
- `_product/rules/`（.claude/rules SSoT）
- `_product/templates/`（共有テンプレート）
- `_product/scripts/`（共有スクリプト）
- `_product/modules/{module}/`（モジュール本体）
- `_product/README.md`

**例外**: 開発元自身（本 Vault のメンテナ = ユーザー）が明示的に「`_product/` を更新する」と指示した場合、または `_planning/specs/06-backlog.md` および `_planning/specs/07-history.md` の Phase 計画に基づく更新は許可。

---

## 3. カスタマイズ経路（ユーザー向け）

### 3.1 ポリシーの上書き

`_product/policies/{ファイル名}` を `_instance/policies-override/{ファイル名}` にコピーして編集:

```
# 例: 命名規則をカスタマイズ
cp _product/policies/命名規則.md _instance/policies-override/命名規則.md
# _instance/policies-override/命名規則.md を編集
```

スクリプト / Claude は読み込み時に `_instance/policies-override/` を先に探し、なければ `_product/policies/` を読む（先勝ち）。

### 3.2 モジュール挙動の上書き

`_product/modules/{module}/{ファイル名}` を `_instance/modules/{module}/overrides/{ファイル名}` にコピーして編集:

```
cp _product/modules/ingest/scripts/ingest-batch.ps1 _instance/modules/ingest/overrides/ingest-batch.ps1
# _instance/modules/ingest/overrides/ingest-batch.ps1 を編集
```

優先順位適用ロジックは BL-14 として共通ローダー化検討中。

### 3.3 プラグイン定義

`_product/modules/plugins/プラグイン定義書テンプレート.md` をコピーして `_instance/modules/plugins/プラグイン定義書.md` に記入。

---

## 4. Claude が `_product/` 編集を求められた場合の応答

ユーザーから `_product/` 配下の編集依頼を受けたら、以下のいずれかで応答:

1. **カスタマイズ目的なら override 経路を案内**: 「これは `_product/` 配下なので直接編集はできません。`_instance/policies-override/` または `_instance/modules/{module}/overrides/` 経由でカスタマイズします」
2. **開発元として更新する場合は明示確認**: 「これは開発元配布物の更新になります。`_product/` を直接書き換えてよろしいですか？」
3. **ユーザー環境で編集を強行されたら拒否**: 「`_product/` の編集はユーザー環境では推奨しません。アップデートで上書きされる可能性があります」

---

## 5. OS read-only 属性の任意付与

ユーザーの任意で `_product/scripts/protect-product.{ps1,sh}` を実行すると、`_product/` 配下に OS read-only 属性が付与される。意図しない編集を OS レベルでブロック。解除も同スクリプトで可能。

---

## 6. 例外: 開発元 Git pre-commit hook（BL-13）

開発元マスター PC では、Git pre-commit hook で `_product/` 配下の意図しない編集を検出 → 警告する仕組みが BL-13 として独立モジュール化検討中。`_product/modules/local-git/` として将来実装予定。
