---
created: 2026-12-16
---

# B-6FX6H4Z5KAKNEGJ6 Later: a browser build (C3 on wasm32, GL as WebGL2, Box3D in wasm32); proof points first

## Why
The owner asked how big a browser build would be. On the Goose line an astra review put it at 3 to 6 engineer-months, mostly upstream; that estimate is Goose's (no wasm runtime, no web renderer) and does not hold here. c3c lists Wasm32 as a supported target, without threads, sockets or stack traces (c3c README, support matrix). No estimate exists for the C3 line yet; the proof points below come first.

What is unknown:
- Box3D built for wasm32 (Emscripten or clang) and reached from C3's wasm32 output through the same extern binding, with Box3D's SIMD and its worker threads given up or replaced in the browser. The first proof point is a bounded one: one world, one body, one step in a browser, compared with the native result (carried over from the Goose line's B-HXWIJZNUNODZQZXX, whose goosew binding layer is not).
- The window and input: SDL3 under Emscripten, or a web binding beside the SDL3 one, so the input side of the command boundary (D-F3G7J4PTL2L7V7IN) holds on both; the browser needs a yielding frame callback instead of a blocking loop.
- The renderer's GL must stay inside WebGL2's subset (GLES 3.0).

## Done-when
- A headless fixed-step vehicle simulation runs in a browser
- A rendered, controllable vehicle runs in a browser

## Notes
- Out of milestone 1 (D-73CFM6YJXEGNM6FO: Linux only). The Goose line's goosew shadow run (task U-3G55MK4JJQXQBAJU, on main) studied a Goose-only compiler and is not carried here; the pomar line's web target is an input for comparison (B-6FX6H4Z5KAKNEGJ6 on origin/pomar).
