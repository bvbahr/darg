---
date: 2026-12-16
read_if:
  - you call SDL3 or GL from pomar
  - you write the evaluation of pomar
refs:
  - pomarlang:vendor/sdl3.pmr
  - pomarlang:vendor/gl.pmr
---

# L-C3CAWMSP5DYYDVDO pomar's SDL3 and GL bindings: everything crossed, SDL 3.4-only functions fail only at link, GL loads at run time

## Observation
- Everything the spike drew with crossed through pomar's bundled SDL3 and GL bindings: a GL window with depth and a core context, event polling, shaders, buffers, uniforms (std's Mat4 is column-major, as GL wants) and pixel read-back. No local extern was needed. Raw GL calls stay marked unsafe at the call site, so the safe layer is thin.
- The checker enforced real discipline at that boundary: the owned window must be closed on every path, every allocating or raw call is marked, and optional values replaced sentinel defaults.
- vendor/sdl3 is generated from SDL 3.4.2 headers, and 29 of its functions are missing from SDL 3.2.10. Only referenced externs are linked, so code that calls none of them runs on 3.2; calling one passes `pomar check` and fails only at link. pomar records no minimum library version per binding.
- vendor/gl loads libGL at run time, so the binary does not list it, and a missing driver shows at window open, not at load.

## Why it matters
Evidence for the evaluation's FFI dimension, kept apart from the libraries' own behaviour. The link-time-only failure is why CI builds the graphical program, and why darg stays on functions SDL 3.2 has (D-GLYVNFVVMUSZ3XRD).
