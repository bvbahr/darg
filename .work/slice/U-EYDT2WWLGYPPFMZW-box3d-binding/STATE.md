---
phase: execute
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
Box3D is pinned and builds. Next: the binding module and the proof test (definitions against C, then the car).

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
- 2026-12-16 criteria and DESIGN.md written from D-75UCGDI4NJ6HMGKU, pomar's FFI spec and the Goose line's W design
- 2026-12-16 carry-over review: Box3D built by its own CMake for parity (-ffp-contract=off), archive linked by path; proof measures travel, runs with sleep off, round-trips definitions through C
- 2026-12-16 phase initialize → execute
- 2026-12-16 Box3D arrives as a git submodule at physics/box3d, pinned to f555ee42 (the commit hash is the digest; a fetch script would add a second integrity mechanism for no gain, and a submodule is the form Goose vendors it in). Built by physics/CMakeLists.txt, which pulls Box3D's CMake in as a subdirectory as goose_physics does (single precision, static, EXCLUDE_FROM_ALL), driven by physics/box3d.sh into /scratch; -ffp-contract=off is in all 50 compile commands. MIT annotated in REUSE.toml with LICENSES/MIT.txt; `reuse lint` needs `--include-submodules` to see it
