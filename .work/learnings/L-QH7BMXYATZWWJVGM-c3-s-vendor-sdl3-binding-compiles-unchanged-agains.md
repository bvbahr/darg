---
date: 2026-12-16
read_if:
  - you call an SDL3 function, or bump SDL3 or the binding
  - you write the evaluation of C3
refs:
  - c3-vendor:libraries/sdl3.c3l/version.c3i
---

# L-QH7BMXYATZWWJVGM C3's vendor SDL3 binding compiles unchanged against an older SDL, and a missing function fails only at link time when it is called

## Observation
The c3lang/vendor SDL3 binding at bd2c686 names C3 0.8.1 and declares SDL 3.5.0, yet compiled unchanged under c3c 0.8.7 and ran against SDL 3.2.10. An extern function that is never called emits no link reference, so the gap cost nothing until the spike called SDL_SavePNG (SDL 3.4), which failed to link. 70 declared functions are absent from libSDL3 3.2.10, SDL_GetSystemPageSize among them, and nothing at compile time says so: the binding's version constants describe the header, not the installed library.

## Why it matters
Calling a function newer than the SDL3 on the host or CI breaks the link, not the compile; guard by the runtime version or avoid it. The pomar line's SDL_GetSystemPageSize failure was a call, not a declaration, which separates a binding cost from a language cost in the evaluation.
