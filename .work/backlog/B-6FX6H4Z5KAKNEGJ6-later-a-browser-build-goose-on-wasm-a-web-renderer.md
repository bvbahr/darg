---
created: 2026-12-16
---

# B-6FX6H4Z5KAKNEGJ6 Later: a browser build (Goose on wasm, a web renderer); proof points first

## Why
The owner asked how big a browser build would be. An astra review (shelf: agent-herder/darg.web-export-review.01M9YA55R9C47FN6SP1E47AB0G.6.md) put it at roughly 3–6 engineer-months, mostly upstream:
- Goose has no wasm runtime yet (data stacks are reserved address space; the wasm design is a proposal).
- gfx draws only through Direct3D 12, Vulkan or Metal, and its shader blob has no WGSL, so a browser renderer or backend is new work.
- Box3D under Emscripten is unverified; the browser needs a yielding frame callback instead of `while gfx::frame()`.

## Done-when
- A headless fixed-step vehicle simulation runs in a browser
- A rendered, controllable vehicle runs in a browser

## Notes
TODO
