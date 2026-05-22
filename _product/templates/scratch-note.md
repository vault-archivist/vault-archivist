<%*
const title = await tp.system.prompt("タイトル（ファイル名に使用）", "メモ");
const ts = tp.date.now("YYYY-MM-DD_HH-mm");
const safeTitle = title.substring(0, 10).replace(/[\\/:*?"<>|]/g, "_");
await tp.file.rename(`${ts}_${safeTitle}`);
-%>
---
created: <% tp.date.now("YYYY-MM-DDTHH:mm") %>
type: scratch
tags: [scratch]
---

# <% tp.date.now("YYYY-MM-DD_HH-mm") %>_<% title %>

<% tp.file.cursor() %>
