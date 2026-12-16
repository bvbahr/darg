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
First PR (this one): the course content and its loader, the target path and the free camera, all headless. The second PR builds the course into the sim's Box3D world, draws it and wires the camera, and waits on W's world settings (U-OMJTIPX336RZR5EK) and S2's render extension (U-GO4FAHXPAJENBQ6G):
- the sim's Box3D world, the build stage, census, seam, probes and the start checks wait on W's first PR (U-OMJTIPX336RZR5EK: import boundary, world settings, friction callback), then on this slice's second PR;
- the friction tests wait on W's friction callback;
- drawing the course waits on S2's render extension (U-GO4FAHXPAJENBQ6G: colour) and S1's window;
- wiring the camera to the devices (key and axis names resolved by input/devices, the mouse look button and wheel read, the frame loop calling camera_rig::advance) waits on drawing.

## Evidence
- Stages 1 and 2 (content/course): a fixture course and one refusal test per rule of the DESIGN table, every refusal naming file, record and cause (src/content/course/course_test.pmr; the reader's new record, list and flag functions are covered through them). Review fixes: a target is held to the reach limit facing along each segment at both ends and, when it turns in place, through the turn (route.pmr, refusal tests for both); a part's repeats are counted before any copy is made, refused within the reader's own budget; messages name the record by its id and a target's waypoint by its index; assembly takes exactly the root's parts.
- The shipped course loads and has 100..400 elements, 3 targets and over 30 starts, and the world-space top of each of the 36 rubble rocks, turned, is within 0.049 and 0.201 m (src/loader/course_files_test.pmr).
- Target path: the timeline is whole steps by construction (each segment and dwell is round(duration x rate) steps, at least one), so the authored speed is nominal; tested with a boundary at 0.1 + 0.2 s, 59.99999 m/s, a leg that is not a whole number of steps, round wrap far into a loop, refusal of speed 1e-20 and of a round over a day, and a real +179 to -179 degree turn; position and heading error before, at, during and after each waypoint type, a collidable dwell at 90 degrees a second, a snapping non-contact heading, period and return of loop and ping-pong (src/sim/target_path_test.pmr).
- Free camera: 12 m in 1 s, fast, clamps, wheel steps, determinism, start wrap and offset, home, follow, and the home pose framing the corners of the loaded base and its four walls inside 0.9 of the half-field at 60 degrees and 4:3 (derived from the shipped course, so moving a wall fails it); a home pitch beyond the tuning's limit is refused at load (±90 degrees and a reduced limit tested) and held to the limit by every way home (src/camera_rig/view_test.pmr, bindings_test.pmr).
- S1's import check refuses a camera_rig import from the simulation (tools/fixtures/check-imports/refused).
- Switching cameras: the camera command carries a switch that flips between the free camera and the chase camera; only the chase camera drives, and the free camera holds still while the chase camera is shown (src/camera_rig/viewer_test.pmr). The switch key, gamepad button and mouse look button are content (content/free_camera.json, src/content/free_camera_test.pmr).
- Hull faces for drawing: stage/hull finds the faces of a convex point set, each counterclockwise from outside with its outward normal; a box gives six squares holding its volume, a prism a face per side and end, a tetrahedron four triangles, and a 64-sided prism's faces fit in hull_bytes (src/stage/hull_test.pmr).
- Scripted targets in the sim: sim/targets holds a path per target of the course and blends each between the poses of the step before and the step drawn; step 0 stands at the first waypoint and every path builds in path_bytes, in an arena that fails at its cap (src/sim/targets_test.pmr, target_path_test.pmr). A pose blend turns the shorter way across ±180 degrees (src/sim/pose_test.pmr).

## Harvest
- [ ] decision: the camera's tuning, keys and gamepad axes are their own content document, content/free_camera.json, not sections of tuning.json and controls.json: the camera is view state, and it keeps the S3 first PR clear of W's tuning changes
- [ ] decision: a pitch limit of 85 degrees instead of the DESIGN's 89, since render's Camera.looking refuses a view within 0.999 of straight up and the document's reader refuses above 87
- [ ] learning: (pomar, correctness) a continuation line may not start with a binary operator; a long condition has to break after it
- [ ] learning: (pomar, friction) a folder is one module only through a root file named like the folder (camera_rig/camera_rig.pmr, content/course/course.pmr); files of one module share names across files but not imports, and a function returning a type of the module must be declared on the type
- [ ] learning: (pomar, friction) a type with no #impl(op::eq) cannot be compared in an assert, so every command and view struct needs one before its test can say "same twice"
- [ ] learning: (pomar, toolchain) check-imports reads src/sim and src/content only, so file reads live in src/loader and the content tests that need a file move there too
- [ ] learning: (correctness) the DESIGN's home pose [0, 400, -250] at pitch -60 frames the base with its near corner at about 0.899 of the half-field, a margin of a tenth of a percent; any change of lens or aspect needs the framing test rerun
- [ ] learning: (correctness) a stage boundary is a time, and no tolerance on a comparison of seconds is sound for every accepted duration (a 1e-6 slack snapped 59.99999 m/s a step early; 1e-20 m/s overflowed the step range): make the timeline integer by construction, rounding each duration to whole steps once at build, and bound speed and period at load
- [ ] decision: a target's authored speed is nominal: it covers each segment in round(duration x rate) steps, at least one, so waypoints land on steps
- [ ] learning: (correctness) a bound on a body's reach has to be checked at the pose the body will have, its heading included, and through a turn in place: a point of a turning body is furthest out where it lines up with the line from the origin, which is not at either end of the turn
- [ ] learning: (performance) a limit on what a document may expand to has to be checked before the expansion is allocated: the loader that rejected an over-long repeat only after making every copy could be made to exhaust its arena with a document under the size limit
- [ ] learning: (performance) faces of a hull by brute force over triples of points are quartic in its points; the shipped course's largest shape has 12, so drawing it costs nothing measurable, but a 128-point hull, Box3D's limit, would take 2.7e8 plane tests
- [ ] decision: one switch (Tab, a gamepad's back button) flips between the free camera and the chase camera, and only the chase camera drives, so the free camera and driving share W A S D without a mode of their own; the free camera keeps its pose while hidden
- [ ] backlog: the camera's key and axis names are not resolved against SDL until input/devices is wired to them; a wrong name fails at start, not at load

## Log
- 2026-12-16 initialized
- 2026-12-16 criteria and DESIGN.md carried from the Goose line's S3 (U-QF2JELBWUYJK2ZYU), adapted to pomar: S1's content module, B's binding, W's world settings, and grip as surface factors under the milestone's friction rule
- 2026-12-16 design review (astra): S3 owns the sim's world and poses; target orientation policy; collecting ray and overlap queries with fixtures; probe split into collision and planar friction; dry reference circle; camera framing; seam baseline and pass after fallback; readers take bytes; figures corrected
- 2026-12-16 phase initialize → execute
- 2026-12-16 first PR, stages 1 and 2: the reader gained records, vec2/vec3 lists, booleans, optional keys and a finite check; src/content/course reads a root and parts from text and assembles them, with a fixture course and a refusal test per rule. Messages follow the DESIGN table but integer ranges print as floats ("from 2.0 to 200.0"), the reader's existing form
- 2026-12-16 target path: sim/target_path builds a stage timeline (moves and in-place turns) from waypoints and gives the pose as a closed form of the tick; a segment runs at the speed of the waypoint it leaves, as the DESIGN says
- 2026-12-16 shipped course: eight parts and a root under content/course, generated once by a throwaway script and hand-owned after; loader/ holds the file access (documents, course_files), main reads its documents through it
- 2026-12-16 free camera: camera_rig (command, view, bindings) and content/free_camera.json; deviations from the DESIGN: its own document, pitch limit 85 not 89, stick look rate and speed range checked at load, key `rise`/`sink` for up/down, follow cycles none then each target
- 2026-12-16 review of the first PR (astra): findings 1, 3, 4, 7 and 8 fixed here: sim and content share one route (content/course/route.pmr: legs and turns), the target path puts its boundaries on whole steps, repeats are counted before copies, records are named by id in every message, assembly takes the root's parts and no others
- 2026-12-16 review findings 2 and 6 fixed: load_course takes the camera's pitch limit and refuses a home pitch beyond it, View.home holds to the limit as well, and the framing test projects the loaded base and walls
- 2026-12-16 review finding 5 fixed: the rubble's heights are set from the rotated vertices (the generator was a throwaway; content/course/rough.json regenerated with the same random draws), and a loader test pins the world-space tops
- 2026-12-16 re-review (astra) fixes: the path is whole steps by construction with load-time speed (0.1..60) and round (a day) bounds; the framing test rotates before translating; the generator is committed as tools/course-gen (deterministic offline aid, run again to byte-identical output; the JSON remains the maintained source)
- 2026-12-16 DESIGN: the half-step error bound states its one-step minimum, and that the turn rate is nominal too
- 2026-12-16 second PR split in two: the Box3D world, census, seam, probes and start checks (pomar-s3-world, #19), and drawing the course with the camera wired (pomar-s3-draw); sim/targets steps the scripted targets for the drawing, and pose blending now takes the shorter arc, which a target's heading crossing ±180 degrees showed
