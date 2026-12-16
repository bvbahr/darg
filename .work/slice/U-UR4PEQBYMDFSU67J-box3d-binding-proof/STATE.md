---
phase: finalize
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
In: Box3D as a pinned submodule and its build; the C3 externs and mirrors of what the milestone's world, body, shape, wheel-joint and step calls use; the layout and by-value tests; a headless step test; the friction-mixing mechanism and its callback in C3; the cost learning.
Out: the physics import boundary, the world settings and the friction rule installed in worlds (W's first PR); meshes, ray casts and contact data (the slice that first calls them adds them); contact filters and pre-solve callbacks (D-PV3AU6XJN4FGTJT5).

## Context & constraints
Builds on S1's toolchain branch (c3c 0.8.7 through mise, the test entry, `mise-tasks/check`, hooks and CI). The binding lives in `src/physics` (module `darg::physics`), outside the simulation until W extends S1's boundary check. Pomar's U-EYDT2WWLGYPPFMZW is the precedent and L-CGUCS3W43FKCOZMN its submodule lesson. Build output under DARG_OUT.


## Next
Finalized: close the unit; W extends the boundary check so the simulation may import darg::physics.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Criterion 1 (pin): main's src/darg.goose, render_check.goose, showroom.goose and tests.goose import github.com/aardappel/goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f. Cloned https://github.com/aardappel/goose_physics.git and ran git ls-tree 805ad8698593e2f7fb05d7b3f62d8cf75b6e435f third_party/box3d: 160000 commit f555ee42084e0b43cbffa863f40bff8117c08896, with .gitmodules url https://github.com/erincatto/box3d. It equals the revision the milestone plan names, so no owner call is needed. Recorded in toolchain/box3d.json; mise-tasks/pins compares the submodule's gitlink and checked-out HEAD against it.
- Criteria 2-8, after the review: mise run test runs 63 tests, all pass (38 before the slice): layout (every mirror's size, alignment, field count, field names, offsets and sizes against physics/probe/layout.c, 27 structs, a swapped-fields mirror refused), by-value round trips and Box3D's defaults crossing whole, a headless world with a chassis on four wheel joints that settles on its springs, is driven by the spin motors, sleeps until woken, reads back what is set, and ends bit-for-bit alike on two runs, friction mixing (box3d default sqrt; the C3 product rule through WorldDef.friction_callback and b3World_SetFrictionCallback; C calling the C3 rule; the production rule behind a thread note ran on 4 threads in 10 of 10 runs with 4 workers, run with --test-show-output; every world steps at the shipped tuning's rate and gravity), and no physics source naming the contact filter or pre-solve callback (mise run unbound, shown by unbound-test over comments, split names and other files). Adapters: none; physics/probe is test-only C. mise run pins-test shows the pin check refusing, in real repositories with a submodule, edited, untracked and ignored sources, another commit, another recorded revision, no sources, no gitlink and a git that cannot run. Learnings L-HDCK24YVWPRSOLAW (cost) and L-ZCWUYC5763RTFJCH (friction).
- Re-review: unbound refuses the contact filter and pre-solve names split over raw, quoted and mixed string literals (12 refusal fixtures, 3 passes); pins-test makes its repositories without the developer's git config (global and system config off, identity given, no hooks, no signing) and runs its Box3D cases again under a global config that signs with a failing signer and runs a failing pre-commit hook, which it first shows stops an unisolated commit. The pin check gives ten refusals over real repositories and the hook's copy, and one pass of each kind.
- After the rebase onto c3 (S1 merged): mise run check passes, mise run test runs 63 tests, all pass.
- Criterion 8 (learning): L-HDCK24YVWPRSOLAW, extended with the five dimensions at finalize. CI: pull request #43 green at 4d4db43 (run 49862120031); astra reviewed the rebase ready (darg.b-rebase-review). Every criterion above holds against this evidence.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: W installs physics::product_friction in every world it creates, and the world step tests cover it
- [x] backlog: a hook test that the pre-commit snapshot carries the submodule at the gitlink revision, as pomar's tools/test-hooks does
- [x] backlog: c3fmt ships in the c3c 0.8.7 install; S1's open format question can use it
- [x] process: calls.c3 needs the physics:: prefix on every function; consider whether the simulation imports it through one thin module to keep call sites short
- [x] backlog: friction mixing is installed per world by convention until W adds one world constructor every world is made through; until then a world that skips it mixes by the square root with no error
- [x] backlog: W's first PR moves the world settings (the 8 sub-steps, with the rate and gravity the tuning already holds) into content and has src/tests/physics_step.c3 read them from there; until then the sub-step count is typed once, in that helper (D-WLIIH7NBQGAYV46D)

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 review item 1: the pin check refuses untracked and ignored files in the Box3D sources and fails closed on a git error; pins-test shows it in real repositories with a submodule
- 2026-12-16 review item 2: the layout probe emits field names and the test holds each mirror member's name to them; a swapped-fields mirror is refused
- 2026-12-16 review items 3-6: tests step at the game's rate, the thread test counts the production rule, the unbound check scans all physics sources with its refusal fixtures
- 2026-12-16 re-review item 1: the Box3D tests step through one helper, physics_step, at the game's rate, gravity and 8 sub-steps
- 2026-12-16 re-review items 2 and 3: raw strings normalised in the unbound check; pins-test isolated from the developer's git config
- 2026-12-16 Astra's third review: ready (darg.b-rereview3); pushed as c3-b-box3d-binding, rebases onto c3 once S1 merges
- 2026-12-16 rebased onto c3 with S1 merged: S1's format check now covers the whole tree, so the Box3D binding and its tests are formatted from the commit that adds them; mise-tasks/check runs S1's checks and B's unbound check together; src/physics lies outside the boundary scan of src/sim
- 2026-12-16 Rebase onto c3 reviewed ready (darg.b-rebase-review); README names the unbound check
- 2026-12-16 phase execute → finalize
