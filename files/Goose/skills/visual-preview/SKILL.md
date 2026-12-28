---
name: visual-preview
description: Show a preview of a web page or 3D scene in the browser using a local HTTP server, Playwright Edge, and screenshots under C:\AI\goose-workspace\screenshots.
---

# visual-preview

1. Work inside a project subfolder under C:\AI\goose-workspace\.
2. If the page only opens as a file, start a local HTTP server from the project folder: python -m http.server 8765
3. Open http://127.0.0.1:8765/ in Playwright Browser (Edge).
4. Save a screenshot in C:\AI\goose-workspace\screenshots\ with a descriptive name.
5. Show the screenshot path and briefly describe what it contains.
6. If the user requests edits, update the files, refresh the page, and capture a new screenshot.
7. Do not delete older screenshots without explicit approval.
