<%*
const dateStr = tp.date.now("YYYY-MM-DD");
const newName = `${dateStr}_daily`;
await tp.file.rename(newName);
await tp.file.move(`workspace/memos/daily/${newName}`);
-%>
---
created: <% tp.date.now("YYYY-MM-DDTHH:mm") %>
type: daily
tags: [daily]
---

# <% tp.date.now("YYYY-MM-DD") %> Daily

## 今日やること

- 

## メモ



## 振り返り


