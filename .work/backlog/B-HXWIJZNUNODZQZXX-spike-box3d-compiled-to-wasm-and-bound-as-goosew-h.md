---
created: 2026-12-16
---

# B-HXWIJZNUNODZQZXX Spike: Box3D compiled to Wasm and bound as goosew host imports

## Why
TODO: the need or problem, and who has it.

## Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

## Notes
Only if the browser build (B-6FX6H4Z5KAKNEGJ6) proceeds. goosew's host imports take numeric, bool, slice and reference parameters only, so the physics package's by-value structs and handles need a `const T&` layer, and Box3D built with Emscripten or clang wasm32. A bounded spike: one world, one body, one step, compared with the native result.
