---
created: <% tp.date.now("YYYY-MM-DDTHH:mm:ss") %>
type: decisions
domain: <% tp.system.prompt("domain", "null") %>
confidence: 0.9
review_status: auto
status: decided
tags: [adr]
---

# <% tp.file.title %>

## 背景

何を決める必要があったか。前提条件・制約。

## 選択肢

- 案 A: ...
- 案 B: ...
- 案 C: ...

## 判断

**採用**: 案 X

## 理由

なぜその案を選んだか。

## 却下された案と理由

- 案 Y: ...
- 案 Z: ...

## 結果・影響

決定がどう実装され、何に影響するか。

## 関連

- 分析: `[[wiki/atomic/analysis/...]]`
- ソース: `[[raw/archive/...]]`
- 関連 ADR: `[[wiki/atomic/decisions/...]]`
