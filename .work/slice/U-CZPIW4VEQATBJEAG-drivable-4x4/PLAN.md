# Plan

## Steps
- [x] The owner answers DESIGN.md's questions (Q3, Q6 to Q10) on a dert sheet (answered 2026-12-16); S3's lead agrees the one surface source (agreed 2026-12-16); the design takes both before execute.
- [x] Wave 0, needing nothing unmerged, in parallel: input, override-merge, render-text; chase-camera's pure part beside them.
- [x] Wave 1, now that W's PR #27 and S2's PR #29 have merged: rig, started beside wave 0 as the critical path; drivetrain written beside rig and merged after it.
- [ ] Wave 2, once S3's PR #28 merges: step-rate (needs rig and S3's fixtures), and showroom-from-assembly beside it (the C3 line's showroom answer, D-3LCEHTOYL2BQGPQV's S4 drawing done early); then game-drive; then tuning-integration and w-on-4x4 (once W's W5 to W12 land) in parallel.
- [ ] Wave 3: overlay (merged, #78); then drive-and-feel.
- [ ] Each task's PR into pomar merges after an astra review and green CI, with its learning on the five dimensions.

## Shared boundaries and their owners
- src/input/devices.pmr, src/input/bindings.pmr, content/controls.json: **input**. Every new device binding, the chase camera's included, lands there.
- src/camera_rig, content/chase_camera.json: **chase-camera**.
- src/sim/car.pmr, src/sim/suspension.pmr (W's vehicle seam): **rig**; **drivetrain** wires its module into car.pmr after rig merges, and touches nothing else of the seam.
- src/sim/scenario_fixture.pmr (W's harness): **W**. The ridge and drop grounds land in whichever PR comes first, W's W6/W8 or S4's step-rate, and the other rebases onto them; W's slice lead approves the harness change in either PR, and that PR's author merges it after astra's review.
- S3's fixtures (src/sim/course_fixture.pmr) at the shipped rate: **step-rate**, after #28 merges.
- src/main.pmr (the loop, flags, frame handling): **game-drive**; showroom-from-assembly changes its vehicle loading before game-drive starts, and tuning-integration and overlay change it after game-drive merges.
- src/stage and src/assets/vehicle_load.pmr (what the vehicle is drawn from): **showroom-from-assembly**; game-drive then draws its list at the bodies' poses.
- src/render: **render-text**; overlay only uses it.
- The surface source (content/materials.json, content/course/surfaces.json): **tuning-integration**, agreed by S3's lead, who handed S3's backlog line to it.

## Children
Each is one task and one coherent PR into pomar, opened when its wave starts.

**input** (wave 0). Purpose: keys and pad into a command a person can drive with. Depends on: nothing unmerged. Criteria:
- Trigger deadzone beside the stick's, rescaled to reach 1; a pad pulled out reads as all zeros.
- Keyboard steering at a rate to the lock and back, less lock with speed, from content/tuning.json; seconds and speed as arguments.
- content/controls.json binds handbrake, reset, restart, overlay, the chase camera's turn, zoom and recentre, and any reload key Q7 settles; each reset or restart press is kept until exactly one step takes it.
- bindings_test holds each rule with a mutation that fails it.

**override-merge** (wave 0). Purpose: the pure merge of a partial document over a base. Depends on: nothing. Criteria:
- Over std/json values: member by member, arrays of objects by id, else whole; refusals by full path for unknown keys and ids, keys given twice, ids given twice, type changes.
- Tests for each rule and refusal, at the top, nested and inside arrays.

**render-text** (wave 0). Purpose: a screen-space layer of rectangles and glyphs in the render contract. Depends on: nothing. Criteria:
- A licensed bitmap font as content, its licence in REUSE; render tests place and clip text; a test_gl_ check draws a line of it.

**chase-camera** (wave 0 pure part; PR after input). Purpose: the camera that follows the car, replacing S1's fixed offset. Depends on: input for its bindings. Criteria:
- camera_rig's chase state follows a BodyPose, eases round, turns by drag and stick in their own senses, zooms within limits, recentres heading and distance.
- content/chase_camera.json with loader and refusals; scene.json's camera offset and stage#chase_camera gone.
- Tests per DESIGN §3.

**rig** (wave 1). Purpose: the 4x4 as W's car from one source per figure, standing level, placed and recovered. Depends on: #27, #29. Criteria:
- src/sim/rig.pmr: wheels joined by fitting id and put on corners by axle and side, with the refusal tests of DESIGN §1.
- Static shares from skelly via the extended golden generator; the anchor at the site less UP x the 62.1 mm static sag, the car at the 7 mm placement offset; W1.1's 4x4 checks with the 0.02 degree lean bound.
- Launch (authored speed) and recovery (at rest) as separate placements with their tests; rolling resistance 0.015 on the tyre; vehicle_tuning.json loaded by Content.

**step-rate** (wave 2, first). Purpose: confirm the provisional 240 Hz in 8 sub-steps. Depends on: rig, S3's #28 (its fixtures). Criteria:
- 60/4, 120/4, 240/4, 240/8 against the five gates of DESIGN §1 (road drop, ridge lean, drift, W8's landing bound at the candidate, the new 1 ms budget with its workload, host and statistic); only a passing candidate ships, else stop for diagnosis or the owner.
- Ridge and drop grounds in W's harness as the shared-boundary rule says.
- content/tuning.json step_hz and content/world_settings.json sub_steps set together; S3's collision, seam, friction, target and determinism checks at the shipped rate, 60/4 kept as control.
- The stepper's budget as 8/60 s with floor semantics and the remainder kept, tested on an exact scripted clock with frame counts not divisible by three.
- The release step cost recorded as a performance learning.

**drivetrain** (wave 1, merges after rig). Purpose: the engine curve through an automatic gearbox at the motors. Depends on: rig for the wiring. Criteria:
- src/sim/drivetrain.pmr pure; drivetrain_test against hand-worked numbers, each with a mutation.
- Wired into car.pmr for the game path; the fixture's constant drive and raw brake untouched.

**game-drive** (wave 2). Purpose: the program drives the 4x4 on the course. Depends on: rig, step-rate, drivetrain, input, chase-camera, #28. Criteria:
- The car in the course's world; the stand-in retired; chassis parts and wheels drawn at interpolated poses, steered and spinning; the orbit view about the driven car.
- Opens in Chase; views and driving as DESIGN §2; reset as DESIGN §1.
- game_test: the real course and car under scripted commands, wheel transforms interpolated; the framebuffer check replacing the showcase's; `-start`, `-handbrake`.

**tuning-integration** (wave 2). Purpose: overrides and reload on the real documents and world. Depends on: override-merge, game-drive, S3's agreement on the surface source. Criteria:
- `-tuning-override` and `-print-tuning` over the documents DESIGN §3 names; the surface duplication removed.
- Override tests through world construction and a measured slide on ice.
- Reload as a transaction, paired with recovery or launch as Q7 settles; tested on the moving fly-by start for each reloading command, refusals at each stage leaving the drive, its motion and identity untouched.

**w-on-4x4** (wave 2). Purpose: W's scenarios on the 4x4; the box car gone. Depends on: rig, step-rate, drivetrain, W's W5 to W12, Q10. Criteria:
- DESIGN §4's table: the always column (W's, S4's new and step-rate's) whatever Q10 says; the replaced and added columns as gates or measurements as Q10 settles, each at its rate; continuous-off runs as W's recorded controls; rolling resistance 0 except W10.2 and W11.3 at production.
- W7.2's matched unswitched run, and W7's patch by the rule in DESIGN §4; W3.4 at 0.4.
- box_car_fixture.pmr and goose_car_fixture.pmr deleted; each figure recorded against the box car's and the Goose line's where stated.

**overlay** (wave 3). Purpose: what the owner sees while driving and tuning. Depends on: render-text, game-drive, tuning-integration. Criteria:
- F1 and `-overlay`; the lines of DESIGN §3 from a pure function with tests; the framebuffer check of the panel shown and hidden.

**drive-and-feel** (wave 3, last). Purpose: the owner can build, run and judge. Depends on: all above. Criteria:
- The release path (tools/build --release to its own file, tools/drive, tools/smoke --binary); README's build-and-run, driving table and options.
- The identity block printed after start and each successful reload, unchanged by a refused one.
- The feel-notes dert sheet, checked by `dert check`; the owner's answers harvested as S5a input.

## Verification
- Criterion 1: rig_test, the golden shares, drivetrain_test, step-rate's gates, W1.1 and W2 on the 4x4, game_test.
- Criterion 2: bindings_test, the placement and recovery tests, the view tests; the real devices by the owner (B-ATUWHLHXZDVQNXX2).
- Criterion 3: overlay_test and its framebuffer check, the render text tests, override-merge's tests, the override and reload tests through world construction, camera_rig's chase tests; legibility and the camera's feel by the owner.
- Criterion 4: the W suite on the 4x4 at the table's rates, no box car in src, tools/smoke in CI on the release path, the README followed by the owner.
- Criterion 5: the answered sheet, its identity block matching a commit on pomar.
- Criterion 6: each PR merged after an astra review.
- The evaluation: one five-dimension learning per PR, drawn together at finalize against the Goose line's S4.
