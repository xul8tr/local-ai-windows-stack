---
name: handoff
description: Write or update AGENTS.md in the current project so the next chat can continue without rereading history.
---

# /handoff

Update the compact AGENTS.md file in the current project folder. If the project is under C:\AI\goose-workspace\<project>, write it there. If no project working directory exists, write C:\AI\goose-workspace\AGENTS.md.

Write 15–30 lines in English:
- goal
- work completed
- key files and paths
- failures or remaining work
- next step

Do not delete other files. If AGENTS.md already exists, read it and update it instead of overwriting useful context unnecessarily.

Briefly report the file location and mention the "Unload LLM" button in the upper-right corner of Goose to free RAM/VRAM. Goose remains open.
