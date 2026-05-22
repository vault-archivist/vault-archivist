# 機密情報ポリシー

**管理主体**: ユーザー
**参照元**: `.claude/rules/ingest.md`（機密スキャンの判定基準として参照）
**最終更新**: 2026-04-18

本ファイルはユーザーが編集する。ここに記述したルールに従って AI が inbox 投入時にスキャンを行う（F-B2d）。

---

## 正規表現パターン（即隔離対象）

以下のいずれかにマッチしたら `raw/.quarantine/` に即隔離する。

```yaml
patterns:
  - name: email
    regex: '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'
    action: quarantine

  - name: phone_jp
    regex: '0\d{1,4}-\d{1,4}-\d{4}'
    action: quarantine

  - name: credit_card
    regex: '\d{4}[- ]?\d{4}[- ]?\d{4}[- ]?\d{4}'
    action: quarantine

  - name: my_number
    regex: '\d{4}\s?\d{4}\s?\d{4}'
    action: quarantine

  - name: employee_id_corporate
    regex: 'EMP-\d{6}'
    action: quarantine
    comment: 社員番号パターン例（EMP-NNNNNN 形式）。各組織の番号体系に合わせて regex を調整
```

## セマンティック基準（LLM 判定、信頼度ベース）

以下のいずれかに該当する場合、LLM に確認させる。LLM が信頼度 ≥0.8 で機密と判定 → 隔離、0.5〜0.8 → ユーザー確認保留、<0.5 → 通常処理。

- 顧客名が登場する文書
- 給与・賞与・評価情報
- 医療情報（病名、服薬、受診記録）
- 法務契約のドラフト段階
- 未公開の製品・機能情報
- 他社 NDA 対象の情報

## 除外ルール

以下は機密扱いしない（誤隔離防止）:

- 公開情報（プレスリリース、Web 記事、公開ブログ）
- `_system/whitelist.md` に記載のパターン（今は空）
- サンプルデータ・テストデータ

## quarantine 運用

1. 機密判定されたファイルは `raw/.quarantine/` に移動
2. `log.md` に「quarantine イベント」として通知
3. 週次サマリで件数を集約
4. ユーザーが確認し、以下のいずれかを実施:
   - 誤判定 → `raw/inbox/` に戻す（再処理）
   - 機密確認 → ポリシー更新または削除
   - 閾値調整 → 本ファイルを書き換え

## 更新履歴

| 日付 | 変更 |
|------|------|
| 2026-04-18 | 初版、デフォルトパターンのみ |
