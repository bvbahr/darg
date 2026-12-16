---
date: 2026-12-16
read_if:
  - you write a test_gl_ check that reads pixels
  - you write the evaluation of pomar
refs:
  - src/main_test.pmr#some_pixel_shows
  - src/render/screen_gl_test.pmr
---

# L-XLW7BDRAJ2E5ORZ2 Orbit-smoke-corner on the five dimensions: a pixel test should claim only what its pixel proves

## Observation
Orbit-smoke-corner, on the five dimensions. Toolchain: nothing new; the GL test runs under the software display of mise run smoke. Development friction: undoing a mutation with `git checkout` of a file also undid the real uncommitted edit, so commit first and mutate after. FFI: not touched. Correctness: a check that names a pixel couples a test to a tuning. Asking whether any pixel is the scene's sky colour keeps the claim, that the sky colour is visible, without the position. Review found the old corner had also caught a vertical flip only by accident, and neither form proves a complete, upright readback; screen_gl_test's text check proves orientation. Performance: the scan reads every pixel of one frame, negligible in a smoke test. Separation from Box3D: not touched.

## Why it matters
A pixel test should claim only what its pixel proves. A check that holds by accident for one tuning breaks under retuning and over-claims while it holds.
