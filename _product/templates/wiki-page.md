---
created: <% tp.date.now("YYYY-MM-DDTHH:mm:ss") %>
type: <% tp.system.prompt("type (insights/analysis/decisions)", "insights") %>
domain: <% tp.system.prompt("domain", "null") %>
confidence: 0.9
review_status: auto
source_refs: []
tags: []
---

# <% tp.file.title %>

## 要約

（1〜3 行でまとめる）

## 本文

（詳細）

## 関連

- `[[関連ページ1]]`
- `[[関連ページ2]]`
