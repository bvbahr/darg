---
date: 2026-12-16
read_if:
  - you write a test_gl_ check
  - you write the evaluation of pomar
refs:
  - src/render/screen_gl_test.pmr
---

# L-N5LSLUEKIRJNFPLZ Render-text on the five dimensions: a GL check on black proves where ink lands, not what is left alone

## Observation
Render-text, on the five dimensions. Toolchain: pomar's check caught every shape error (default parameters, own fields, block parameters) in one pass; `pomar test --run` filters by test name, not module. Development friction: in a fresh worktree `pomar test` run directly only reports a failed link until `mise run box3d` has run (`mise run test` builds it first). FFI: the gl binding already had what a textured quad pass needs (an R8 texture, a dynamic f32 buffer, attributes), with no raw pointer written. Correctness: a whole-frame pixel comparison against the font's own coverage held at scales 1 and 2 and failed every GL check when the y axis was flipped; review found white-on-black checks could not see a shader painting uninked pixels, so text over a coloured panel is now checked too. Performance: not measured; one streamed draw per frame. Separation from Box3D: not touched.

## Why it matters
A GL check that only draws on black proves where ink lands but not what is left alone; draw over a known colour to test both.
