---
date: 2026-12-16
read_if:
  - you plan the next pomar slice or judge the language
refs:
  - src/drive/session.pmr
---

# L-CLHOYWY6GUSPJIOQ Tuning integration across the five dimensions: toolchain, friction, FFI, correctness, performance, pomar apart from Box3D

## Observation
Toolchain: pomar 0.1.1 and deny-warnings caught a bare false argument and an unused import; no arena can be destroyed, so generations take fixed arenas in turn. Friction: the module-folder rule, UFCS recursion and the test import cycle each cost a rename or a move. FFI: a reload builds a second Box3D world while the first is live, and every reload test passes with it. Correctness: a transaction over two arenas with a refusal test per stage, and three mutations (kept press, dropped press, skipped swap) each failed a test. Performance: a reload costs a world build at press time and nothing per frame. Separation: session touches Box3D only through course_build and course_world::destroy.

## Why it matters
The next feature that builds a world twice can lean on this shape; a growable arena would lift the fixed 16 MB.
