---
phase: initialize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A headless pomar test drives a box car with skelly's dry 4x4 figures, at 9.81 m/s2 and skelly's 0.5 rad lock, on four Box3D wheel joints behind a wheel seam (build, apply, read), through scenarios W0 to W12 (joint frames, rest, drive, braking, steering, suspension travel, a grip change, a landing from a drop, stability across steps, wheel shape, thin obstacles, a tilt table), each with a pass bound computed from the car's spec and its reason
  - The world uses the milestone's tyre friction rule (milestone PLAN.md) through one friction callback written in pomar, and W3.4 and W7 show a patch's effective grip within their bounds or stand as the evidence against the rule
  - The findings (what works, what misbehaves, which joint and solver settings matter) are recorded as learnings, each set against the Goose line's run at the same Box3D revision, and any failure that argues for cast-based wheels is stated with its test
  - 'The box car''s spec is one removable file: the seam and the scenarios take a vehicle spec as data, so S4 reruns them on the 4x4''s spec and deletes the box car without touching them'
  - The pull request into pomar is merged after an astra review, and a learning records the slice's evidence on toolchain, development friction, FFI, correctness and performance, separating pomar from Box3D
---

# slice/wheel-joint-fixture

## Purpose
Find out early whether Box3D wheel joints, called from pomar, give a car that grips, steers, brakes, rides its suspension and lands without blowing up, before the 4x4 depends on them (D-RVOUF5ERZNJVVNK6), and compare what pomar's run measures with the Goose line's run on the same Box3D.

## Scope
In: the shared world settings with the friction callback (first pull request, which S3 and S4 build on); the box car spec as one removable file; the wheel seam (build, apply, read); the binding calls these need, added to B's module with layout tests; the harness; scenarios W0 to W12 with computed bounds; the findings as learnings set against the Goose run.
Out: the 4x4's real driveline, torque curve and tyre curve (S4); drawing (W is headless); the course (S3); the cast-based wheel itself (only the evidence for it).

## Context & constraints
- Adapted from the Goose line's W (U-I4HYVZ3DFSQPMYEO, retired here; `dp dig U-I4HYVZ3DFSQPMYEO`) and the lead's calls on it; the Goose line's run of it on the same Box3D (branch `slice/wheel-joint-fixture`, 738cfd9) is comparison evidence, its solver findings adopted up front (DESIGN.md).
- Grip: the milestone's tyre friction rule (PLAN.md "Tyre friction rule").
- Binding: D-RVOUF5ERZNJVVNK6 (wheel joints first, switch only on a failed test), D-VI6GHHVTED4CSCEW (skelly is the source of driving values), D-F3G7J4PTL2L7V7IN (command boundary, determinism), D-75UCGDI4NJ6HMGKU (FFI evidence, adapters only where forced).
- Needs S1 (U-AX4RWFYEIX2RPTSY: test runner, tuning content, command struct) and B (U-EYDT2WWLGYPPFMZW: the binding, extended here); headless only.

## Next
Initialize: the lead reviews the criteria and DESIGN.md and takes the owner's answers on the parity run and the restated bounds. Once S1 and B have merged, execute: the world settings and friction callback as the first pull request, then W0, then W1 to W12 in order.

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
- 2026-12-16 criteria and DESIGN.md carried from the Goose line's W (U-I4HYVZ3DFSQPMYEO), recomputed for skelly's dry 4x4, 9.81 m/s2, a 0.5 rad lock and the milestone's friction rule, with the Goose run's solver findings adopted and its disproved bounds restated
