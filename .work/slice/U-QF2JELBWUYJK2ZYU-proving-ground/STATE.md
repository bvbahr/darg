---
phase: finalize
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
Out: dynamic props (S5c), heightfields and terrain meshes (milestone 2), any vehicle, input bindings for driving.
Paved regions are built as meshes from the course's boxes (Harvest), not authored as meshes.

## Context & constraints
Built on S1 (`slice/toolchain-loop-ci`): forward is +z (`src/frame.goose`), content is checked by `src/content.goose`,
drawing goes through `src/render.goose`, the follow camera's tuning lives in `content/look.json`. DESIGN.md's
"Assumed from S1" predates that and is read against it.

## Next
Harvested and in finalize: close the slice, then the lead merges PR 8 after green CI

## Evidence
- Course format and load-time refusals: `src/course.goose`, `src/course_load.goose`, `src/course_world.goose`;
  `src/tests/course_tests.goose` refuses one mutation of the fixture course per row of DESIGN's rules table, including
  the physics stage (coplanar hull, interior and on-face hull points, a start floating, buried, sloped, over no ground
  and with its envelope in an element).
- The shipped course (`content/course/`, nine files, DESIGN section 2) loads and passes every check; `sim::create`
  builds it into a world with multiply friction mixing and moves its targets by step count; darg draws it from the
  bodies' hulls and the paved regions' triangles (`src/mesh.goose`).
- Paved regions: `src/paving.goose` finds the level boxes that meet edge to edge at one height (the shipped
  course has four: the straight with its gravel trap, the skid pad's seven tiles, the rollover lane, the walls) and
  triangulates each as one closed mesh with shared seam vertices; `src/course_world.goose` builds it as one static
  body with per-triangle materials. `src/tests/paving_tests.goose` holds every region closed (each edge crossed once
  each way) and covering its slabs' tops and bottoms; `src/tests/course_tests.goose` refuses boxes at one height that
  overlap or meet with different bottoms; `src/tests/course_world_tests.goose` probes every drawn region triangle
  (68 on the lanes fixture, 268 shipped) with a ray that must hit it there, facing that way, of that material,
  and draws exactly the paving's triangles, some wherever there is a region (mutation: drawing none fails it).
  A region's mesh is given all the course's materials, and goose_physics takes at most 255 for a mesh shape:
  `course_load` refuses a 256th, and `course_tests` builds 255 with the last on a region (mutations: a limit of 256
  aborts the suite in the binding, 254 refuses the 255).
  A box is level by whichever of its faces is all at its highest point in the world, wound one way seen from above:
  `src/tests/fixtures/paving/turned.json` paves an upright, a rolled-over and an on-its-side slab as one closed
  region (mutations: only the local +y face, or no rewinding, each fail it).
  Slabs touching only at a corner on a region's edge get a vertex each there, so no edge carries four walls:
  `src/tests/fixtures/paving/ring.json` (a 3 by 3 grid without its centre and north-east tile) paves closed
  (mutations: no split fails its closure; splitting every vertex fails six seam rolls).
- Target turns: a target stands at a waypoint and turns at pi/8 (a sixteenth of a revolution) per step, half Box3D's cap, so its
  kinematic body keeps the pose it is drawn at. `src/tests/target_tests.goose` times the turns by hand and holds
  every step to pi/8; `src/tests/sim_tests.goose` runs `src/tests/fixtures/turns/` (an L out and back) and
  finds the body within 0.0029 rad and 1 mm of its drawn pose through the quarter and half turns (mutation: a half
  turn per step misses by 2.36 rad).
- The struck cube is held to more than 1 m across the ground from where it was dropped (mutation: a target that is
  only a sensor fails it).
- Seams, a 0.375 m ball at 14 m/s, worst change of clearance after settling; bound 3 mm. Lanes fixture: run-up to dry
  lane 95.3 mm before, 0.18 mm after; run-up to ice lane 95.3 / 0.18; across the four lanes 283 / 0.18; approach to
  kicker toe 0.37 / 0.37. Shipped course: run-up to dry lane 76.3 / 0.18; run-up to ice lane 76.1 / 0.18; across its
  four lanes 152 / 0.27; lanes into gravel trap 76.5 / 0.18; skid pad east strip over ice, middle and wet stripe
  381 / 0.18; wet stripe to west tile 76.3 / 0.18; south tile over ice to north tile 80.9 / 0.18; rollover lane over
  ice into run-out 95.1 / 0.18; J1 toe 0.27 / 0.27; J2 toe 0.37 / 0.37. "Before" is the same test with the merge
  disabled once (11 of 14 crossings fail; the three toes do not).
- The seam experiment (`/scratch/agent2/darg/U-QF2JELBWUYJK2ZYU/exp/seam.goose`, same ball, rise after the seam,
  not spinning / spinning): two boxes 143 / 96 mm; a compound of two box hulls 143 / 96 mm; two meshes 141 / 79 mm;
  one mesh with the seam's vertices duplicated (unwelded, or welded at tolerance 0) 141 / 77 mm; one mesh with a
  T-junction 141 / 77 mm; one mesh whose triangles share the seam's vertices 3.4 to 3.7 / 0.15 mm, with or without
  `identify_edges` and with per-triangle materials 0.9 / 0.12. A 24-sided cylinder hull bumped 130 to 140 mm on boxes.
- Screenshot `07-paved-overview.png`: the paved regions draw as before, materials and tiles in place.
- Free camera: `src/free_camera.goose` (flies, jumps to starts, rides with targets) behind its own command and
  bindings (`src/free_camera_bindings.goose`); `src/tests/free_camera_tests.goose` checks its maths and bindings
  headless. `mise-tasks/boundary`, run by `mise run check`, refuses any import path from `sim` to a device, window,
  camera or drawing module.
- Physics: `src/tests/course_world_tests.goose` holds the fixture, the lanes fixture and the shipped course to
  their rules with no per-element code: bodies named by id (a paved region's by its first), hulls drawn from their
  corners, ground under all
  one-metre census points of the shipped course with no two materials at one height, and 1 m-spaced cubes
  dropped on every element's exposed top resting or sliding as slope and grip say (the dirt ladder: g05 to g45
  hold, g100 slides). A box's drops are sampled on its upper face in the world (`paving::upper_face`), and the
  turned fixture runs them too (mutation: sampling the local +y face drops off the on-its-side slab). A cube slid at 8 m/s stops within 0.5 % of v^2/(2 mu g) on dry, wet, loose, ice and dirt.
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
- [x] decision: friction mixing is multiply and the tyre's friction 1.0, so a surface's friction is the grip coefficient it names (Box3D's default geometric mean takes the square root of the product, so every contrast between surfaces shrinks to its square root); shared with S1's world creation and W → covered by W's D-D6H3QNYNRVQ63EBN (multiply, with the tyre at 0.78 and surfaces as ratios against it)
- [x] decision: the proving ground is a multi-part JSON course whose drawn geometry is built from the collision points, with two flat layers (ground 0, paved +0.02) so no surfaces are coplanar → D-LP6OOQFXMUU32H5P
- [x] decision: a scripted target is simulation state, a pure function of the step count, and the free camera is view state with its own command boundary → D-7AZD5LKLIELXLCGC
- [x] learning: Goose's `return ... from` labelled return cannot be shared across modules; shared content checks use `exception::throw` → added to L-52LCID3GD45M2PME
- [x] learning: `goose check` treats every non-generic function as a root, so a content check that nothing calls yet (a throw outside any handler) fails the check; add a check with its first caller → already in L-52LCID3GD45M2PME
- [x] learning: Goose string `match` patterns are not supported (integer constants only); name-to-enum lookups are if-chains → added to L-52LCID3GD45M2PME
- [x] decision: the free camera is `free_camera` (S1's `camera` is the follow camera) and its tuning lives in `content/look.json` beside the follow camera's, with S1's `_degrees` key names; DESIGN said `content/tuning.json` and `_deg`, written before S1 split look from tuning → D-7AZD5LKLIELXLCGC
- [x] backlog: S1's 1 m grid shimmers into moiré on far surfaces and on side faces seen edge-on (walls, kickers, the causeway); fade it with distance or mip it → B-T6UQJIUDAYQWMYOY
- [x] backlog: dynamic props for S5c need a `props` array and a dynamic body kind in the course format → B-EQGV36I4QUHZ25ED
- [x] learning: a target turned past Box3D's rotation cap (pi/4 a step) is left behind its drawn pose; within it a pi/8 step falls about 0.003 rad short and does not add up → L-7LIDQMWPVVIQYZOF
- [x] learning: a goose_physics mesh shape takes at most 255 materials, and the misuse is sticky, aborting at a later `physics::check` → L-6JJLEMEGT4QHZDLX
- [x] learning: Box3D throws a rolling wheel off a butt seam between two bodies: a 0.375 m sphere at 14 m/s rests a slop (5.7 mm) deep, meets the next body's top edge as a step, and is thrown 9.5 cm onto a lane, 28 cm across four lanes and 8 to 14 cm over two bare boxes; a 24-sided cylinder hull likewise. Two boxes, a baked compound of two hulls, two meshes and one mesh whose seam vertices are not shared all bump; only one mesh whose triangles share the seam's vertices rolls flat (0.15 mm). A profile's toe meeting a slab does not bump (0.4 mm). Measured by `src/tests/course_world_tests.goose` and `/scratch/agent2/darg/U-QF2JELBWUYJK2ZYU/exp/seam.goose` → L-CRXBWJ2RTU4MWJEA
- [x] decision: each paved region (the level boxes that meet edge to edge at one height) is built as one static triangle mesh whose seams share their vertices, with per-triangle materials, derived at build time from the course's boxes, which stay the authored source. Box3D makes a contact per body pair and smooths an edge only between triangles of one mesh that share it, so a butt seam between two bodies throws a wheel 8 to 38 cm; a compound of hulls (DESIGN's fallback, 143 / 96 mm), separate meshes (141 / 79 mm) and one mesh with unshared seam vertices (141 / 77 mm) all bump, one mesh with shared vertices does not (0.15 mm). Boxes at one height that overlap, or meet with different bottoms, are refused, as neither is one closed slab → D-PZVM2FTP3H7WUILL (structural)
- [x] learning: Box3D rests a contact on a mesh one linear slop (5 mm, `B3_MESH_REST_OFFSET`) shallower than on a hull, so a wheel crossing from a paved region onto a hull at the same height drops 5.3 mm (measured on the lanes fixture's kicker toe at a lane's end) → L-CRXBWJ2RTU4MWJEA
- [x] learning: goose_physics' `closest_point(body, …)` skips mesh shapes (returns 3.4e38) and `closest_point(shape, …)` crashes on a mesh shape; the seam test measures clearance by growing a ball with `overlap_shape` instead. Worth reporting upstream → L-6JJLEMEGT4QHZDLX, and a note on B-XDHRCXRIXJMAFT3W
- [x] backlog: a ramp whose toe meets a paved region's edge drops a wheel 5 mm onto it (mesh to hull); the shipped jumps have approach slabs of their own (hull to hull, 0.3 mm), but a course could put a kicker at a lane's end. Join such a ramp into the region's mesh, or refuse it at load → B-5ZRT5ARQQCBEBPYC
- [x] learning: a cube dropped on a hill's crest needs samples off the crest's edges; the drop test samples each element's top at its centre and a 4 by 4 grid at the eighths, not DESIGN's centre and quarter points, which fall on the crests of the 100 % hill → L-DY6Z4GAN47CUAWG3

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
- 2026-12-16 Lead's call: fix the butt seams in S3. Paved regions are one mesh each; every seam held to 3 mm on the lanes fixture and the shipped course
- 2026-12-16 Merged main (W slice, goosew shadow job); W's scenario worlds take the course's friction mixing from sim::FRICTION_MIXING; 1065 checks pass, 624 of them W's
- 2026-12-16 Review finding 1: a course is refused at load past the binding's 255 mesh materials
- 2026-12-16 Review finding 2: a slab's top is its upper face in the world, however the box is turned
- 2026-12-16 Review finding 3: slabs touching only at a corner keep their vertices apart there
- 2026-12-16 Review finding 4: targets turn in place within Box3D's rotation cap, body and drawing agree
- 2026-12-16 Review finding 5: the strike is measured from the cube's drop point
- 2026-12-16 Review finding 6: leaving inspection frees the captured cursor
- 2026-12-16 Review finding 7: the drawn paving is probed triangle for triangle against the paving's count
- 2026-12-16 astra's re-review approves; its nits: the drop test samples a box's world upper face (paving's rule) and runs on the turned fixture, and the target's turn rate and timings are stated as pi/8 per step
- 2026-12-16 harvested into D-PZVM2FTP3H7WUILL (structural), D-LP6OOQFXMUU32H5P, D-7AZD5LKLIELXLCGC, L-CRXBWJ2RTU4MWJEA, L-7LIDQMWPVVIQYZOF, L-6JJLEMEGT4QHZDLX, L-DY6Z4GAN47CUAWG3, two lines in L-52LCID3GD45M2PME, B-T6UQJIUDAYQWMYOY, B-EQGV36I4QUHZ25ED, B-5ZRT5ARQQCBEBPYC and notes on B-XDHRCXRIXJMAFT3W and B-I3ILTVEBYIJMT373; the friction decision is W's D-D6H3QNYNRVQ63EBN
- 2026-12-16 phase execute → finalize
