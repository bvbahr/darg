---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - Box3D is pinned at f555ee42084e0b43cbffa863f40bff8117c08896, the revision the Goose line's physics package builds, with the same build (Box3D's own CMake, single precision, static library only, `-ffp-contract=off`), linked from an archive path the binding names, and a clean checkout builds it into darg on this host and in the pomar CI job; its MIT licence is annotated under REUSE
  - A pomar module binds the Box3D calls the proof needs through extern, structs by value where pomar's rules let them cross; each C adapter function, if any, is the minimum to cross the ABI and is listed with the rule that forced it
  - 'A headless `pomar test` creates a world, a static ground, a dynamic chassis and four wheel bodies joined to it by wheel joints, steps it with sleep off, and passes: the definitions agree with C''s in layout and default values, and non-default values set in pomar read back field for field through C; each suspension travel settles within 20 % of the sag predicted from the spring and reduced mass; spin motors set on the explicitly woken car bring every wheel within 5 % of its target speed within 2 s; and the world is destroyed with no error'
  - The test runs in the pomar CI job with no display and no GPU
  - The pull request into pomar is merged after S1's, after an astra review, and a learning records the slice's evidence on toolchain, development friction, FFI, correctness and performance, separating pomar from Box3D
---

# slice/box3d-binding

## Purpose
Prove that Box3D, at the Goose line's revision, is reachable from pomar through extern with at most a thin C adapter, by a small world, body, wheel-joint and step test, before any vehicle or course work builds on it (D-75UCGDI4NJ6HMGKU).

## Scope
In: the Box3D pin and build, the binding module for what the proof and W0 need, any C adapter, the proof test, CI wiring.
Out: the wheel seam and scenarios W0 to W12 (W), the course (S3), mass data from the export (S2, S4), a full binding of Box3D's API.

## Context & constraints
- Binding: D-75UCGDI4NJ6HMGKU (Box3D at the Goose line's revision, pomar extern, thin adapter allowed, proved first), D-RVOUF5ERZNJVVNK6 (wheel joints first), D-ZGDPJIVDXUXGOJBF (parity), D-JO7PNQYUUANSDMVD (REUSE for vendored code).
- Starts now beside S1 (U-AX4RWFYEIX2RPTSY); it needs the pomar pin S1 makes, and its PR joins S1's CI job, so it merges after S1's.
- Box3D's source at the pin: a read-only clone is under /scratch/agent2/darg/w-research/goose_physics/third_party/box3d (from the Goose line's W research); its origin is github.com/erincatto/box3d.
- The Goose line's W design (U-I4HYVZ3DFSQPMYEO, `dp dig U-I4HYVZ3DFSQPMYEO`) holds what Box3D's solver says about wheel joints; DESIGN.md carries what this proof needs from it.

## Next
Finalize: all criteria hold; the merge is the lead's.

## Evidence
All from `physics/box3d.sh test` (builds Box3D, then `pomar test physics`), headless, no display or GPU: 10 passed, 0 failed; also passes with `pomar test physics --release`. A cold run (empty pomar C cache, Box3D built from scratch) is 4.1 s of Box3D build plus 0.23 s for the whole test run; a rebuild with nothing changed is 0.1 s.
- Pin and build: `physics/box3d` is the submodule at f555ee42084e0b43cbffa863f40bff8117c08896; physics/CMakeLists.txt adds it as a subdirectory with `BOX3D_DOUBLE_PRECISION OFF`, static, `EXCLUDE_FROM_ALL`, as goose_physics does; `-ffp-contract=off` is in 50 of 50 compile commands; libbox3d.a (1.49 MB) is linked by path from `#library("physics/lib/libbox3d.a")` plus pthread and m. A clean checkout builds it in CI: PR #7's job installs git, cmake, g++ and make in the Debian 13 container, checks out the submodule and runs `physics/box3d.sh test`, green on the final rebase (run 49724058479). The script refuses a submodule not at the gitlink or with modified tracked files, and DARG_BUILD is made absolute in tools/env.
- Binding: physics/box3d.pmr, 38 externs and the structs for ids, WorldDef, BodyDef, ShapeDef, WheelJointDef, MassData, Transform, Sphere and BoxHull, all by value where Box3D passes them by value. No C adapter: zero functions.
- Definitions against C (`test_*_matches_c`): size equal; every leaf of Box3D's default equal to what C reads (WorldDef 27 leaves, BodyDef 34, ShapeDef 28, WheelJointDef 45, BoxHull 48); each leaf moved alone to a value of its own and read back by C by field name, every other leaf unchanged. Swapping two same-default flags in the mirror fails it ("moving leaf 11 made C read 1.0 for leaf 11, expected 0.0"), so the check does bite.
- Settle: after 3 s with sleep off the chassis speed is under 0.01 m/s and all four wheels' travel is 0.0570 m against 0.0570 m predicted from the spring on the reduced mass (the chassis share, the two inverse masses and the anchor's lever arm, from the mass data Box3D reports back); the criterion allows 20 %.
- Motor: with the motors set on the explicitly woken car (5 rad/s, 200 N m) every wheel's spin speed reads 5.000 rad/s after 2 s, and the car has moved 3.127 m along +z (criterion: within 5 % of target). With sleep on, `test_a_sleeping_car_needs_waking_to_drive` asserts that a settled car is asleep, that setting the motors leaves it asleep and within 1 mm after 1 s, and that waking it lets the motors drive it more than 0.5 m; with the wake call removed that test fails.
- Teardown and determinism: the world is destroyed in each test and `world_is_valid` is false afterwards; two runs of settle and drive end with all five bodies' transforms equal bit for bit.
- Hooks: tools/test-hooks has a two-revision toy submodule and shows pre-commit using the index's gitlink, pre-push using each outgoing commit's own, and a missing revision stopping the push with the fix named; each fails against a hook that reads the checkout's HEAD instead (or has no missing-revision check).
- Reviews: astra's two B reviews (/opt/coding/share/darg/agent-herder/darg-pomar.b-review.01M9YF4MEPKRQXDTFFQNYCY0NV.7.md, needs changes, all fixed) and the final one (darg-pomar.b-final-review.01M9YM6HNS5NN4Y6AZ3FN25Z1X.7.md, one blocking and three non-blocking, all fixed). Merge into pomar, after S1's, is the lead's after hand-back.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning: toolchain (pomar): `#library` took a path to a static archive relative to where pomar runs and `#c_source(..., include = ...)` compiled test-only C in a `_test` file, so Box3D needed no pomar-side build support; the cost is that every pomar command must run from the repo top, and Box3D's cmake step is outside pomar (4.1 s cold on 16 cores, 29 s of CPU) (recorded as L-D7P4YRP35IE64ZGI)
- [x] learning: FFI (pomar): the ABI crossed everything with no adapter: WorldDef (about 150 bytes) returned by value, a 52-byte MassData and a 28-byte Transform by value, a BoxHull with array fields returned by value, an enum as `i32`, `?*T` for pointers, ids as small structs; std/vecmath's Vec3 and Quat have b3Vec3's and b3Quat's layout and cross as they are. What pomar cannot do: take an extern's address (`a C function has no address here`), so a table of C functions needs a pomar wrapper per function; there is no offsetof, so the layout test builds on addresses and `#cast` (recorded as L-GZCN7JGA37YTOIWD)
- [x] learning: friction (pomar): the language steers constructors (`fn Type.make`), `mut` on every `*mut` argument passed on, and `#alloc` through every caller up to the test; each is a compile error with the fix named, so the cost was one round of edits, not time lost (recorded as L-AW2FYPJ4AN6OMJFC)
- [x] learning: correctness (pomar): a pomar test that sets every leaf of a definition to a distinct value and reads it back through C by field name caught a bool mirror swap only once each leaf moved on its own; two same-default flags flip to the same value together. A layout check needs one-at-a-time moves, and it must run on every Box3D bump (the enum as i32 is a promise the compiler cannot check) (recorded as L-45OUMV3VUSKRGBC4)
- [x] learning: correctness (Box3D): the wheel joint's spring is exactly the soft constraint on the reduced mass the W design derived: travel 0.0570 m measured against 0.0570 m predicted from `1 / (1/m_chassis + 1/m_wheel + lever terms)` and `m_eff (2 pi f)^2`; the spin motor reaches its target to 0.001 rad/s; a sleeping car ignores motor setters and stays asleep, so the wheel seam must wake it (recorded as L-IC5C5BYVPS33XTCL)
- [x] learning: correctness (Box3D): the axes the W design took from the solver hold at this revision: the wheel slides along frame A's x and spins about frame B's z, and a positive spin speed drives the car along +z when B's z is world +x (recorded as L-IC5C5BYVPS33XTCL)
- [x] learning: performance: Box3D steps this 6-body car in 15 to 20 microseconds a step (600 steps in 9.1 ms with a --release pomar program, 12.2 ms debug; the Box3D archive is the same -O2 one in both), single worker; not a benchmark, W9 is where workers are compared (recorded as L-YX6ZUXSKCVDXM2D6)
- [x] learning: process: the repo's core.hooksPath points the shared checkout's Goose hooks (compiler-pin check) at every worktree; a pomar-line commit needed `git -c core.hooksPath=/dev/null` until S1's hooks land (covered by L-PRAXW2ORLT2LCECF)
- [x] backlog: bind the further Box3D calls W needs (steering, joint limits and motor getters, friction callback, cylinder hull, body velocities) as W asks for them; each gets a leaf-list entry in the layout probe (recorded as B-GWSAMYUH6QLSSO3Y)
- [x] backlog: S1's CI: Box3D's build is 29 s of CPU cold, so cache the build directory on the Box3D submodule commit (dropped: Box3D builds in about 4 s in CI, a cache would cost more than it saves)
- [x] learning: process: a submodule needs its pinned sources in the hooks, REUSE, CI and the build, as pinned (recorded as L-CGUCS3W43FKCOZMN)

## Log
- 2026-12-16 initialized
- 2026-12-16 criteria and DESIGN.md written from D-75UCGDI4NJ6HMGKU, pomar's FFI spec and the Goose line's W design
- 2026-12-16 carry-over review: Box3D built by its own CMake for parity (-ffp-contract=off), archive linked by path; proof measures travel, runs with sleep off, round-trips definitions through C
- 2026-12-16 phase initialize → execute
- 2026-12-16 Box3D arrives as a git submodule at physics/box3d, pinned to f555ee42 (the commit hash is the digest; a fetch script would add a second integrity mechanism for no gain, and a submodule is the form Goose vendors it in). Built by physics/CMakeLists.txt, which pulls Box3D's CMake in as a subdirectory as goose_physics does (single precision, static, EXCLUDE_FROM_ALL), driven by physics/box3d.sh into /scratch; -ffp-contract=off is in all 50 compile commands. MIT annotated in REUSE.toml with LICENSES/MIT.txt; `reuse lint` needs `--include-submodules` to see it
- 2026-12-16 binding, layout test and car proof written; 10 tests pass, no C adapter; see Evidence
- 2026-12-16 astra review: REUSE annotation of the Box3D submodule made per-file (sokol zlib, rapidhash, verstable, qsort, jsmn, tiny_obj_loader MIT, stb_truetype MIT or Unlicense, earcut ISC from upstream), checked by reuse --include-submodules lint
- 2026-12-16 astra review fixes: body_set_awake and joint_wake_bodies are #alloc; pointer slots copied as bytes; the layout probe counts its leaves at compile time and guards sizeof(b3BodyType); the sleep test asserts the wake call is what lets the motors drive the car, and destroyed worlds are asserted invalid. CI wiring (finding 5) waits for S1
- 2026-12-16 rebased onto S1; build script on tools/env and tools/pomar; tools/check and the hooks read the submodule; CI installs git, cmake and g++, checks out the submodule and runs the proof (no build cache: Box3D builds in about 4 s)
- 2026-12-16 rebased onto pomar after S1 merged (222d515): hooks' add_submodules takes the gitlink's revision, so every outgoing commit's snapshot gets Box3D as of that commit; CI keeps its pre-checkout git install and submodules: true
- 2026-12-16 astra final review: DARG_BUILD absolute in tools/env; tools/test-hooks covers the submodule snapshots; box3d.sh refuses modified Box3D sources; Evidence updated
- 2026-12-16 phase execute → finalize
- 2026-12-16 finalize: harvest recorded (7 learnings, 2 backlog items, one item covered by an existing learning, one dropped); the earcut ISC annotation awaits the owner (backlog)
