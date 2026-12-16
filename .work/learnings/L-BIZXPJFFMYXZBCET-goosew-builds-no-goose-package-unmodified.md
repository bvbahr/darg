---
date: 2026-12-16
read_if:
  - comparing the lines' browser paths for the language evaluation
  - weighing what a browser build of darg would need
refs:
---

# L-BIZXPJFFMYXZBCET goosew builds no Goose package unmodified

## Observation
goosew v2026.6-4 refused both remote package sources and blessed packages; only path imports resolved. Its `--target c` emitted C but did not build or link a package's CMake target, and its Wasm host imports refused by-value structs and handles. Its own `stdlib-web` stand-ins carried the same `gs_phys_*` names as the physics package, 18 of 502: box shapes only, no forces, joints or raycasts.

## Why it matters
It is evidence for the comparison of the lines' browser paths. darg's Goose line pinned packages by commit URL, so every goosew build needed a staging copy with plain imports, which its shadow task made. The JS physics was another engine: the Goose line's headless suite passed on it once a force was emulated, but it could not stand in for the 4x4 or share its tuning. Box3D in the browser through goosew would have needed a hand-written binding layer passing structs by reference.
