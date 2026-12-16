# Plan

## Steps
- [ ] The owner answers DESIGN.md's questions on a dert sheet; the design takes the answers before execute.
- [ ] Wave 0, needing nothing unmerged, three in parallel: input, overrides, chase camera; the render text layer may join them.
- [ ] Wave 1, once W's PR #27 and S2's PR #29 merge: rig and drivetrain in parallel.
- [ ] Wave 2, once S3's PR #28 merges and W's W5 to W12 land: game drive and W on the 4x4 in parallel.
- [ ] Wave 3: overlay and reload; then build-and-run with the feel sheet.
- [ ] Each task's PR into pomar merges after an astra review and green CI, with its learning on the five dimensions (D-ZGDPJIVDXUXGOJBF).

## Children
Each is one task and one coherent PR into pomar. Opened when its wave starts, not now.

**input** (wave 0). Purpose: the binding that turns keys and pad into a command a person can drive with. Depends on: nothing beyond pomar. Criteria:
- A trigger deadzone beside the stick's, rescaled to reach 1; a pad pulled out reads as all zeros and releases its throttle.
- Keyboard steering at a rate to the lock and back, less lock with speed, figures in content/tuning.json's input section; the binding takes seconds and speed as arguments.
- content/controls.json binds handbrake, reset, overlay, reload and the chase camera's recentre; the reset press is kept until a step takes it.
- bindings_test holds each rule with a mutation that fails it.

**overrides** (wave 0). Purpose: a partial tuning laid over the content documents, refused by path, and the reload's pure part. Depends on: nothing beyond pomar (materials.json and world_settings.json are on pomar already). Criteria:
- `-tuning-override PATH` merges by member and by id, refuses unknown keys and ids, repeated keys and type changes naming the full path, and each document is then read by its own loader.
- A reload function returns the whole new content or the refusal, leaving the old untouched.
- `-print-tuning` prints the effective tuning.
- overrides_test covers the cases in DESIGN.md §3.

**chase-camera** (wave 0). Purpose: the camera that follows the car, replacing S1's fixed offset. Depends on: nothing beyond pomar; it follows any BodyPose, the stand-in's until game-drive. Criteria:
- camera_rig's chase state follows, eases round, turns, zooms within limits and recentres, from view commands built in src/input.
- content/chase_camera.json with its loader and refusals; scene.json's camera offset and stage#chase_camera are gone.
- camera_rig tests hold each behaviour; D-447YERD6PZCFC5AJ is marked for supersession at harvest.

**render-text** (wave 0, optional early start). Purpose: a screen-space layer of rectangles and glyphs in the render contract. Depends on: the owner's Q5 answer. Criteria:
- A font as content under its own licence line; render tests place and clip text; tools/smoke draws a line of it.

**rig** (wave 1). Purpose: the 4x4 as W's car, one source per figure, standing level at a safe spawn. Depends on: W's PR #27, S2's PR #29. Criteria:
- src/sim/rig.pmr derives the car from the assembly, the typed vehicle and the tuning; road wheels mapped to corners by site, the spare in none.
- Static load shares as skelly's; hubs rest at their sites; the car stands 7 mm above level ground, level.
- Car.build places the car at a start's position, yaw and speed with nothing dropping on the first steps.
- Rolling resistance on the tyre.
- The 4x4's sink at 25 m/s and pitch over W6's ridge measured at 60, 120 and 240 Hz, and the 742-box step cost, recorded for Q4 and the evaluation.

**drivetrain** (wave 1). Purpose: the engine curve through an automatic gearbox at the wheels' motors. Depends on: the typed vehicle on pomar; wires into W's wheel_commands, so merges after #27. Criteria:
- src/sim/drivetrain.pmr: revs from the driven wheels' spin, gear by most torque below the redline, reverse, idle hold, reverse on the brake below the set speed.
- drivetrain_test against hand-worked numbers from skelly's figures, each with a mutation.

**game-drive** (wave 2). Purpose: the program drives the 4x4 on the course. Depends on: rig, drivetrain, input, chase-camera, S3's PR #28. Criteria:
- The car's bodies in the course's world; the stand-in retired (Q8); the chassis parts and wheels drawn at interpolated poses, steered and spinning.
- Reset clears velocities, motor state, gear and pose history; its tests and mutation as DESIGN.md §2.
- `-start` and the scripted flags (with `-handbrake`) drive the car; tools/smoke and tools/capture show it.

**w-on-4x4** (wave 2). Purpose: W's scenarios on the 4x4; the box car gone. Depends on: rig, drivetrain, W's W5 to W12 merged, the step rate settled (Q4). Criteria:
- W0 to W12 run on the rig's 4x4 with bounds recomputed from its figures, gated at the step Q4 settles, with the overlap, clearance and sink checks DESIGN.md §4 adds.
- src/sim/box_car_fixture.pmr and src/sim/goose_car_fixture.pmr deleted; nothing in src names them.
- Each figure recorded against the box car's and the Goose line's 4x4.

**overlay-reload** (wave 3). Purpose: what the owner sees while tuning, and the reload key. Depends on: game-drive, overrides, render-text. Criteria:
- F1 and `-overlay` show the overlay's lines (DESIGN.md §3) from a pure function with its tests.
- F5 reloads and resets, a refusal shown in the overlay and on stderr with the drive left as it was.

**drive-and-feel** (wave 3, last). Purpose: the owner can build, run and judge. Depends on: every task above. Criteria:
- README's build-and-run and driving table; tools/drive prints the build's identity.
- A release build driven headless in CI by tools/smoke.
- The feel-notes dert sheet, checked by `dert check`, recording identity, effective tuning, start and input; the owner's answers come back and are harvested (S5a input).

## Verification
- Criterion 1: rig_test (mapping, shares, sag, spawn), drivetrain_test, W1.1 and W2 on the 4x4, a capture of the 4x4 driving on the course.
- Criterion 2: bindings_test (deadzones, disconnect, assistance, bindings), the reset tests with their mutation; the real pad and keys by the owner (B-ATUWHLHXZDVQNXX2).
- Criterion 3: overlay_test, the render text tests, overrides_test, the reload function's tests, camera_rig's chase tests; legibility and the camera's feel by the owner.
- Criterion 4: the W suite on the 4x4 green, a search of src finding no box car, tools/smoke in CI, the README followed by the owner.
- Criterion 5: the answered sheet, its identity matching a commit on pomar.
- Criterion 6: each task's PR merged after an astra review.
