---
date: 2026-12-16
read_if:
  - building darg with goosew or for the browser
  - importing a package by URL
refs:
  - mise-tasks/shadow-wasm
  - toolchain/goosew
---

# L-BIZXPJFFMYXZBCET goosew builds no Goose package unmodified

## Observation
goosew v2026.6-4 refuses both remote package sources and blessed packages; only path imports resolve. Its `--target c` emits C but does not build or link a package's CMake target, and its Wasm host imports refuse by-value structs and handles. Its own `stdlib-web` stand-ins carry the same `gs_phys_*` names as the physics package, 18 of 502: box shapes only, no forces, joints or raycasts.

## Why it matters
darg pins packages by commit URL, so any goosew build needs a staging copy with plain imports, which the shadow task makes. The JS physics is another engine: darg's headless suite passes on it once a force is emulated, but it cannot stand in for the 4x4 or share its tuning. Box3D in the browser through goosew would need a hand-written binding layer passing structs by reference.
