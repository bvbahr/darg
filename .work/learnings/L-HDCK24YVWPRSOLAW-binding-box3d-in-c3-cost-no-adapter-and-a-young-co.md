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
Binding Box3D at the pinned revision in C3 0.8.7 needed no adapter: the C3 declarations in `src/physics/calls.c3` reach Box3D directly, and the C ABI held for every struct class tried. Timings, line counts, compiler syntax and the hook's handling of the submodule are in B's evidence in git history (slice U-UR4PEQBYMDFSU67J), not here.

What the binding showed, by cause. No Goose or pomar figure measured the same way is claimed: the Goose line reaches Box3D through goose_physics' own binding, so its cost has no like-for-like number here.

- Toolchain: Box3D builds from its own CMake, which needs a C++ toolchain besides the C compiler (Box3D, not C3). C3's typecheck-only compile links no C, so a missing symbol or a broken probe shows only in the test build (c3c).
- Development friction: c3c 0.8.7 differs from its documentation in places, and each difference surfaced as a compile error naming it (C3, young compiler). Conflicting type names across imported modules need disambiguating (C3's module system; `src/tests/physics_world_tests.c3:18`). Integration work around the binding, the pin, the unbound and the hook checks (`mise-tasks/pins`, `mise-tasks/unbound`), is darg's own tooling and is not ranked against the binding's cost.
- FFI: the C3 mirrors were ABI compatible with C (`physics/probe/layout.c`, `src/tests/physics_layout_tests.c3`). Padding makes a byte-wise struct comparison unreliable, and a positional field comparison cannot see two same-typed fields swapped; both are gaps in the tests' method, not in either language.
- Correctness: the world, body, wheel-joint and step tests pass, and two runs of the same world end with the same final body transforms; that is not a claim of identical world state. The friction rule `product_friction` is called from Box3D's worker threads with more than one worker (Box3D's workers calling C3).
- Performance: nothing measured beyond the build; the step's cost arrives with the slices that run a vehicle.

## Why it matters
The milestone's main FFI risk is cleared for what W, S3 and S4 call: world, body, shapes, wheel joint, step and friction mixing. What the C3 evaluation weighs is the compiler's youth, not the FFI: its surprises are the price, and each was found by a compile error naming it, none by a wrong result at run time.
