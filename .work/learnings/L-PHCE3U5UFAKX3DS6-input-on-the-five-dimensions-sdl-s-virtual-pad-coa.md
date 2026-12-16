---
date: 2026-12-16
read_if:
  - you test devices or bindings with SDL events
  - you write the evaluation of pomar
refs:
  - src/input/devices.pmr
  - src/input/devices_test.pmr
---

# L-PHCE3U5UFAKX3DS6 Input on the five dimensions: SDL's virtual pad coalesces buttons between pumps, so presses latch on the down event

## Observation
Input, on the five dimensions. Toolchain: in a fresh build folder `pomar test` run directly fails to link until `mise run box3d` has built libbox3d (`mise run test` builds it first). Development friction: a function returning a type of its own module is declared on the type (`fn T.name`), and bare `bool` arguments warn, so tests name them. FFI: SDL's virtual joystick buttons coalesce between updates, so a press and a release with no pump between them are never seen. Correctness: because of that, a press is latched on the down event, and a repeat key must be checked after the first press is taken, or the latch hides it. Performance: nothing seen. Separation from Box3D: input touches none of it.

## Why it matters
A device test that pushes events must pump between them to see what a person's hands would produce, and a latch test must order its events so the latch cannot mask the fault it checks.
