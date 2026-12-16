---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A headless test drives a box car on four wheel joints through joint frames, steering, braking, suspension travel, a grip change and a landing from a drop, each with a pass condition
  - The findings (what works, what misbehaves, which joint and solver settings matter) are recorded as learnings, and any failure that argues for cast-based wheels is stated with its test
  - The box car itself is removed once its tests and findings are kept
---

# slice/wheel-joint-fixture

## Purpose
Find out early whether Box3D wheel joints, as Goose exposes them, give a car that grips, steers, brakes, rides its suspension and lands without blowing up, before the 4x4 depends on them (D-RVOUF5ERZNJVVNK6).

## Scope
In: the box car spec, the wheel seam, scenarios W0 to W12 with pass bounds, the settings that matter (DESIGN.md).
Out: the 4x4's real driveline and tyre curve (S4), Goose code before S1 merges.

## Context & constraints
Box3D wheel joint axes differ from the Goose comment (see DESIGN.md source 1). Brakes, drive, tyre friction and travel are sized from skelly's 4x4 (vehicles.json); the ride is skelly's raycast 2 Hz, 0.7.


## Next
Code waits for S1's merge; then a Sonnet coder builds W0 first (the axis probe).

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: Box3D wheel joint axes: suspension along frame A's x, spin about frame B's z, steering about A's x; Goose's WheelJointDef comment says otherwise (confirm with W0)
- [ ] learning: suspension hertz acts on the joint's reduced mass (about the wheel mass), so body frequency needs the m_eff conversion (confirm with W1 ring-down)
- [ ] learning: wheel bodies need allow_fast_rotation, else spin clamps at 0.25 pi / dt (17.7 m/s for the 0.375 m wheel at 60 Hz)
- [ ] learning: constraint_force on a wheel joint looks stale in b3GetWheelJointForce; take wheel load from contact manifolds
- [ ] decision: tyre friction 0.78 with MIX_MULTIPLY, conditional on W3.4 and W7
- [ ] decision: wheel and chassis separated by collide_connected = false, no group filter
- [ ] backlog: slip-angle sweep for a progressive grip curve (S5a)
- [ ] backlog: tilted or three-wheel landings and rollover (S5b)
- [ ] backlog: report the b3GetWheelJointForce bug upstream

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 DESIGN.md written: box car, scenarios W0 to W12, values from skelly's 4x4
- 2026-12-16 Lead on the design's open calls: driving values follow the owner's rule that skelly is the source (steering lock from skelly's vehicles.json, not skelly-assets' comment; ride and tyre stand-ins stay until S2's rework finds skelly's figures); gravity 9.81 m/s² for the real weight; the box car's spec is deleted after S4 and its tests rerun against the 4x4's spec.
