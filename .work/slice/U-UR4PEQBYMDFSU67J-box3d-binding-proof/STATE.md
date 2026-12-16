---
phase: execute
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - Box3D's revision is resolved again from goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f's own repository and recorded with its source; a mismatch with f555ee42084e0b43cbffa863f40bff8117c08896 goes to the owner before any pin
  - Box3D at that revision is a submodule, built by its own CMake in single precision, static, with floating-point contraction off, by a mise file task into DARG_BUILD; the hooks, the licence lint, CI and the build all reach the pinned sources
  - C3 extern declarations cover what darg calls, with a thin C adapter only where the ABI needs one, each adapter function named in a learning (D-X6QECLN7S6XDHDR5)
  - Layout tests check the size, alignment and field offsets of every struct that crosses against the C compiler's own figures, and by-value round-trip tests pass
  - A headless world, body, wheel-joint and step test passes in the C3 test entry and in CI
  - How friction mixing is set at the pinned revision is shown by a test; if it is a callback, it is written in C3 and called from the solver, and a test shows whether it runs on Box3D's worker threads with more than one worker
  - Box3D's contact filters and pre-solve callbacks stay unbound (D-PV3AU6XJN4FGTJT5)
  - A learning records what binding Box3D in C3 cost, for the C3 evaluation
---

# slice/box3d-binding-proof

## Purpose
Prove C3 can drive Box3D through its extern before W, S3 and S4 rest on it: the milestone's main FFI risk, and the owner's question if it fails (milestone PLAN.md, 'B, Box3D binding proof').

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
