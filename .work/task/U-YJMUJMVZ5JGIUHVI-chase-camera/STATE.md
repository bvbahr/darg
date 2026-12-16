---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - camera_rig's chase state follows a BodyPose, eases round, turns by drag and stick in their own senses, zooms within limits, recentres heading and distance
  - content/chase_camera.json with loader and refusals; scene.json's camera offset and stage#chase_camera gone
  - Tests per DESIGN §3
  - Its PR into pomar merges after input's, an astra review and green CI, with a learning on the five dimensions
---

# task/chase-camera

## Purpose
The camera that follows the car, replacing S1's fixed offset (S4 PLAN, chase-camera).

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Green CI on its PR into pomar, then merge. The shipped figures are first guesses for the owner to judge by feel (drive-and-feel).

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- tools/pomar test src 736 passed 0 failed (chase_test, chase_camera_test, viewer_test, scene_test, main_test); tools/check clean; tools/smoke 2 passed (gl)
- review fixes: lens must clear every distance (near < distance_min, far > distance_max, refusal tests); idle frames keep zoom and pitch; camera_rig comment names ChaseView
- after merging pomar (92bb1e3): tools/pomar test src 787 passed, tools/check clean, tools/smoke 2 passed
- astra reviewed it (one Medium, one Low, one Nit, all fixed in 47e6e03; re-review "ready to merge"); decision D-N3FAFU7XMJHXQXKO supersedes D-447YERD6PZCFC5AJ; the five-dimension learning is L-NOEJNJKKFF7SU3WS

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning: five dimensions - correctness: a pure follow state needs only the eased heading, the eye is the body's place now, so a jump or reset needs no special case; mouse and stick senses fall out of the orbit's sign convention (drag: yaw minus, stick: yaw plus). Toolchain: tools/pomar test needs physics/box3d.sh build first and the vehicle fetch for smoke. Development friction: module-level helper names (close_to) collide across test files in a package. FFI, performance, Box3D separation: none touched, the camera is pure.
- [x] decision: D-447YERD6PZCFC5AJ superseded; scene.json camera and stage#chase_camera gone, chase_camera.json owns fov/near/far

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 chase state, content, loader and tests; main touched only to compile (Content.chase, Viewer.chase, Viewer.followed wiring)
- 2026-12-16 astra review fixes applied
- 2026-12-16 phase execute → finalize
