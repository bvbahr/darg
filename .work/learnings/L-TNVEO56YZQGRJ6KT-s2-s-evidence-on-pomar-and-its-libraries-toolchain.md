---
date: 2026-12-16
read_if:
  - you write the evaluation of pomar
  - you judge pomar's cost against another language
refs:
  - src/content/tar.pmr
  - src/content/glb.pmr
  - src/assets/pack_test.pmr
  - src/sim/rigid_body.pmr
---

# L-TNVEO56YZQGRJ6KT S2's evidence on pomar and its libraries: toolchain, friction, FFI, correctness and performance

## Observation
Across six PRs (#12, #15, #16, #22, #23, #26): the pins, a digest-verified fetch, a GLB reader limited to the exporter's subset, a GNU tar reader, the assembly with skelly's rule against a golden, the chassis handed to Box3D and read back, the 4x4 drawn in an orbit view with a CI framebuffer read-back. 585 tests pass on the real fetched pack.

pomar, the language and its std
- Toolchain: std/bin (pure byte numbers) was enough for the GLB container; std has no SHA-256, so a test matches an archive entry by CRC-32 and length (L-CX5FZW2CLUG6IQUQ), and gzip plus a hand-written tar reader replaced extracting with an outside tool. `pomar test src --run <name>` filters by name, with no match it passes with "0 passed", so a test run by prefix passes silently if renamed; a test folder below src cannot be tested alone. A fixed-capacity Array of plain values with try_push gives a per-frame list with no allocation after start, ordered by the allocation-free heapsort. A test file's pub functions reach other modules' tests, and a test of package main sees main's imports.
- Friction: names are package-wide, so fixtures take a prefix and shared ones a module of their own, and a test of X cannot import a module that imports X. A constructor-like function must be `fn Type.name`; a local allocator is passed as `&mut`; a `#block` cannot capture; `x as E.V` does not take an optional; an if with no else must leave; a boolean expression has no line continuation (L-L4QOBY5Y7ZUK4JIV); a fake of an own GPU handle needs `#unsafe forget`; float array literals need a typed binding. The first error batch stops further checks, so fixes arrive in waves. Each is a compile error naming the fix; the cost was rounds of edits, not lost time.
- Correctness: a mutation test that first asserts the mutation applied found a wrong expectation twice. The strict whole-document reader needed skip, has, flag, floats, pairs and objects for documents only partly ours. Summing inertia in f32 drifted past 0.5 % over 742 boxes; f64 matched skelly. Replacing a test file's tail by slicing at a marker once dropped the tests after it, which a diff of the test list would have shown.
- Performance: parsing the 1.1 MB vehicles.json and the 56 GLBs takes tens of milliseconds in a debug build in a 256 MB arena; assembling the 4x4 (742 boxes, 72 parts) well under a second; classic_4x4 loads in 4.4 MB and 17,600 allocations and draws as 172 indexed draws a frame on llvmpipe at 144 Hz without trouble. A chassis of 742 hulls takes 0.04 s with the mass update off and 0.12 s with it on in debug.

Libraries through pomar's FFI
- Box3D (by-value structs, the binding): the build-body hand-off needed no binding change, only checks; see L-TZDGHK2MIBRSVCAG for its mass semantics. The replay of its mass update cost n^2/2 shape reads, 2.25 s for 4000 hulls in debug.
- SDL3 and GL: nothing new beyond the draw-list findings, which concern GL (mirroring, element offsets), not pomar.

## Why it matters
Evidence for the evaluation, separating what is pomar's (std gaps, name rules, error batches) from what is the libraries' (Box3D's mass update, GL's front face). Performance was measured at the assembly's scale in debug builds; the physics stepping cost is S4's measurement.
