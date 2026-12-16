---
date: 2026-12-16
read_if:
  - you bind a C library from pomar
  - you write the evaluation of pomar
refs:
  - physics/box3d.pmr#WorldDef
  - physics/binding_test.pmr#assert_size
---

# L-GZCN7JGA37YTOIWD pomar's FFI against Box3D: by-value structs, enums as i32 and nothing to take the address of, with no C adapter

## Observation
- Everything crossed with no adapter: a WorldDef of about 150 bytes returned by value, a 52-byte MassData and a 28-byte Transform by value, a BoxHull with array fields returned by value, an enum as `i32`, `?*T` for pointers, ids as small structs. std/vecmath's Vec3 and Quat have the layout of b3Vec3 and b3Quat.
- An extern has no address (`a C function has no address here`), so a table of C functions needs a pomar wrapper per function.
- There is no offsetof, so a layout test builds on field addresses and `#cast`. Reading a pointer slot as an integer breaks pomar's aliasing rules; the slot is copied as bytes.
- An extern that can grow the library's arrays (waking a body) must be `#alloc`, as must every caller.

## Why it matters
Evidence for the evaluation's FFI dimension, pomar's side only. It sets the cost of a thin binding at zero adapter functions for a C API in this style, and says where a hand-written layout check is the only guard.
