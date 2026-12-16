---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - The course is JSON content of static boxes and hulls, validated at load with clear errors, collidable and drawn
  - It has run-up and braking space, slopes, bumps, kerbs, edges, patches of different grip and named, repeatable start points
  - A free camera and a scripted moving target let it be inspected without a vehicle
---

# slice/proving-ground

## Purpose
Give the 4x4 a hand-built course near the origin to be driven and judged on (D-DD5YX23AM4W3IDTS).

## Scope
In: the course as JSON parts (static boxes, hulls, extruded profiles, materials, starts, scripted targets), its loader and checks, drawing it, a free camera, a kinematic scripted target, headless tests.
Out: dynamic props (S5c), heightfields and meshes (milestone 2), any vehicle, input bindings for driving.

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
Code waits on S1 (PR #1) merging; then implement DESIGN.md.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: friction mixing is multiply and the tyre's friction 1.0, so a surface's friction is the grip coefficient it names (Box3D's default geometric mean squares every contrast); shared with S1's world creation and W
- [ ] decision: the proving ground is a multi-part JSON course whose drawn geometry is built from the collision points, with two flat layers (ground 0, paved +0.02) so no surfaces are coplanar
- [ ] decision: a scripted target is simulation state, a pure function of the step count, and the free camera is view state with its own command boundary
- [ ] learning: Goose's `return ... from` labelled return cannot be shared across modules; shared content checks use `exception::throw`
- [ ] backlog: S1's command.goose says forward is -z, the vehicle frame (S2, glTF) says +z; reconcile before S4
- [ ] backlog: dynamic props for S5c need a `props` array and a dynamic body kind in the course format
- [ ] backlog: seam test fallback if butt-joined box tops bump a wheel: one hull per paved region with per-shape materials

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 design written in DESIGN.md: format, layout, camera and target, tests, risks; open questions for the owner
- 2026-12-16 Lead calls after astra review: keep every feature (the rollover rig is the only repeatable tip test); grip starts at the realistic values (ice 0.12) and is revisited after the first drive; friction mixing is multiply with the tyre's own friction, shared with W. Owner asked test speed and layout (sheet /opt/coding/share/darg/s3-ground/s3-ground.ask.json).
- 2026-12-16 Owner (s3-ground sheet): road speed 100 km/h, layout as separate zones off one straight; DESIGN.md settled accordingly
