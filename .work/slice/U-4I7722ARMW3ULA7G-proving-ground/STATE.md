---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - The course is JSON content of static boxes and hulls in named part files, read by content readers that take bytes or a source and touch no filesystem, validated at load through S1's shared content module with every refusal naming the file, the record and the cause, built through B's binding into the sim's first Box3D world (its lifetime and per-body poses owned here) and drawn from the same points that built its shapes
  - It has run-up and braking space, slopes, bumps, kerbs, edges, patches of different grip, a wholly dry reference circle on the skid pad and named, repeatable start points, each start checked at load against the ground under it by a ray and for clearance by an envelope overlap query, with fixtures that make the census and the start check fail
  - 'Surface grip follows the milestone''s tyre friction rule (milestone PLAN.md): the friction callback from W''s world settings multiplies the two frictions, and a headless test stops a rotation-locked slider on each grip slab within 10 % of the distance the rule predicts'
  - A rolling wheel-sized sphere crosses every butt seam of equal-height slabs with its displacement from its settled height within 3 mm, passing as built or after the seam fallback in DESIGN.md
  - A free camera, view state with its own command boundary whose home pose frames the whole base, and scripted kinematic targets, pure functions of the step count that snap when they cannot collide and turn at a bounded rate when they can, let the course be inspected without a vehicle, and S1's import check keeps the camera out of the simulation
  - The pull request into pomar is merged after an astra review, and a learning records the slice's evidence on toolchain, development friction, FFI, correctness and performance, separating pomar from its libraries
---

# slice/proving-ground

## Purpose
Give the 4x4 a hand-built course near the origin to be driven and judged on (D-DD5YX23AM4W3IDTS), as JSON content built into a Box3D world and drawn, inspectable with no vehicle.

## Scope
In: the course as JSON parts (static boxes, hulls, extruded profiles, materials, starts, scripted targets), its three-stage loader and checks, the sim's Box3D world with its lifetime and per-body poses, building the course into it, drawing it, a free camera with its own bindings, kinematic scripted targets, headless tests (refusals, census, seam, collision probes, planar friction, camera, target).
Out: dynamic props (S5c), heightfields and meshes (milestone 2), any vehicle, driving bindings, typed partial overrides (S4), the friction callback and world settings (W), the render contract's colour extension (S2).

## Context & constraints
- Adapted from the Goose line's S3 (U-QF2JELBWUYJK2ZYU, retired here; `dp dig U-QF2JELBWUYJK2ZYU`), keeping its owner's calls (100 km/h, separate zones off one straight) and lead's calls (every feature, realistic grip, ice 0.12).
- Grip: the milestone's tyre friction rule (PLAN.md "Tyre friction rule"), whose dry figure awaits the owner.
- Binding: D-DD5YX23AM4W3IDTS (bounded course of boxes and hulls near the origin), D-VYHUNOROGJHUMLAJ (content, refusal at load), D-F3G7J4PTL2L7V7IN (command boundary, fixed step).
- Needs S1 (U-AX4RWFYEIX2RPTSY: content module, sim and stepper, import check, render contract, window), B (U-EYDT2WWLGYPPFMZW: binding, extended here) W's first pull request (U-OMJTIPX336RZR5EK: import boundary, world settings and the friction callback) for stage 3, and S2 (U-GO4FAHXPAJENBQ6G: the render contract's colour) for the drawing; DESIGN.md lists each seam.

## Next
Initialize: the lead reviews the revised criteria and DESIGN.md. Once S1 and B have merged, execute: format and stages 1 and 2 with their refusal tests, the camera and target path, then (on W's first PR) the sim's world, the build stage, census, seam, probes and friction tests, drawing last.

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
- 2026-12-16 criteria and DESIGN.md carried from the Goose line's S3 (U-QF2JELBWUYJK2ZYU), adapted to pomar: S1's content module, B's binding, W's world settings, and grip as surface factors under the milestone's friction rule
- 2026-12-16 design review (astra): S3 owns the sim's world and poses; target orientation policy; collecting ray and overlap queries with fixtures; probe split into collision and planar friction; dry reference circle; camera framing; seam baseline and pass after fallback; readers take bytes; figures corrected
- 2026-12-16 phase initialize → execute
- 2026-12-16 first PR, stages 1 and 2: the reader gained records, vec2/vec3 lists, booleans, optional keys and a finite check; src/content/course reads a root and parts from text and assembles them, with a fixture course and a refusal test per rule. Messages follow the DESIGN table but integer ranges print as floats ("from 2.0 to 200.0"), the reader's existing form
- 2026-12-16 target path: sim/target_path builds a stage timeline (moves and in-place turns) from waypoints and gives the pose as a closed form of the tick; a segment runs at the speed of the waypoint it leaves, as the DESIGN says
- 2026-12-16 shipped course: eight parts and a root under content/course, generated once by a throwaway script and hand-owned after; loader/ holds the file access (documents, course_files), main reads its documents through it
