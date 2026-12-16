---
date: 2026-12-16
read_if:
  - you bind a C library from pomar
  - you bump SDL3 or call a new SDL function
  - you write the evaluation of pomar
refs:
  - src/input/devices.pmr#sdl_version
  - src/input/devices_test.pmr
---

# L-6NEBALFX6AOT6CNW pomar's FFI against SDL3 in S1: plain externs, only what main reaches is linked, and no C-layout struct

## Observation
- Calling SDL was uneventful: externs by name, #unsafe at each call, ?*u8 for a nullable handle, C strings through to_cstr.
- A call to a function only SDL 3.4 has (SDL_GetSystemPageSize) passed pomar check --deny-warnings and failed only at link, and only once the caller was reachable from main: an unused pub function links nothing. So a link proves only the C calls the program really reaches.
- pomar has #packed (no padding) but no C-layout struct, so SDL_VirtualJoystickDesc was laid out by hand as [17]u64 words with #bitcast of a pointer.
- sdl3::get_version returns one i32, major*1000000 + minor*1000 + micro.

## Why it matters
Evidence for the evaluation's FFI dimension, pomar's side only (SDL3's own behaviour is in L-RO45IZVQDPFNZUGU). The link gap means a version floor is checked by calling what is needed from main, not by the type checker.
