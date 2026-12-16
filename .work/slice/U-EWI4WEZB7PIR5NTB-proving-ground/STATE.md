---
phase: execute
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - The course on this branch (content/course, nine files) is JSON content of static boxes, hulls and profiles, read by the app and handed to the simulation's loader as an in-memory collection of part texts, the simulation calling nothing to obtain one; a headless test refuses one mutation of the fixture course per rule of the format (DESIGN.md, Content), each message naming the file, the record and the cause; a course of 255 materials builds, its 255th found by a ray on its triangle, and one of 256 is refused (D-PZVM2FTP3H7WUILL); and the shipped course loads
  - 'It is built through B''s binding into the simulation''s Box3D world, made by W''s world constructor: one body per element, target and prop, named by its record''s id (a paved region''s by its first), every drawn hull corner on its body''s within f32 rounding, and every drawn paved-region triangle probed by a ray that hits it there, facing that way, of that material as the hit''s material index and that index''s friction read back from the mesh say, a nonzero index among them'
  - 'It has run-up and braking space, slopes, bumps, kerbs, edges, patches of different grip and named, repeatable start points, the skid pad''s wholly dry circle (R 20 about (125, 0), start s5a_skidpad_dry_r20 and its ticks) among them: each start is refused at load unless ground lies within 2 mm below it, level within 3 degrees, with the envelope clear of every element; a census ray every metre finds ground everywhere on the base and no two surfaces of different materials within 1 mm in height'
  - 'Surface grip follows D-G56RCNKVLOCELJNC: a cube of friction 1.0 slid at 8 m/s stops within 10 % of v^2 / (2 mu g) on the dry, wet, loose, ice and dirt slabs, mu the factor content/course/surfaces.json ships, on the lanes fixture with those factors replacing its own and on the shipped course''s grip slabs; cubes dropped on every element''s exposed top rest within 8 mm on the flat, never pass below a surface, hold where tan of the slope is under 0.8 mu and slide 1 m or more where it is over 1.25 mu, with at least one element in each of the two (a 50 degree dirt fixture at the shipped factor for the slide)'
  - Each paved region is one closed static mesh whose seams share their vertices (D-PZVM2FTP3H7WUILL), a profile flush against a region is joined into it and any other contact refused at load (D-7RFQ2PGYNX7YMBXQ), and a 0.375 m sphere rolling at 14 m/s crosses every butt seam and joined toe of the lanes fixture and the shipped course with its clearance, the distance from its centre to the nearest static surface found by overlaps as on the Goose line, changing by at most 3 mm after settling
  - 'Scripted targets are kinematic bodies whose pose is a pure function of the step count, turning in place at waypoints by at most pi/8 a step, each with an optional collides key (default true, refused by name when it is not a boolean): a target with collides false filters out every contact, moves exactly as a collidable one, and tgt_orbit is one, so a cube placed on its path is not moved by it; their paths are timed against hand values, after every step the body stays within 1 mm and 0.004 rad of its path''s pose evaluated independently at that step, through quarter and half turns, a struck cube is moved more than 1 m from its drop point, and two simulations stepped alike end with identical target, prop and cube poses'
  - A part's optional props array authors dynamic bodies (an element's shape, material, placement and repeat, exactly one of mass or density), refused by name when malformed; props are built after the targets, weigh what was authored, settle under 1 mm in 3 s, are pushed by a moving target, and reset to their authored pose at rest and awake, also from asleep (D-YSJDWFH3TAOY6YOA); the shipped prop yard carries them
  - 'The simulation owns the course''s one Box3D world and the mesh data its shapes point at, while the loaded course stays its loader''s: a test in a process of its own, outside the ordinary test run, registers each mesh with its world as it is created and, observing Box3D''s allocator, shows every registered mesh freed exactly once, after its world is gone, and Box3D''s byte count back where it was, on a normal destroy, on a build refused at stage 3, and on a replacement built while the first simulation is live'
  - The simulation records every moving body's pose with full rotation each step; a body is drawn between its last two poses by the stepper's alpha, held by a headless test on a thrown, spinning prop at alpha 0, 0.5 and 1 against the body's transforms read around the step
  - 'A free camera, view state behind its own command and bindings, flies, jumps to the starts and home (0, 400, -250) at pitch -60 and rides with a target, so the course is inspected without a vehicle; headless tests hold its maths and bindings, a test that projects the base''s four corners inside the view from home, and the boundary checks keep it and its bindings out of src/sim'
  - 'Render checks under Mesa''s software GL, their frames never published: far gridded ground averages its cells'' mean with its squares straying under 1 % (no moire), the grid matches the lines'' counted share pixel by pixel within 0.006 on ground and on a wall lying in a grid plane, the course draws over the background, and a prop is drawn at its simulated pose; screenshots of the start, the jumps, the rough lanes, the rollover rig and a moving target are judged by the owner on dert, whose verdict is the evidence'
  - Every pull request merges into c3 with the C3 CI job green after an independent review, and a learning records the slice's evidence on the five dimensions, saying for each finding whether C3 or a library causes it (D-UJCKJY3HR4YHVRY7)
---

# slice/proving-ground

## Purpose
Give the 4x4 a hand-built course near the origin to be driven and judged on (D-DD5YX23AM4W3IDTS), inspectable with no vehicle, and give the simulation the Box3D world, per-body poses and interpolation that S4 builds the vehicle on.

## Scope
In: the course format, its loader and refusals over the content already here; paving, joined toes and the closure check; building the course into the simulation's Box3D world, whose lifetime, pose records and interpolation this slice owns; scripted targets; dynamic props and their reset; the stand-in moved into the world; the Box3D calls those need, added to B's binding; the free camera and its bindings; drawing the course, targets and props; the grid's render checks; headless tests.
Out: the physics import boundary, the world settings and the friction rule (W's first PR); the render contract's meshes, colour, mirroring, blending and framebuffer (S2's first PR); a reset command or key (S4); the vehicle; heightfields and authored meshes (milestone 2); lifting the joined-toe refusals (B-RSUB5NUEFPE6MT23) and snapping vertices to a grid (B-PPGYUJYCLSZDUCAZ).

## Context & constraints
- The Goose S3 is the authority for what is carried (milestone PLAN.md, S3 and Sources): `git show 45bd338^:.work/slice/U-QF2JELBWUYJK2ZYU-proving-ground/DESIGN.md` and `STATE.md`, its tasks grid moire, dynamic props and ramp-toe seam, and its tests at d4e4fb3. Pomar's S3 (`git show fa31fcd^:.work/slice/U-4I7722ARMW3ULA7G-proving-ground/DESIGN.md`) and its records are inputs, not constraints.
- Already on this branch: the shipped course and its fixtures (content/course, fixtures/course, lanes, paving, turns), the look with the free camera's section and the grid's line width (content/look.json), S1's content reader (src/sim/content.c3), pose with full rotation (src/sim/pose.c3), the stepper's alpha, the follow camera and the filtered grid shader (src/app/render.c3) with no render check holding it yet.
- B's binding is merged into c3 (b927375: src/physics, src/tests/physics_step.c3); W is in design; S2's design (U-ZIFGFO2FHLQZ444Y) owns the render contract's extension, and its first pull request is what S3 draws with.
- No threshold of the Goose S3 changes: a figure that depends on the tyre rule or the game's 240 Hz step is a prediction recomputed beside its threshold (milestone PLAN.md, "What parity fixes").
- Each divergence between the Goose and pomar lines that shapes S3 goes to the owner (D-5JO7DWGY6YPT64RZ); DESIGN.md lists them with the pull request each gates, and no pull request starts on one before its ruling. The criteria a ruling changes (the dry circle's start, non-contact targets, the ground's checks, the home framing) are rewritten here when it lands.
- B's step helper gives way to W's constructor and shared game-step entry, and every Box3D call S3 binds joins W's audited list (DESIGN.md, The binding).

## Next
PR 3 (the Box3D calls for the course) is in progress on its own branch; PRs 1, 6 and 7 no longer wait on rulings. PR 2 follows PR 1; PR 4 waits on W's first PR and on PRs 1 to 3.

## Evidence
- PR 3, the Box3D calls (criteria 2, 3, 6 and 8 build on them; none is met by this PR alone): every extern DESIGN's binding table gives S3 is bound in src/physics (calls.c3, types.c3, hull.c3, test_only.c3), each struct has its layout test (src/tests/physics_layout_tests.c3) and each call a headless use (src/tests/physics_hull_tests.c3, physics_mesh_tests.c3, physics_query_tests.c3, physics_body_tests.c3, teardown/allocation_tests.c3). `mise run test`: 92 tests and the teardown process's 1 pass; `mise run check` passes with the unbound check untouched.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the proving ground's four owner rulings (c3-s3-questions), with the why each option gave
- [ ] learning: Box3D at the pin gives a mesh shape the friction of its first material for shape_get_friction whatever base material the definition carries (it reads material zero), reports triangle index 0 and not -1 for a hull's ray hit, drops a mesh triangle whose area is below 0.01 of the linear slop squared (a tiny one with an area too), and reports as degenerate only a dropped one of three distinct indices (src/tests/physics_mesh_tests.c3, physics_query_tests.c3)
- [ ] learning: Box3D clones a hull into the world when a shape is made of it, de-duplicated by content, so the caller may free its own hull at once; B's comment in src/tests/physics_world_tests.c3 that the caller holds the hull is stale
- [ ] learning: a C3 test target's source glob takes `dir/*` (files of that directory only) and `dir/**`, not `dir/*.c3`, which is how the teardown process's directory stays out of the ordinary tests (project.json)
- [ ] decision: the test-only allocator pair (src/physics/test_only.c3) sits in the physics module for now; W's ruling on the binding's surface places it, and the target teardown-test exists from PR 3 with one test that PR 4 extends

## Log
- 2026-12-16 initialized
- 2026-12-16 Design written: the course over the content already here, the world and its poses as S4's base, seven pull requests, four divergences for the owner
- 2026-12-16 Design revised after review: Goose's nearest-surface seam clearance, the shipped friction factors in the grip tests, an in-memory part collection, the 255 material limit kept, targets checked against their path, one owner per Box3D call against W's list, teardown order tested through Box3D's allocator; the owner's questions put on a dert sheet
- 2026-12-16 Design revised after re-review: triangle material read through the hit's index, the teardown test in a process of its own registering every mesh, a temporary test-only world path for PR 3 until W, S2's PR 5 taking the hull accessor from PR 3, tgt_orbit's real meetings with the skid pad's circles
- 2026-12-16 design reviewed ready by astra (third round); owner sheet c3-s3-questions sent
- 2026-12-16 phase initialize → execute
- 2026-12-16 owner ruled the four divergences on sheet c3-s3-questions, each the recommended option: a wholly dry reference circle is added (R 20 about (125, 0), start s5a_skidpad_dry_r20); targets get a collides key, a non-contact target moving exactly as a collidable one, tgt_orbit non-contact; the 1 m analytic grid stays; the free camera's home is pomar's (0, 400, -250) at pitch -60 with a framing test. Criteria 3, 6 and 10 rewritten; criterion 11 stands as it is
- 2026-12-16 PR 3: the Box3D calls for the course bound with their layout tests and headless uses, on the temporary test-only world path (physics_step::game_world, which W's first PR replaces with world::create); the teardown-test target and task added for the allocator pair
- 2026-12-16 PR 3 reviewed by astra, seven findings fixed: the hull accessor's precondition, material zero behind a mesh's friction, the mesh area threshold and what is reported, the ray callback's integer arguments held with material ids above 32 bits, the sleeping body's target, stale comments, criterion 3's ticks
