---
date: 2026-12-16
read_if:
  - extending the Box3D binding, bumping the C3 compiler or Box3D, or judging how C3 handled the C boundary
refs:
  - src/physics/calls.c3
  - src/physics/friction.c3#product_friction
  - src/tests/physics_layout_tests.c3
  - src/tests/physics_step.c3#run_for
  - physics/probe/layout.c
  - mise-tasks/pins
  - mise-tasks/unbound
---

# L-HDCK24YVWPRSOLAW Binding Box3D in C3 cost no adapter and a young compiler's surprises

## Observation
Binding Box3D at the pinned revision in C3 0.8.7 needed no adapter: every call is an extern in `src/physics/calls.c3`, structs cross by value or by pointer, and the C of ours in the build is test-only (`physics/probe`). The ABI held in every class of struct tried. Timings, line counts, compiler syntax and the hook's handling of the submodule are in B's evidence in git history (slice U-UR4PEQBYMDFSU67J), not here.

What the binding showed, by cause. No Goose or pomar figure measured the same way is claimed: the Goose line reaches Box3D through goose_physics' own binding, so its cost has no like-for-like number here.

- Toolchain: Box3D builds from its own CMake, which needs a C++ toolchain besides the C compiler (Box3D, not C3). C3's typecheck-only compile links no C, so a missing symbol or a broken probe shows only in the test build (c3c).
- Development friction: c3c 0.8.7 differs from its documentation in places, and each difference surfaced as a compile error naming it (C3, young compiler). Two modules that each define a vector type must be aliased where both are imported (C3's module system). Integration work around the binding, the pin, the unbound and the hook checks (`mise-tasks/pins`, `mise-tasks/unbound`), is darg's own tooling and is not ranked against the binding's cost.
- FFI: no adapter was needed (C3's extern against C's layout). A layout test that pairs fields by position and compares offsets and sizes cannot see two same-typed fields swapped, so `physics/probe/layout.c` also emits field names and `src/tests/physics_layout_tests.c3` holds each mirror to them (a gap in position-pairing tests, not in either language). Comparing structs by bytes fails on padding, so default definitions are compared field by field.
- Correctness: the world, body, wheel-joint and step tests pass, and two runs of the same world end with the same final body transforms; that is not a claim of identical world state. The friction rule `product_friction` is called from Box3D's worker threads with more than one worker (Box3D's workers calling C3).
- Performance: nothing measured beyond the build; the step's cost arrives with the slices that run a vehicle.

## Why it matters
The milestone's main FFI risk is cleared for what W, S3 and S4 call: world, body, shapes, wheel joint, step and friction mixing. The next binding to extend (meshes, ray casts, contact data) costs a declaration and a layout line each, and the layout test fails when a Box3D bump changes one of them. What the C3 evaluation weighs is the compiler's youth, not the FFI: its surprises are the price, and each was found by a compile error naming it, none by a wrong result at run time.
