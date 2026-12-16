---
created: 2026-12-16
---

# B-6FX6H4Z5KAKNEGJ6 Later: a browser build (pomar's web target, GL as WebGL2, Box3D in wasm32); proof points first

## Why
The owner asked how big a browser build would be. On the Goose line an astra review put it at 3 to 6 engineer-months, mostly upstream; that estimate is Goose's (no wasm runtime, no web renderer) and does not hold here. pomar v0.1.0 has `--target web` (a page with `pomar.js` and the wasm) and `--target wasm` under node, and its `vendor/gl` draws through WebGL2 on the page's canvas for the GLES 3.0 subset (pomarlang doc/std.md, vendor/gl). No estimate exists for the pomar line yet; the proof points below come first.

What is unknown:
- Box3D built for wasm32 by `#c_source`: under `--target wasm` a struct holding a pointer cannot cross by value (pomarlang doc/spec/ffi.md, 1a), and Box3D's definitions hold `userData` and callback pointers, so the binding from slice U-EYDT2WWLGYPPFMZW needs a pointer-passing adapter there, plus Box3D's SIMD and threading in the browser.
- The window and input: `vendor/sdl3` is a native binding; on the web the frame loop and input come through `std/web`, so the input side of the command boundary (D-F3G7J4PTL2L7V7IN) needs a web binding beside the SDL3 one.
- The renderer's GL must stay inside WebGL2's subset; anything outside it stops the program.

## Done-when
- A headless fixed-step vehicle simulation runs in a browser
- A rendered, controllable vehicle runs in a browser

## Notes
- Out of milestone 1 (D-DZYKDUKDU4SMWJHG: Linux only). The Goose line's goosew shadow run (task U-3G55MK4JJQXQBAJU, on main) studied a Goose-only compiler and is not carried here.
