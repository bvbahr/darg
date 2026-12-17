# Design

## Problem
After wave A the C3 line has every part of a car but the car. S2 assembles skelly's classic 4x4 and reads its driving values (`darg::sim::assembly`, `darg::sim::vehicle`, the chassis's boxes and mass through `darg::sim::chassis`), and the showroom draws it. W hangs a box car on Box3D wheel joints behind one seam (src/box_car/wheel.c3) and runs W0 to W12 on it. S3 builds the course into the simulation's one world with poses, props and their reset, and its PR 7 (in review) draws it and flies the free camera, Tab switching from the stand-in. The game still drives S1's stand-in, a pushed box, and reads no vehicle source. S4 joins these so the owner can drive the 4x4, and moves W onto it.

The authority is the Goose S4 (U-G5LR22KCG5ZHPFIS, last version af26120^, code at af26120^ and d4e4fb3): its twelve criteria, its rig, drivetrain, input, reset, overlay, overrides, reload, chase camera, scripts, and its W rerun with the owner's sheet s4-feel. What the C3 line already holds of it (content/tuning.json's vehicle and input sections, content/vehicle_tuning.json, content/scripts, look.json's chase-camera figures, `bindings::to_command` with its steering assistance, the handbrake on the command) is used as it is.

## Approach

### The pieces, and where each lives
| piece | where | new or reused |
|---|---|---|
| The 4x4's derived figures (the rig) | src/sim/vehicle/rig.c3 | new: pure, from `assembly::Assembly`, `vehicle::Vehicle`, `vehicle_tuning::VehicleTuning` and `tuning::Tuning` |
| The wheel seam (build, apply, read) | src/sim/vehicle/wheel.c3 | moved from src/box_car/wheel.c3, taking the rig in place of `spec::Spec` |
| The car's bodies: chassis with its boxes, four wheels, place, read | src/sim/vehicle/car.c3 | new, on `chassis::attach` and `chassis::set_mass` (S2) and the seam |
| The drivetrain | src/sim/vehicle/drivetrain.c3 | new, pure |
| The simulation with the 4x4 | src/sim/sim.c3 | the stand-in replaced; `Sim.create` takes the assembly and typed vehicle as data |
| Reading the vehicle sources in the game | src/app, with src/sources added to the darg target | reused from the showroom (`cache::locate`, `vehicle_source`) |
| Input and bindings | src/input/bindings.c3, src/app/devices.c3 | extended: handbrake, reset, reload, overlay, chase camera |
| Overrides and reload | src/sim/content.c3, src/sim/tuning.c3, src/app | new merge on `content::Reader`'s tree (B-DOUF736JFKFB5PXG) |
| The overlay and its text | src/view/overlay.c3, src/gl (a screen-space layer) | new |
| The chase camera's turn and zoom | src/view/camera.c3 | extended, on look.json's camera section, which already holds its figures |
| Scripts | src/input/script.c3, src/loop/stepper.c3 (`Paced`) | new reader for content/scripts, which is already here |
| The scenarios' harness and theory | a test-only root (src/scenario) shared by tests and sources-tests | src/box_car's harness, motion, theory, ground, obstacle, tilt and keyed moved and pointed at the rig; spec, car, driver, tyre, fenders and documents deleted |

### The rig: one source per figure
`rig::derive` takes the assembly, the typed vehicle and the two tunings and returns everything a car needs, with no figure typed: the chassis's mass, centre and inertia (S2's `Assembly.chassis`, which the golden already holds to skelly's), each road wheel's site, rolling radius, width and mass and its fitted-box inertia (W's rule for the box car, now on the assembly's own wheel boxes), its static load share (`Vehicle.static_load_shares` with `min_load_share`), its hanger and travel, brake and handbrake torques from the wheel's brake block, drive share and final drive from its leg, the tyre's friction as the mean of the typed grips and its rolling resistance (vehicle_tuning's 0.015), the ride (2 Hz, 0.7), the steering lock with the stop at the inner wheel's Ackermann angle, and the engine curve, gears, reverse and final drives. Road wheels are the typed vehicle's spinning fittings, joined to their assembly bodies by fitting id, never by list position; the stowed spare is no wheel and stays chassis kit, as S2 settled. A road wheel that has no body, two wheels on one corner, a steered axle missing or doubled, or other than two wheels abreast (within a centimetre along the car) on each of two axles is refused, naming the fitting.

Each spring is sized to its corner's static share, so at rest each hub sits at its site and the settled chassis stands at the showroom's level pose (Goose's suspension::corner). The joint's hertz goes through the reduced mass, as W derives it (L-7GPZS5R3EZML2HV3).

Tests (sources-tests, on the pinned vehicle): each derived figure against the golden or the typed vehicle (chassis 1580.6 kg and its inertia, shares balanced on the chassis's centre, the springs carrying the chassis and not the wheels under it, against a hand-worked lever rule and within 0.001 of skelly's, whose whole-build shares to 1e-5 are `vehicle::static_load_shares` in driving_tests, brakes 900 / 850 / 1700 N m, the curve's knots, the ratios); each refusal; the same derivation with the fittings listed in reverse order gives the same corners. A mutation per derivation step (a share taken from the other axle, the lever's sign flipped) fails its test.

### The wheel seam on the 4x4
W built the seam so the 4x4 could take the box car's place (D-XNVOZVUSGPVTDVFY). It moves into src/sim/vehicle, unchanged in what it builds, applies and reads, now reading its figures from the rig. The chassis is one dynamic body with the assembly's boxes (742) and the golden mass set last (L-6JJLEMEGT4QHZDLX); each wheel is a sphere of the export's rolling radius on a wheel joint whose filter keeps it off its chassis (D-L4XFPUD4MV7OZTA5, D-LSGJGT7RDXZBPSIH). The Box3D calls it needs are W's, already on the audited list (toolchain/sim-boundary.json); a call that is not is added to the list in the same PR, with its layout test.

### The drivetrain
As the Goose S4 built it (D-FPHPJDPBSYO2GXX2), a pure module: one shaft speed, the mean of the driven wheels' spin through their final drives, sets the revs; every step, coasting included, the gearbox takes the gear of the most output torque below the redline, or reverse for a negative throttle; each driven wheel's motor targets the redline's spin through its gearing with the throttle's share of the curve's torque at the present revs, times its gearing and drive share; below idle the revs are held at idle, so the car pulls away on idle torque. The brake and handbrake hold a wheel at zero spin with their torques added, and a brake beats the throttle, as W's driver does. The car takes controls (throttle from -1 to 1, brake, handbrake, steer) and answers with the drivetrain's wheel commands plus the steering angles by Ackermann from the rig.

Two layers, as Goose kept them: the car's controls, and the game's conversion of a `command::Command` into them. Only the conversion (Goose's `sim::controls`) turns a held brake into a reverse throttle, when the throttle is off and the car's signed forward speed is below `vehicle.reverse_below` (signed, as Goose's sim.goose:119 compares it, so a car already reversing keeps reversing; the conversion's test covers sustained reversing), as a game's single pedal does; the car itself never reverses on the brake. The game and scripts go through the conversion. The scenarios hand the car its controls directly, below the conversion, as Goose's `scenario::step` hands `car::Controls` to `car::apply`, so a held brake holds the car stopped: W3.1's 2 s held after the stop (speed and distance within 0.02) and W9's braking phase depend on it, and through the conversion the car would drive backwards. W2.4's reverse likewise sets a throttle of -1 directly. The conversion has its own tests: the brake reverses below reverse_below with the throttle off, and not above it or with the throttle on.

On the 4x4 every scenario drives the real car, drivetrain and brakes, through those controls, except where Goose's tests at d4e4fb3 explicitly substitute a constant drive. Goose's substitute is not a second path but a test-only rig (scenario::constant_drive): the same drivetrain with a flat curve at the asked torque, one gear and a reverse of 1, each corner's drive share and final drive set to 1, so every wheel gets the whole asked torque rather than the real quarter share, and the redline at 40 m/s of road speed (D-ONPBCD7BAKR2L2P6). It is used exactly where Goose used it, and C3 does the same:
- W2.1 on the `steady` rig (490 N m a wheel): the acceleration against a t, the spin-clamp and rear-steer readings, the squat, the drift at 60 Hz, and the drift gate at the game's step (Goose's `accelerates` hands the same rig to `drive_end` at `the_games()`), and the wheel spin ahead of the road;
- W2.1's centred control at 60 Hz (490 N m on the moved centre);
- W2.2's clamp without allow_fast_rotation, and W2.3's grip limit (the traction torque);
- W9's matrix (490 N m).
Everything else that drives goes through the real drivetrain: W1.3's wake at full throttle; W2.4; W6.3's diagonal crossing at a throttle of 0.12. The other scenarios place the car at rest, at a height or at speed and coast, steer or brake, as Goose's do; the throttle they never touch.

Tests: W2.4, carried from Goose's drive_tests at d4e4fb3 in its 60 Hz, 4-sub-step fixture with its thresholds as STATE.md criterion 5 spells them out (the curve strictly under 0.01 N m, the shift probes at 0.999 and 1.001 of each speed worked by hand, reverse selected and its spin and torque within 0.1 % relative, as Goose's harness::near is), against numbers worked by hand from skelly's figures and never from the module's own functions; and the reverse rule below and above 1 m/s. Mutations: first's ratio 1.9 in the prediction, a shift at 0.98 of the redline, reverse through first's ratio, torque 0 past the curve's end.

### The game drives the 4x4
- **Sources.** The app reads the vehicle sources from the verified cache as the showroom does (D-VQ76JK7EYXSGP4JQ), assembles the blueprint `vehicle.blueprint` names and reads its typed vehicle, and hands both to `sim::create`; a missing cache entry or a refused vehicle stops the game before the window opens, saying why. The simulation reads no file (D-V3M4GWSJACJZ6KCF).
- **The stand-in retires.** `tuning.stand_in` and the stand-in's code and tests go; S3's spawn check moves to the 4x4's own bodies at their placed pose (the chassis boxes and wheels against elements and targets). The bodies are made after the props (D-YSJDWFH3TAOY6YOA); the chassis and each wheel keep a `pose::Pose` advanced after every step, as every moving body does (S3).
- **The command.** `command::Command` gains `reset`, a press: input reaches the simulation only as a command (D-F3G7J4PTL2L7V7IN), as on the Goose line. A press in a frame too short for a step is carried to the next step, and a frame of several steps takes it at its first step only.
- **Placement.** The car is placed at the start the tuning names, turned by its yaw: the frame at the typed vehicle's standing height (the export's 7 mm wheel-centre offset taken up there, not in the springs), each hub at its site with its joint at its spring's static sag, every body's previous pose set to its current one, so nothing is drawn sliding from the old place. Reset also clears every body's velocity and the drivetrain's gear, and makes each wheel's joint anew (Box3D keeps a joint's warm-start impulses and has no call to clear them). A reset puts the whole course back as it was made: every target at the first pose of its path with the clock at zero, every prop at its authored pose (`Sim.recover`), because the spawn was checked clear of the course as made and a target that kept its timeline could be across the start when the car came back (neither the Goose line nor pomar handled that). A reset always places at rest; whether the reset key also reloads, and whether a launch takes the start's authored speed, are the owner's (questions 1 and 2). Tests: placed at a start turned 30 degrees, the five bodies at their placed pose and drawn there at alpha 0, 0.5 and 1; after 5 s of driving and a reset, the next step's bodies within 2 mm of the placed pose, under 0.1 m/s and 0.1 rad/s; the press carried across a frame of no step; leaving the wheels' spin uncleared fails them.
- **Input.** Devices stay the only file that reads a device, and the bindings stay pure. Added: Space and the pad's south button for the handbrake (the command's lever is W's), R and north for reset, F1 for the overlay, F5 for the reload (as question 1 leaves it), the chase camera's drag, wheel, right stick and C or the stick's click. The trigger deadzone exists; a test holds a trigger at SDL3's rest (0, L-RO45IZVQDPFNZUGU on pomar) giving no pedal, and readings after a pad is pulled giving none.
- **Views.** The game opens driving the 4x4 behind the chase camera; Tab flies the free camera with the car idle (S3 PR 7's `view_mode`, the stand-in's place taken by the 4x4). A scripted run drives whatever the view (D-ZAA42NSQAI672DDV).
- **Drawing.** The 4x4 is drawn as the showroom draws it, exactly the simulated parts (D-NMXYRBUR76OZSFEW): the chassis's parts at the chassis's interpolated pose and each wheel at its own, through S2's render contract. The smoke's body check becomes the share of the frame the 4x4 covers, bounded as the Goose render-smoke was.
- **The stepper's catch-up** is question 3.

### Overrides and reload
A partial tuning is laid over the parsed base member by member, refusing by full path a key the base lacks, a key given twice, or an object where the base holds a value; the merged tree is then read by the base's own loader, so a bad value is refused as the loader refuses it (D-XNEH4PPE6B2WOPZU). It is built on `content::Reader`'s tree, where B-DOUF736JFKFB5PXG says it attaches, and closes that item. An override reaches content/tuning.json only, as D-XNEH4PPE6B2WOPZU already rules; the shipped corner and jump scripts' overrides are partial tuning.json documents and fit it.

`--tuning-override PATH` names the override at start. The reload key reads the base and the override again, checks them whole, assembles the vehicle, and builds a whole new simulation beside the running one (S3's replacement, tested in its teardown process).

**The picture is rebuilt with the world, transactionally.** On c3 the app builds the course's drawing from the course once (S3 PR 7's `course_drawing::build`) and uploads each part, and the 4x4's meshes come from the assembly. Pomar refuses a reload that changes the vehicle or the course's target count, because its stage keeps its first look (pomar D-KUTOSF4ZIWJJDFT3); Goose built a new view on restart. C3 follows Goose: after the new simulation, the reload builds the new course drawing and the 4x4's meshes and uploads them; only when every stage has succeeded are the running simulation, drawing and uploads let go and the new ones swapped in. A failure at any stage, an upload's included, frees what the reload built and leaves the drive and its picture exactly as they were, moving or not, shown in the overlay and on stderr. The trade-off: more code than a refusal and, for the moment of the swap, two worlds and two sets of meshes in memory; in return a reload never shows a picture that disagrees with what is simulated (D-NMXYRBUR76OZSFEW) and no edit needs a restart of the program. Tests: a good reload with a changed steering hertz and start read back from the new simulation, and the new drawing's parts matching the new course; refusals at each stage (an unknown key, a duplicate, a bad value, an unknown start, a start the 4x4 does not fit, a drawing that cannot be built), each leaving the old simulation's poses and velocities and the old drawing untouched; the upload's failure path forced in the render check, or the reason it cannot be recorded, as no headless test reaches it.

### The overlay and its text
The overlay's content is a pure function from the simulation and the drive's state to lines of text, tested for a given state; it reads and never changes the simulation. Drawing it needs text, which the C3 line does not have: what draws it is question 7. Either way the render contract gains a screen-space layer drawn last, without depth, and a render check finds the panel's pixels where it is shown and none where it is hidden.

### The chase camera
`camera::Camera` keeps following the chassis's interpolated pose and easing round behind it; it gains a view command (turn, zoom steps, recentre) built on the input side from a left-button drag, the wheel and the right stick, with the figures look.json already holds (degrees_per_pixel, stick_degrees_per_second, zoom_per_step, min and max distance). The turn and zoom persist as the car turns until C or the stick's click (D-76YBHRUV3EERDRE6). Tests, as Goose's look_tests: a quarter turn rests on the right; the turn stays as the subject turns; zoom stops at both limits; recentre restores both; eased round; a drag and the stick to the right turn it opposite ways; a look whose max_distance is short of its distance is refused.

### Scripts
A script (content/scripts/*.json, already shipped with their overrides) is timed segments of commands, played in whole frames of 1 / frame_hz; each segment ends on the frame nearest its time from the start, counted in doubles; the frame's steps come from a paced stepper, integer counts with no stall cap, so a script never runs ahead of the simulation. The script is the only source of commands: reset, the reload and the driving devices do nothing in it, and the view's controls stay live (D-ZAA42NSQAI672DDV). `--frames` and `--screenshot` exist. Tests: Goose's input_tests for scripts at af26120^, with their refusals.

### W0 to W12 on the 4x4, and the box car's removal
The harness builds the 4x4 from the rig behind the seam in place of the box car; every scenario keeps its setup, observable, rate and threshold, and its prediction is recomputed by the theory from the rig, never from the driver's own formula (D-XNVOZVUSGPVTDVFY). What changes with the car:
- the chassis is the assembly's 742 boxes, not Goose's tub and its fender probes: the tub's clearance and overlap readings read the chassis's boxes, as the Goose S4 did (W6.1's lowest clearance over all boxes, W6.2's depth of each tyre's sphere inside a chassis box);
- W2.4 joins W2 (criterion 5);
- W6.3 runs through the drivetrain at Goose's throttle of 0.12, and the match-torque throttle (`theory::reference_wheel_torque`, `matching_throttle`) is deleted (D-GURURFGVIIJ2O7KZ);
- W12's static tipping angle is recomputed from the 4x4's centre and track;
- W2.1's centred control is a rig derived with the chassis's centre moved onto the midline and its shares worked again (D-DU42U7DAXOV6LMZ7);
- W9 keeps Goose's 0.115 m margin in its 1/15 s, one-sub-step cell, as the owner ruled (D-N6DNEWRL4IYMRWNQ).
The gate matrix is the milestone PLAN's "What parity fixes", unchanged. A gate the 4x4 fails at its threshold goes to the owner with the run, not to a new bound. Each figure is recorded beside the box car's (W's Evidence) and the Goose 4x4's (af26120^). Once the last scenario runs on the 4x4, src/box_car, fixtures/box_car.json and fixtures/fender_probes.json are deleted.

### Records move with their targets
`dp check` resolves every ref, and a record whose ref breaks misleads its reader from that commit on, so every ref moves, or its record is superseded, in the PR that moves or deletes the ref's target, never later. On c3 the records that ref src/box_car or its fixtures, and the PR that changes each target:

| target | records | PR | what happens to the ref |
|---|---|---|---|
| src/box_car/wheel.c3 (#build, #State) | L-F5UDW75KMBPHCLHJ, L-PDCVIMPE2Q4FF6KP, L-TEX4ZT457BV4FB7M, L-XN23I7UYPX336U6C | 1 | moved to src/sim/vehicle/wheel.c3, the symbol kept |
| src/box_car/harness.c3 (#Config, #check), motion.c3#contiguous, tilt.c3#first_over, theory.c3 | D-XNVOZVUSGPVTDVFY, L-TEX4ZT457BV4FB7M, L-VVHDSKNIM6VPRDJY, L-WDHTU3ZXSUUE2BVD | 8 | moved to src/scenario, the symbol kept |
| src/box_car/theory.c3#matching_throttle, #reference_wheel_torque | D-GURURFGVIIJ2O7KZ | 8 moves them with theory; 9 deletes them | in 9 superseded by a decision that W6.3 drives the 4x4 through its drivetrain at 0.12 |
| src/box_car/driver.c3 | D-XNVOZVUSGPVTDVFY, L-WDHTU3ZXSUUE2BVD | 9 | to the car's controls (src/sim/vehicle/car.c3) and the constant-drive rig (src/scenario), the claim re-read against the new targets |
| src/box_car/tyre.c3#friction | D-PE55LYVL364QGATJ | 9 | to the rig's tyre friction |
| src/box_car/car.c3 (#build, #Rig), spec.c3#with_chassis_centre_x, fenders.c3, fixtures/box_car.json, fixtures/fender_probes.json | D-RKHKLOY4V3W4X6PR | 9 | superseded by a decision that the scenarios run on the 4x4 from the rig, as the box car's reason (a stand-in until S4) has run out |

A record whose claim no longer holds once its target moves is superseded rather than re-pointed. None of these is a cornerstone. Each PR's `dp check` shows no ref left behind.

### The step's cost
The PR that puts the 4x4 into the harness measures the step for the 4x4 with all its 742 chassis boxes on both lines' workloads, kept apart because they are not the same run:
- **Goose's**: the scenario harness's world, flat ground, coasting at 25 m/s, Box3D's step profile, at 60 Hz in 4 sub-steps and at the game's step; Goose S4 read 0.240 ms at 4 sub-steps and 0.244 to 0.253 ms at 8.
- **Pomar's**: the release build, one worker, the shipped course world with its targets moving, the 4x4 at s5a_standing_runup launched at 15 m/s and coasting down the runup, the 95th percentile of a step's wall time over 10 s after 1 s of warm-up, the route asserted so every accepted run meets the same contacts; pomar read about 0.42 ms at 240/8 (pomar D-M3OFNTT5HZPYBTQW), on the development host the owner drives on, recorded with its CPU.
Each figure is recorded with its build and the host's CPU in Evidence and the slice's five-dimension learning. Whether a budget holds it is question 4.

### The first drive
After the game PRs, the owner drives with keyboard and gamepad; the dert sheet records the build and tuning identity as question 6 settles, the input used, and the owner's notes, with the questions of taste the slice leaves open (the camera, the keyboard steering, the overlay's legibility). The notes are S5a's input, as the Goose owner's were (B-LPYD3IR6FZRSRQFG, carried in S5a).

## Pull requests
Each with its tests, its STATE.md update, the records its moves touch and the C3 CI job green, after an independent review; each merges on its own and leaves c3 working. One rule for starting: no PR starts before the unit is in execute, and the unit enters execute only when this design's review is through and the owner has answered every question below, so no PR waits on a ruling once execution starts. Each PR then starts when the PRs it follows have merged. "Shaped by" names the rulings a PR implements.

One dependency graph (an arrow: merged before the next starts):
- 1 → 2
- 2 and S3's PR 7 → 3
- 2 → 8 → 9
- 3 → 4, 3 → 6
- 4 → 5
- 4 and 5 → 7

1. **The rig and the seam.** src/sim/vehicle/rig.c3; the seam moved to src/sim/vehicle/wheel.c3, taking each wheel's figures as plain data that both the rig and the box car's spec produce, so W keeps running on the box car unchanged; car.c3 (build, place, read). The four learnings that ref the seam move with it. Tests: the rig against the golden and the typed vehicle, its refusals, the fittings in reverse order, the 4x4 built and placed with its bodies where the rig says. Shaped by no question.
2. **The drivetrain and W2.4** (after 1). drivetrain.c3, the car's controls, and the game's conversion of a command into them with its reverse-on-brake tests; W2.4 on the 4x4 in sources-tests, in its own 60 Hz, 4-sub-step fixture built from the rig and the seam. Shaped by no question.
3. **The game drives the 4x4** (after 2 and S3's PR 7). Sources read in the game, the stand-in retired, `Command.reset`, placement and reset, the stepper's catch-up, input with the handbrake and reset bindings, drawing the 4x4, the chase camera following it, the smoke's coverage check, the README's driving table. Shaped by questions 1 (what R does), 2 (launch speed), 3 (catch-up) and 5 (where bindings live).
4. **Overrides and reload** (after 3). The merge, `--tuning-override`, the reload key rebuilding the simulation and the drawing, its refusals, a good reload's restart at the speed question 2 chose. Shaped by questions 1 and 2; closes B-DOUF736JFKFB5PXG.
5. **The overlay** (after 4, so its reload line has a reload to report). The screen-space layer, the text, F1 and `--overlay`, the render check. Shaped by question 7.
6. **The chase camera's turn and zoom** (after 3). Shaped by no question.
7. **Scripts, identity and build-and-run** (after 4 and 5). `--script`, the paced stepper, `--frames` and `--screenshot` for the game, the build and tuning identity in the overlay and at start, README's build, run and options. Shaped by question 6.
8. **W on the 4x4, first half** (after 2). The shared harness moved to src/scenario with the car behind a choice of fixture (the box car, or the 4x4 from the rig), the constant-drive rig, W0 to W5 on the 4x4, W1.1's no-touch and the step's cost measured on both workloads; the records that ref what moves move with it. Shaped by question 4.
9. **W on the 4x4, second half, and the box car deleted** (after 8). W6 to W12 on the 4x4 (W6.2's twelve depth checks, W6.3 at 0.12, W12's angle recomputed), the fixture choice and src/box_car and its fixtures deleted, the records that ref them re-pointed or superseded. W9 keeps 0.115 m (D-N6DNEWRL4IYMRWNQ).
Then the owner's drive on the dert sheet, and the five-dimension learning at finalize.

The physics lane (1, 2, 8, 9) and the game lane (3, 4, 6, 5, 7) can run two at once after 2, as AGENTS.local.md allows two agents.

## Alternatives considered
- **A 4x4 spec file beside the golden** (W's box car pattern): a second copy of skelly's figures drifts, as the Goose box car's stale chassis showed.
- **Keep the seam in a test-only root and build the game's car apart**: two builds of one car, and W's scenarios would not judge the car that is driven.
- **The drivetrain inside the seam**: the seam is how a wheel is built and read; a drivetrain there would make W's constant-drive scenarios carry a gearbox they do not test.
- **Reset outside the command** (a call from the app, as `reset_props` is today): the app would reach into the simulation beside the command, and a script or a test could not ask for a reset as data.
- **Changing the running world on reload**: the step rate, gravity, the vehicle and the start are built into the world, and half a change could be left applied (D-D27DHMNKZT2EEBU4).
- **Refusing a reload that changes the vehicle or the course's targets** (pomar D-KUTOSF4ZIWJJDFT3): less code, but a course or vehicle edit would need the program restarted, and Goose's restart built a new view.
- **A constant-drive path beside the drivetrain**: Goose's substitute is a rig through the same drivetrain, so the scenarios that use it still exercise the car's own wheel commands.
- **Moving W in one PR**: thirteen scenario files and the deletion in one review; split at W5/W6 each half still leaves every scenario running on one car or the other.

## Risks & open questions
- **S3's PR 7 is in review**, and PR 3 builds on its view switch, devices and course drawing; PRs 1, 2, 8 and 9 do not wait on it.
- **A gate that held on the box car may fail on the 4x4** (742 boxes in place of the tub, real shares, the drivetrain in W6.3). The Goose 4x4 passed every gate at af26120^; a failure here goes to the owner with the run.
- **742 boxes on one dynamic body**: cost and thin-slab tunnelling at speed; W11 covers the wall and strip, and PR 8 measures the cost.
- **Text is new to the C3 line**, the largest piece outside physics; question 7 chooses how.
- **Known feel issues carried, not fixed**: the gearing and coasting the Goose owner found off (B-LPYD3IR6FZRSRQFG, in S5a), the gearbox hunting in the air (B-DTCOKS3Q6YYFOX7M), independent corners on crossed ground (B-6HQ4DFTH67RYX6NT), the off-centre drift (B-5OBP6ABKE24XUF6S).
- **The kickoff's tuning clause**: under question 1's Goose option, D-73CFM6YJXEGNM6FO's "loaded at start and on a vehicle reset" is revised; that is a local decision, recorded with the ruling.

## Owner questions
Answered on sheet drive-calls/c3-s4-questions.ask.json, 2026-12-17:
1. Reset: (a), Goose's. R recovers at rest under the tuning in force, and F5 reloads and restarts. The kickoff's clause is revised to match.
2. Launch speed: (a). Start and restart launch at the authored speed, and a reset places the car at rest.
3. Catch-up: (a). A time budget of 8/60 s, never under one step, with the fraction carried over.
4. Step cost: (a). It is measured and reported, with no budget.
5. Bindings: (a). They live in code.
6. Identity: (a). Pomar's printed identity.
7. Overlay text: **(b), Nuklear through C3's extern.** This goes against the recommendation. PR 5 vendors Nuklear as a pinned binding: the pin goes in a change of its own (AGENTS.md, Pins and bumps), and its font is baked from a licensed font kept as content.

Each is a divergence between the Goose and pomar lines' S4 (D-5JO7DWGY6YPT64RZ), put when S4 opens, with the options, a recommendation first and its reason, and the PRs it shapes. All are answered before the unit enters execute. Where the two lines agreed, or where a C3 record already settles it, there is no question (below the questions).

### 1. What the reset key does (shapes PRs 3 and 4)
Goose: R recovers at rest under the tuning in force, and F5 reloads and restarts (D-D27DHMNKZT2EEBU4, kept by the Goose owner on sheet s4-feel). Pomar: R reloads the tuning and then recovers at rest, and its restart, which also reloads, is on another key (pomar's Q7(a)). The kickoff D-73CFM6YJXEGNM6FO asks for tuning "loaded at start and on a vehicle reset, with a reload key", which pomar's reading follows and Goose's R does not.
- **(a) Goose's, recommended.** R recovers at rest under the tuning in force, with no reload; F5 reloads and restarts. The kickoff's clause is revised so a recovery need not reload; D-D27DHMNKZT2EEBU4 holds. Why: R is the key pressed with the car on its roof, and it should never be refused; under (b) a tuning file mid-edit that fails to load leaves the car where it is until the file is fixed. It also keeps R from rebuilding the whole world (course, props and 742 boxes) on every press, and the two lines' owners then have the same R.
- **(b) pomar's.** R reloads, then recovers at rest; F5 still reloads and restarts. Both decisions hold as written.
- Whichever is taken, S4 keeps F5's restart only as that answer leaves it.

### 2. A launch at the start's authored speed (shapes PRs 3 and 4)
The course's starts carry a speed (fly-by starts such as s5a_cruise_60 at 16.7 m/s, authored for S5a). Goose placed the car at rest at every start and never read it. Pomar launches at the authored speed on start and restart, and recovers at rest on reset. The C3 stand-in already launches at it (S3's PR 4). Under either option a reset places at rest, as both of question 1's options and the reset tests require.
- **(a) Launch at the authored speed (pomar's), recommended.** The program's start and the restart give the chassis and every wheel the start's speed along its heading, each wheel spinning at v / r. Why: the speed is content the course authors for S5a's runs, and a value nothing reads misleads whoever edits it (the content pillar).
- **(b) Always at rest (Goose's).** Every placement is at rest and the starts' speeds go unread until S5a; the course's speeds stay as written.

### 3. How much a long frame may catch up (shapes PR 3)
The stepper drops what a frame needs beyond 8 steps (`stepper::MAX_STEPS_PER_FRAME`), a stall guard set when the step was 60 Hz, and on a frame over the cap it also drops the remainder. At 240 Hz that cap is 33 ms: any frame slower than 30 a second loses simulated time and the car runs slow. Goose kept 8 steps at 240 Hz. Pomar made the cap a time, 8/60 s (32 steps at 240 Hz), keeping a frame's fractional remainder under one step, and since that budget is zero steps below 7.5 Hz, refuses a step rate under 8 (pomar D-CFUXNLI7CECWZBD7); C3's tuning accepts step_hz from 1.
- **(a) A time budget of 8/60 s (pomar's), recommended**, with C3's low-rate contract: the budget is the whole steps 8/60 s holds but never fewer than one, so tuning's range from 1 Hz stands and every rate still advances under a stall; the fractional remainder under one step is kept across frames and across a frame over budget. Why: the guard is against a stall, which is a length of time; held as steps it shrinks fourfold with the rate, and slow motion under a heavy frame would be read as the car's feel. Tests on an exact frame clock (durations as whole multiples of 1 / (step_hz x frame_hz) s): at 240 Hz under 144 Hz frames, after n frames floor(5n / 3) steps for n = 1, 2, 4, 7 and 1000 (1, 3, 6, 11, 1666), so the remainder carries; a 100 ms frame runs 24 steps; from nothing pending, a stall of 36.5 steps' time (36.5 / 240 s) runs 32 steps and leaves an alpha of 0.5, and a following half step's frame runs one step, which a stepper that drops the remainder fails; at 1 Hz a 0.5 s frame runs none and the next 0.5 s frame runs one, and a 10 s stall runs one. Pomar's refusal under 8 Hz is the alternative: simpler, but it narrows a tuning range the C3 line has already shipped.
- **(b) 8 steps a frame (Goose's)**, the remainder dropped as now.

### 4. Whether the step's cost is a gate (shapes PR 8)
Goose measured the step (0.240 to 0.253 ms at 240 Hz coasting at 25 m/s, Box3D's profile) and set the rate by the W gates alone (D-WLIIH7NBQGAYV46D). Pomar set a new budget, the 95th percentile of a step's wall time under 1 ms on its runup workload (release, one worker, the course world, launched at 15 m/s from s5a_standing_runup and coasting), held on the development host the owner drives on with its CPU recorded, not on a CI runner; it ran the rate candidates against it and took 240 Hz in 8 at about 0.42 ms (pomar D-M3OFNTT5HZPYBTQW). The two workloads differ in build, world, speed and statistic, so their figures do not compare one to one; PR 8 measures both (Approach, The step's cost).
- **(a) Measure and report, no budget (Goose's), recommended.** Why: parity fixes the rate (milestone PLAN, "What parity fixes"; D-WLIIH7NBQGAYV46D holds), so a budget could only fail the line, not choose a rate; the cost is evidence for the evaluation, read beside the other lines' figures on the same workloads.
- **(b) Pomar's budget as a gate**, the rate unchanged: on pomar's workload, on the recorded development host and not in CI, where runners vary, a 95th percentile over 1 ms stops the slice and goes to you.

### 5. Where the key and button bindings live (shapes PR 3)
Goose: the bindings are code, in the one file that reads devices (its devices.goose; here src/app/devices.c3), listed in the README. Pomar: a content document (controls.json) names every action's keys and buttons, loaded and refused by name.
- **(a) In code (Goose's), recommended.** Why: rebinding is in no criterion of this milestone, and the pillar's content is the designer's values; a bindings document adds a loader, its refusals and a reload path for no asked-for use. It can become content when a player needs to rebind.
- **(b) A content document (pomar's).**

### 6. How the build and tuning identity reaches the feel sheet (shapes PR 7)
Both lines' criterion asks the sheet to record the build and the tuning. Goose: the overlay names the tuning files in force and the last reload's result, and the sheet records the commit. Pomar: a drive task builds a release, records the commit, whether the tree was clean, the content's git tree id and the override's path, and passes them to the game, which prints them together with the start actually selected and the effective tuning (as JSON) at start and after each good reload, and shows the identity and the start in the overlay; a refused reload prints only the refusal and leaves the identity as it was; the sheet holds the printed block verbatim.
- **(a) Pomar's printed identity, recommended**: the commit, the clean flag, content's tree id, the override's path, the selected start and the effective tuning, printed at start and after each good reload and shown in the overlay, a refused reload leaving them unchanged (tested with the reload's refusals). Why: the commit alone does not say whether the tree was clean, which override was in force or where the drive began, and a feel note is only comparable if the drive can be repeated from what the sheet records.
- **(b) Goose's: the overlay's file names and the commit on the sheet.**

### 7. What draws the overlay's text (shapes PR 5)
Goose drew its overlay through Nuklear, a C immediate-mode UI library, in its gfx package. Pomar draws glyphs from a licensed bitmap font kept as content, through a screen-space layer of its own render contract.
- **(a) A bitmap font as content through a screen-space layer (pomar's), recommended.** Why: no new native library to vendor, pin and bind for a panel of text lines; a font is content under its own licence line (REUSE), drawn by the renderer the line already has.
- **(b) Nuklear through C3's extern (Goose's).** A vendored C library with its pin, its binding and its font baking; more FFI evidence for the evaluation, at the cost of a dependency for one panel.

### Already settled, no question
Where pomar's S4 departed from the Goose rulings but a C3 record or the milestone PLAN already rules:
- **What a tuning override may reach**: content/tuning.json only, as D-XNEH4PPE6B2WOPZU rules for this line; pomar's override of several documents with arrays merged by id is not carried, and no reason has come up to ask about superseding it (the shipped corner and jump overrides are tuning.json partials).
- **Carrying the Goose gate rulings** (pomar's Q10, and its conditional rule for W7's patch): parity fixes them, W7 at 0.35 in both scenarios (milestone PLAN, "What parity fixes"; D-2DG5BJ2GEKOAFV5T). Pomar's own bounds from its owner's answers (a tyre's rest depth of 1.25 mm, a launch's travel change of 2.5 mm, the W6 15 m/s overshoot exception) are pomar's and not carried.
- **Rolling resistance in the W runs**: pomar runs its 4x4's W scenarios at 0 but for W10.2 and W11.3; the C3 box car carries skelly's 0.015 in every scenario as Goose's 4x4 did (D-RKHKLOY4V3W4X6PR), and the 4x4 keeps it.
- **One source of surface grip**: the tyre's 0.775 times the course's surface factors (D-G56RCNKVLOCELJNC), whose one source is content/course/surfaces.json.
- **What is drawn of the 4x4, and an inspection mode** (pomar's Q8 and its showcase ruling): the showroom is its own entry (D-P4AFTHHRZTOZCRY4) and draws exactly the simulated parts (D-NMXYRBUR76OZSFEW); the game draws the same; the free camera is the course's inspection (S3).
- **The drivetrain and the chase camera's conventions**: both lines took Goose's, D-FPHPJDPBSYO2GXX2 and D-76YBHRUV3EERDRE6, already records here. Pomar's keeping the camera's figures in a document of their own is moot: look.json's camera section already holds them.
- **The view the game opens in**: both open driving, the free camera a key away with the car idle; S3's view switch already sends IDLE outside driving.

- **W9's 1/15 s, one-sub-step margin**: the owner kept Goose's 0.115 m (D-N6DNEWRL4IYMRWNQ), and PR 9 carries it.

## Crosswalk from the Goose S4's criteria
The Goose S4's twelve criteria (U-G5LR22KCG5ZHPFIS at af26120^, read with `dp dig` in the Goose checkout), each against the STATE.md criteria that carry it, numbered in their order there. Criteria 5, 15 and 17 add what the C3 line needs besides: W2.4 as its own mandatory gate (D-YTRKL7I4OAIK6FAZ), the step's cost on both workloads, and the review and the five-dimension learning (D-UJCKJY3HR4YHVRY7).

| Goose S4 criterion | carried by |
|---|---|
| 1. Each figure has one source, the box car's copies gone or derived from it | 1 (one source), 14 (the box car's files gone) |
| 2. The 4x4's wheels are shown to touch none of its body's parts | 2 |
| 3. The tyre shape is chosen with the export's wheel width | 3 |
| 4. The S2 assembly drives as one body on wheel joints: road wheels mapped by site from typed content, spare excluded, with a basic drivetrain | 4 (one body, wheels by fitting, the spare excluded, the drivetrain), 5 (the drivetrain's gates) |
| 5. Input: gamepad with deadzones and disconnect handling, keyboard with steering assistance, default bindings | 6 |
| 6. Reset to a safe spawn clears velocities and interpolation history | 7 |
| 7. A toggleable overlay shows speed, commands, wheel contact and travel, and the active tuning | 8 |
| 8. Tuning JSON with typed partial overrides, a reload key and explicit reload errors | 9 |
| 9. A chase camera follows the 4x4 | 10 |
| 10. A documented Linux build-and-run | 12 |
| 11. W0 to W12 run on the 4x4 with their pass conditions, and the box car fixture is removed | 13 (W0 to W12 at their gates), 14 (removal) |
| 12. The owner's feel notes come back on a dert sheet that records the build and tuning identity | 16 |

Criterion 11 (scripted runs) carries what the Goose S4 built under its Evidence beside its criteria (D-ZAA42NSQAI672DDV) and the milestone PLAN keeps.
