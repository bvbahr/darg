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
Built on S1 (`slice/toolchain-loop-ci`): forward is +z (`src/frame.goose`), content is checked by `src/content.goose`,
drawing goes through `src/render.goose`, the follow camera's tuning lives in `content/look.json`. DESIGN.md's
"Assumed from S1" predates that and is read against it.

## Next
The lead's call on the butt-seam bump (Harvest): it argues for building paved regions as one mesh, a change DESIGN
did not foresee. The owner's look at the screenshots, then finalize.

## Evidence
- Course format and load-time refusals: `src/course.goose`, `src/course_load.goose`, `src/course_world.goose`;
  `src/tests/course_tests.goose` refuses one mutation of the fixture course per row of DESIGN's rules table, including
  the physics stage (coplanar hull, interior and on-face hull points, a start floating, buried, sloped, over no ground
  and with its envelope in an element).
- The shipped course (`content/course/`, nine files, DESIGN section 2) loads and passes every check; `sim::create`
  builds it into a world with multiply friction mixing and moves its targets by step count; darg draws it from the
  bodies' hulls (`src/mesh.goose`).
- Free camera: `src/free_camera.goose` (flies, jumps to starts, rides with targets) behind its own command and
  bindings (`src/free_camera_bindings.goose`); `src/tests/free_camera_tests.goose` checks its maths and bindings
  headless. `mise-tasks/boundary`, run by `mise run check`, refuses any import path from `sim` to a device, window,
  camera or drawing module.
- Physics: `src/tests/course_world_tests.goose` holds the fixture, the lanes fixture and the shipped course to
  their rules with no per-element code: bodies named by id, each drawn from its hull's corners, ground under all
  261 696 one-metre census points of the shipped course with no two materials at one height, and 1 m-spaced cubes
  dropped on every element's exposed top resting or sliding as slope and grip say (the dirt ladder: g05 to g45
  hold, g100 slides). A cube slid at 8 m/s stops within 0.5 % of v^2/(2 mu g) on dry, wet, loose, ice and dirt.
  `src/tests/target_tests.goose` times paths against hand values; `src/tests/sim_tests.goose` holds the kinematic
  body to its path after 600 steps and replays targets and a struck box exactly.
- Screenshots under xvfb (lavapipe), `/scratch/agent2/darg/U-QF2JELBWUYJK2ZYU/shots/`: the straight's start
  (`01`), the jump complex (`02`, `03`), the rough lanes (`04`), the rollover rig (`05`) and the pace target 0.6 s
  apart on the straight (`06-target-f500`, `06-target-f900`). Scale reads right against the 1 m grid and the 13 m
  posts; faces shade by slope; no depth fighting between markers and paving; the far grid and grazing side faces
  alias into moiré (backlog above).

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
- [ ] learning: `goose check` treats every non-generic function as a root, so a content check that nothing calls yet (a throw outside any handler) fails the check; add a check with its first caller
- [ ] learning: Goose string `match` patterns are not supported (integer constants only); name-to-enum lookups are if-chains
- [ ] decision: the free camera is `free_camera` (S1's `camera` is the follow camera) and its tuning lives in `content/look.json` beside the follow camera's, with S1's `_degrees` key names; DESIGN said `content/tuning.json` and `_deg`, written before S1 split look from tuning
- [ ] backlog: S1's 1 m grid shimmers into moiré on far surfaces and on side faces seen edge-on (walls, kickers, the causeway); fade it with distance or mip it
- [ ] backlog: dynamic props for S5c need a `props` array and a dynamic body kind in the course format
- [ ] learning: Box3D throws a rolling wheel off a butt seam between two bodies: a 0.375 m sphere at 14 m/s rests a slop (5.7 mm) deep, meets the next body's top edge as a step, and is thrown 9.5 cm onto a lane, 28 cm across four lanes and 8 to 14 cm over two bare boxes; a 24-sided cylinder hull likewise. Two boxes, a baked compound of two hulls, two meshes and one mesh whose seam vertices are not shared all bump; only one mesh whose triangles share the seam's vertices rolls flat (0.15 mm). A profile's toe meeting a slab does not bump (0.4 mm). Measured by `src/tests/course_world_tests.goose` and `/scratch/agent2/darg/U-QF2JELBWUYJK2ZYU/exp/seam.goose`
- [ ] backlog: build each paved region as one triangle mesh with shared seam vertices and per-triangle materials, so a wheel crosses grip changes and tile seams without a bump; DESIGN's fallback (a compound of hulls) does not help. Affects the build stage, the drawing and W's wheel bodies; the seam test then holds butt seams to 3 mm
- [ ] learning: a cube dropped on a hill's crest needs samples off the crest's edges; the drop test samples each element's top at its centre and a 4 by 4 grid at the eighths, not DESIGN's centre and quarter points, which fall on the crests of the 100 % hill

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 design written in DESIGN.md: format, layout, camera and target, tests, risks; open questions for the owner
- 2026-12-16 Lead calls after astra review: keep every feature (the rollover rig is the only repeatable tip test); grip starts at the realistic values (ice 0.12) and is revisited after the first drive; friction mixing is multiply with the tyre's own friction, shared with W. Owner asked test speed and layout (sheet /opt/coding/share/darg/s3-ground/s3-ground.ask.json).
- 2026-12-16 Owner (s3-ground sheet): road speed 100 km/h, layout as separate zones off one straight; DESIGN.md settled accordingly
- 2026-12-16 Execute on S1's branch: the course format, its three-stage loader and refusal tests against a fixture course
- 2026-12-16 The course replaces S1's ground box: built into the world, drawn, its content shipped (written once by a throwaway script, hand-owned now)
- 2026-12-16 Rebased on main after S1 merged; the free camera opens darg over the course, Tab switches to driving the box
- 2026-12-16 The physics tests of DESIGN section 4; two buried rubble rocks raised; butt seams bump a wheel, measured and escalated
- 2026-12-16 Screenshots of the start, jumps, rough lanes, rollover rig and a moving target, judged
