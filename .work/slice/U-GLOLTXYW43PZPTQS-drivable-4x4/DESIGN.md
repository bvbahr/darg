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
`rig::derive` takes the assembly, the typed vehicle and the two tunings and returns everything a car needs, with no figure typed: the chassis's mass, centre and inertia (S2's `Assembly.chassis`, which the golden already holds to skelly's), each road wheel's site, rolling radius, width and mass and its fitted-box inertia (W's rule for the box car, now on the assembly's own wheel boxes), its static load share (`Vehicle.static_load_shares` with `min_load_share`), its hanger and travel, brake and handbrake torques from the wheel's brake block, drive share and final drive from its leg, the tyre's friction as the mean of the typed grips and its rolling resistance (vehicle_tuning's 0.015), the ride (2 Hz, 0.7), the steering lock with the stop at the inner wheel's Ackermann angle, and the engine curve, gears, reverse and final drives. Road wheels are the typed vehicle's spinning fittings, joined to their assembly bodies by fitting id, never by list position; the stowed spare is no wheel and stays chassis kit, as S2 settled. A road wheel that has no body, two wheels on one corner, a steered axle missing or doubled, or other than two wheels on each of two axles is refused, naming the fitting.

Each spring is sized to its corner's static share, so at rest each hub sits at its site and the settled chassis stands at the showroom's level pose (Goose's suspension::corner). The joint's hertz goes through the reduced mass, as W derives it (L-7GPZS5R3EZML2HV3).

Tests (sources-tests, on the pinned vehicle): each derived figure against the golden or the typed vehicle (chassis 1580.6 kg and its inertia, shares within 1e-5 of skelly's, brakes 900 / 850 / 1700 N m, the curve's knots, the ratios); each refusal; the same derivation with the fittings listed in reverse order gives the same corners. A mutation per derivation step (a share taken from the other axle, the lever's sign flipped) fails its test.

### The wheel seam on the 4x4
W built the seam so the 4x4 could take the box car's place (D-XNVOZVUSGPVTDVFY). It moves into src/sim/vehicle, unchanged in what it builds, applies and reads, now reading its figures from the rig. The chassis is one dynamic body with the assembly's boxes (742) and the golden mass set last (L-6JJLEMEGT4QHZDLX); each wheel is a sphere of the export's rolling radius on a wheel joint whose filter keeps it off its chassis (D-L4XFPUD4MV7OZTA5, D-LSGJGT7RDXZBPSIH). The Box3D calls it needs are W's, already on the audited list (toolchain/sim-boundary.json); a call that is not is added to the list in the same PR, with its layout test.

### The drivetrain
As the Goose S4 built it (D-FPHPJDPBSYO2GXX2), a pure module: one shaft speed, the mean of the driven wheels' spin through their final drives, sets the revs; every step, coasting included, the gearbox takes the gear of the most output torque below the redline, or reverse for a negative throttle; each driven wheel's motor targets the redline's spin through its gearing with the throttle's share of the curve's torque at the present revs, times its gearing and drive share; below idle the revs are held at idle, so the car pulls away on idle torque. The brake pedal is a reverse throttle below `vehicle.reverse_below`. The brake and handbrake hold a wheel at zero spin with their torques added, and a brake beats the throttle, as W's driver does. The car's answer to a `command::Command` is the drivetrain's wheel commands plus the steering angles by Ackermann from the rig.

The scenarios that need a constant torque (W2, W9 and the others W drove at 490 N m) keep a constant-drive path beside the drivetrain in the test-only harness, with its target spin capped (D-ONPBCD7BAKR2L2P6); only the game, W2.4 and W6.3 go through the drivetrain, as on the Goose line.

Tests: W2.4, carried from Goose's drive_tests at d4e4fb3 with its thresholds (STATE.md criterion 5), against numbers worked by hand from skelly's figures and never from the module's own functions; and the reverse rule below and above 1 m/s. Mutations: first's ratio 1.9 in the prediction, a shift at 0.98 of the redline, reverse through first's ratio, torque 0 past the curve's end.

### The game drives the 4x4
- **Sources.** The app reads the vehicle sources from the verified cache as the showroom does (D-VQ76JK7EYXSGP4JQ), assembles the blueprint `vehicle.blueprint` names and reads its typed vehicle, and hands both to `sim::create`; a missing cache entry or a refused vehicle stops the game before the window opens, saying why. The simulation reads no file (D-V3M4GWSJACJZ6KCF).
- **The stand-in retires.** `tuning.stand_in` and the stand-in's code and tests go; S3's spawn check moves to the 4x4's own bodies at their placed pose (the chassis boxes and wheels against elements and targets). The bodies are made after the props (D-YSJDWFH3TAOY6YOA); the chassis and each wheel keep a `pose::Pose` advanced after every step, as every moving body does (S3).
- **The command.** `command::Command` gains `reset`, a press: input reaches the simulation only as a command (D-F3G7J4PTL2L7V7IN), as on the Goose line. A press in a frame too short for a step is carried to the next step, and a frame of several steps takes it at its first step only.
- **Placement.** The car is placed at the start the tuning names, turned by its yaw: each hub at its site's rest pose, each joint at its static sag, every body's previous pose set to its current one, so nothing is drawn sliding from the old place. Reset also clears every body's velocity and the drivetrain's gear, and calls `Sim.reset_props`. What speed a placement gives, and whether the reset key also reloads, are the owner's (questions 1 and 2). Tests: placed at a start turned 30 degrees, the five bodies at their placed pose and drawn there at alpha 0, 0.5 and 1; after 5 s of driving and a reset, the next step's bodies within 2 mm of the placed pose, under 0.1 m/s and 0.1 rad/s; the press carried across a frame of no step; leaving the wheels' spin uncleared fails them.
- **Input.** Devices stay the only file that reads a device, and the bindings stay pure. Added: Space and the pad's south button for the handbrake (the command's lever is W's), R and north for reset, F1 for the overlay, F5 for the reload (as question 1 leaves it), the chase camera's drag, wheel, right stick and C or the stick's click. The trigger deadzone exists; a test holds a trigger at SDL3's rest (0, L-RO45IZVQDPFNZUGU on pomar) giving no pedal, and readings after a pad is pulled giving none.
- **Views.** The game opens driving the 4x4 behind the chase camera; Tab flies the free camera with the car idle (S3 PR 7's `view_mode`, the stand-in's place taken by the 4x4). A scripted run drives whatever the view (D-ZAA42NSQAI672DDV).
- **Drawing.** The 4x4 is drawn as the showroom draws it, exactly the simulated parts (D-NMXYRBUR76OZSFEW): the chassis's parts at the chassis's interpolated pose and each wheel at its own, through S2's render contract. The smoke's body check becomes the share of the frame the 4x4 covers, bounded as the Goose render-smoke was.
- **The stepper's catch-up** is question 4.

### Overrides and reload
A partial tuning is laid over the parsed base member by member, refusing by full path a key the base lacks, a key given twice, or an object where the base holds a value; the merged tree is then read by the base's own loader, so a bad value is refused as the loader refuses it (D-XNEH4PPE6B2WOPZU). It is built on `content::Reader`'s tree, where B-DOUF736JFKFB5PXG says it attaches, and closes that item. Which documents an override may reach is question 3.

`--tuning-override PATH` names the override at start. The reload key reads the base and the override again, checks them whole, assembles the vehicle, and builds a whole new simulation beside the running one (S3's replacement, tested in its teardown process); only then is the running one destroyed and the new one swapped in. A refusal at any stage leaves the drive exactly as it was, moving or not, and is shown in the overlay and on stderr. Tests: a good reload with a changed steering hertz and start read back from the new simulation; refusals at each stage (an unknown key, a duplicate, a bad value, an unknown start, a start the 4x4 does not fit), each leaving the old simulation's poses and velocities untouched.

### The overlay and its text
The overlay's content is a pure function from the simulation and the drive's state to lines of text, tested for a given state; it reads and never changes the simulation. Drawing it needs text, which the C3 line does not have: what draws it is question 8. Either way the render contract gains a screen-space layer drawn last, without depth, and a render check finds the panel's pixels where it is shown and none where it is hidden.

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
- W9 keeps Goose's 0.115 m margin in its 1/15 s, one-sub-step cell unless the owner rules otherwise first (B-WWRWLTCGCXCTTTVN).
The gate matrix is the milestone PLAN's "What parity fixes", unchanged. A gate the 4x4 fails at its threshold goes to the owner with the run, not to a new bound. Each figure is recorded beside the box car's (W's Evidence) and the Goose 4x4's (af26120^). Once the last scenario runs on the 4x4, src/box_car, fixtures/box_car.json and fixtures/fender_probes.json are deleted and the box car's decisions that name its files are superseded or their refs moved in the same PR (D-RKHKLOY4V3W4X6PR, D-GURURFGVIIJ2O7KZ, D-XNVOZVUSGPVTDVFY).

### The step's cost
The PR that puts the 4x4 into the harness measures Box3D's step profile and the wall time of a step for the 4x4 with all its chassis boxes, coasting at 25 m/s, at 60 Hz in 4 sub-steps and at the game's step, recorded with the host's CPU in Evidence and the slice's five-dimension learning, beside the Goose S4's 0.24 to 0.34 ms. Whether a budget gates it is question 5.

### The first drive
After the game PRs, the owner drives with keyboard and gamepad; the dert sheet records the build and tuning identity as question 7 settles, the input used, and the owner's notes, with the questions of taste the slice leaves open (the camera, the keyboard steering, the overlay's legibility). The notes are S5a's input, as the Goose owner's were (B-LPYD3IR6FZRSRQFG, carried in S5a).

## Pull requests
Each with its tests, its STATE.md update and the C3 CI job green, after an independent review; each merges on its own and leaves c3 working.
1. **The rig and the seam.** src/sim/vehicle/rig.c3, the seam moved to src/sim/vehicle/wheel.c3, car.c3 (build, place, read); the box car's harness pointed at the moved seam with its spec adapted to it, so every W scenario still runs on the box car. Tests: the rig against the golden and the typed vehicle, its refusals, W1.1 and W1.2 on the 4x4 beside the box car's, the wheels touching none of the chassis's boxes. Gated by no question.
2. **The drivetrain and W2.4** (after 1). drivetrain.c3 and the car's answer to a command; W2.4 on the 4x4 in sources-tests. Gated by no question.
3. **The game drives the 4x4** (after 1, 2 and S3's PR 7). Sources read in the game, the stand-in retired, `Command.reset`, placement and reset, input with the handbrake and reset bindings, drawing the 4x4, the chase camera following it, the smoke's coverage check, the README's driving table. Gated by questions 1 (what R does), 2 (placement speed), 4 (catch-up) and 6 (where bindings live).
4. **Overrides and reload** (after 3). The merge, `--tuning-override`, the reload key, its refusals. Gated by questions 1 and 3; closes B-DOUF736JFKFB5PXG.
5. **The overlay** (after 3; its reload line after 4). The screen-space layer, the text, F1 and `--overlay`, the render check. Gated by question 8.
6. **The chase camera's turn and zoom** (after 3, beside 4 and 5). Gated by no question.
7. **Scripts, identity and build-and-run** (after 4). `--script`, the paced stepper, `--frames` and `--screenshot` for the game, the build and tuning identity, README's build, run and options. Gated by question 7.
8. **W on the 4x4, first half** (after 2, beside 3 to 7). The harness on the rig, the constant-drive path, W0 to W5 moved, the step's cost measured. Gated by question 5 for the cost.
9. **W on the 4x4, second half, and the box car deleted** (after 8). W6 to W12 moved (W6.3 at 0.12, W12's angle recomputed), src/box_car and its fixtures deleted, the records' refs moved. Gated by B-WWRWLTCGCXCTTTVN for W9's margin only.
Then the owner's drive on the dert sheet, and the five-dimension learning at finalize.

## Alternatives considered
- **A 4x4 spec file beside the golden** (W's box car pattern): a second copy of skelly's figures drifts, as the Goose box car's stale chassis showed.
- **Keep the seam in a test-only root and build the game's car apart**: two builds of one car, and W's scenarios would not judge the car that is driven.
- **The drivetrain inside the seam**: the seam is how a wheel is built and read; a drivetrain there would make W's constant-drive scenarios carry a gearbox they do not test.
- **Reset outside the command** (a call from the app, as `reset_props` is today): the app would reach into the simulation beside the command, and a script or a test could not ask for a reset as data.
- **Changing the running world on reload**: the step rate, gravity, the vehicle and the start are built into the world, and half a change could be left applied (D-D27DHMNKZT2EEBU4).
- **Moving W in one PR**: thirteen scenario files and the deletion in one review; split at W5/W6 each half still leaves every scenario running on one car or the other.

## Risks & open questions
- **S3's PR 7 is in review**, and PR 3 builds on its view switch and devices; PRs 1, 2 and 8 do not wait on it.
- **W's finalize is in review**: B-FXUNYSXDQU5SM3A2 and the records it names are on c3-w-finalize until it merges; PR 9 moves refs of W's decisions and must follow it.
- **A gate that held on the box car may fail on the 4x4** (742 boxes in place of the tub, real shares, the drivetrain in W6.3). The Goose 4x4 passed every gate at af26120^; a failure here goes to the owner with the run.
- **742 boxes on one dynamic body**: cost and thin-slab tunnelling at speed; W11 covers the wall and strip, and PR 8 measures the cost.
- **Text is new to the C3 line**, the largest piece outside physics; question 8 chooses how.
- **Known feel issues carried, not fixed**: the gearing and coasting the Goose owner found off (B-LPYD3IR6FZRSRQFG, in S5a), the gearbox hunting in the air (B-DTCOKS3Q6YYFOX7M), independent corners on crossed ground (B-6HQ4DFTH67RYX6NT), the off-centre drift (B-5OBP6ABKE24XUF6S).
- **The kickoff's tuning clause**: under question 1's Goose option, D-73CFM6YJXEGNM6FO's "loaded at start and on a vehicle reset" is revised; that is a local decision, recorded with the ruling.

## Owner questions
Each is a divergence between the Goose and pomar lines' S4 (D-5JO7DWGY6YPT64RZ), put when S4 opens, with the options, a recommendation first and its reason, and the PRs it gates. Where the two lines agreed, or where a C3 record already settles it, there is no question (below the questions).

### 1. What the reset key does (gates PRs 3 and 4)
Goose: R recovers at rest under the tuning in force, and F5 reloads and restarts (D-D27DHMNKZT2EEBU4, kept by the Goose owner on sheet s4-feel). Pomar: R reloads the tuning and then recovers at rest, and its restart, which also reloads, is on another key (pomar's Q7(a)). The kickoff D-73CFM6YJXEGNM6FO asks for tuning "loaded at start and on a vehicle reset, with a reload key", which pomar's reading follows and Goose's R does not.
- **(a) Goose's, recommended.** R recovers at rest under the tuning in force, with no reload; F5 reloads and restarts. The kickoff's clause is revised so a recovery need not reload; D-D27DHMNKZT2EEBU4 holds. Why: R is the key pressed with the car on its roof, and it should never be refused; under (b) a tuning file mid-edit that fails to load leaves the car where it is until the file is fixed. It also keeps R from rebuilding the whole world (course, props and 742 boxes) on every press, and the two lines' owners then have the same R.
- **(b) pomar's.** R reloads, then recovers at rest; F5 still reloads and restarts. Both decisions hold as written.
- Whichever is taken, S4 keeps F5's restart only as that answer leaves it.

### 2. Placement at the start's authored speed (gates PR 3, and PR 4's restart)
The course's starts carry a speed (fly-by starts such as s5a_cruise_60 at 16.7 m/s, authored for S5a). Goose placed the car at rest at every start and never read it. Pomar launches at the authored speed on start and restart, and recovers at rest on reset. The C3 stand-in already launches at it (S3's PR 4).
- **(a) Launch at the authored speed, recover at rest (pomar's), recommended.** The program's start and F5's restart give the chassis and every wheel the start's speed along its heading, each wheel spinning at v / r; the reset key places at rest. Why: the speed is content the course authors for S5a's runs, and a value nothing reads misleads whoever edits it (the content pillar); a recovery at speed would throw the car back into whatever it just hit.
- **(b) Always at rest (Goose's).** Every placement is at rest and the starts' speeds go unread until S5a; the course's speeds stay as written.
- **(c) Always at the authored speed**, reset included.

### 3. What a tuning override may reach (gates PR 4)
Goose: an override is a partial content/tuning.json and nothing else (D-XNEH4PPE6B2WOPZU). Pomar: one override names several content documents by path (vehicle_tuning.json, the controls, the camera, the course's surfaces), merged member by member and arrays of objects by id.
- **(a) content/tuning.json only (Goose's), recommended.** Why: content/vehicle_tuning.json holds values cited to skelly's pinned code, and an override of them would make the driven car silently not skelly's (D-IY3CWO2YAVLHSFOH); the course is the course's, and an override of its surfaces would make a run's ground differ from the course everyone else drives. A wider override can follow when S5a needs one, by the same merge.
- **(b) Several documents, by path (pomar's).** One override for every tuning a drive is built from, arrays merged by id.

### 4. How many steps a long frame may run (gates PR 3)
The stepper drops what a frame needs beyond 8 steps (`stepper::MAX_STEPS_PER_FRAME`), a stall guard set when the step was 60 Hz. At 240 Hz that is 33 ms: any frame slower than 30 a second loses simulated time and the car runs slow. Goose kept 8 steps at 240 Hz; pomar made the cap a time, 8/60 s, which is 32 steps at 240 Hz.
- **(a) A time budget of 8/60 s (pomar's), recommended.** Why: the guard is against a stall, which is a length of time; held as steps it shrinks fourfold with the rate, and slow motion under a heavy frame would be read as the car's feel. Tests on an exact frame clock: a 100 ms frame runs 24 steps at 240 Hz, a 150 ms stall runs 32 and keeps under a step's remainder.
- **(b) 8 steps a frame (Goose's).**

### 5. Whether the step's cost is a gate (gates PR 8)
Goose measured the step (0.24 to 0.34 ms at 240 Hz) and set the rate by the W gates alone (D-WLIIH7NBQGAYV46D). Pomar made 240 Hz in 8 provisional, set a budget (the 95th percentile of a step's wall time under 1 ms on a fixed coasting route, in release), and ships the lowest rate that passes five gates and the budget.
- **(a) Measure and report, no budget (Goose's), recommended.** Why: parity fixes the rate (milestone PLAN, "What parity fixes"; D-WLIIH7NBQGAYV46D holds), so a budget could only fail the line, not choose a rate; the cost is evidence for the evaluation, read beside the other lines' figures.
- **(b) Pomar's budget as a gate**, the rate unchanged: a step over 1 ms at the 95th percentile on the fixed route fails CI and goes to you.

### 6. Where the key and button bindings live (gates PR 3)
Goose: the bindings are code, in the one file that reads devices (its devices.goose; here src/app/devices.c3), listed in the README. Pomar: a content document (controls.json) names every action's keys and buttons, loaded and refused by name.
- **(a) In code (Goose's), recommended.** Why: rebinding is in no criterion of this milestone, and the pillar's content is the designer's values; a bindings document adds a loader, its refusals and a reload path for no asked-for use. It can become content when a player needs to rebind.
- **(b) A content document (pomar's).**

### 7. How the build and tuning identity reaches the feel sheet (gates PR 7)
Both lines' criterion asks the sheet to record the build and the tuning. Goose: the overlay names the tuning files in force and the last reload's result, and the sheet records the commit. Pomar: a drive task builds a release, records the commit, whether the tree was clean, the content's git tree id and the override's path, and passes them to the game, which prints them with the effective tuning (every document after the override, as JSON) at start and after each good reload; the sheet holds that block verbatim.
- **(a) Pomar's printed identity, recommended.** Why: the commit alone does not say whether the tree was clean or which override was in force, and a feel note is only comparable if the drive can be repeated from what the sheet records.
- **(b) Goose's: the overlay's file names and the commit on the sheet.**

### 8. What draws the overlay's text (gates PR 5)
Goose drew its overlay through Nuklear, a C immediate-mode UI library, in its gfx package. Pomar draws glyphs from a licensed bitmap font kept as content, through a screen-space layer of its own render contract.
- **(a) A bitmap font as content through a screen-space layer (pomar's), recommended.** Why: no new native library to vendor, pin and bind for a panel of text lines; a font is content under its own licence line (REUSE), drawn by the renderer the line already has.
- **(b) Nuklear through C3's extern (Goose's).** A vendored C library with its pin, its binding and its font baking; more FFI evidence for the evaluation, at the cost of a dependency for one panel.

### Already settled, no question
Where pomar's S4 departed from the Goose rulings but a C3 record or the milestone PLAN already rules:
- **Carrying the Goose gate rulings** (pomar's Q10, and its conditional rule for W7's patch): parity fixes them, W7 at 0.35 in both scenarios (milestone PLAN, "What parity fixes"; D-2DG5BJ2GEKOAFV5T). Pomar's own bounds from its owner's answers (a tyre's rest depth of 1.25 mm, a launch's travel change of 2.5 mm, the W6 15 m/s overshoot exception) are pomar's and not carried.
- **Rolling resistance in the W runs**: pomar runs its 4x4's W scenarios at 0 but for W10.2 and W11.3; the C3 box car carries skelly's 0.015 in every scenario as Goose's 4x4 did (D-RKHKLOY4V3W4X6PR), and the 4x4 keeps it.
- **One source of surface grip**: the tyre's 0.775 times the course's surface factors (D-G56RCNKVLOCELJNC), whose one source is content/course/surfaces.json.
- **What is drawn of the 4x4, and an inspection mode** (pomar's Q8 and its showcase ruling): the showroom is its own entry (D-P4AFTHHRZTOZCRY4) and draws exactly the simulated parts (D-NMXYRBUR76OZSFEW); the game draws the same; the free camera is the course's inspection (S3).
- **The drivetrain and the chase camera's conventions**: both lines took Goose's, D-FPHPJDPBSYO2GXX2 and D-76YBHRUV3EERDRE6, already records here. Pomar's keeping the camera's figures in a document of their own is moot: look.json's camera section already holds them.
- **The view the game opens in**: both open driving, the free camera a key away with the car idle; S3's view switch already sends IDLE outside driving.

### Already with the owner, outside S4's questions
- W9's 1/15 s, one-sub-step margin (B-WWRWLTCGCXCTTTVN): PR 9 carries Goose's 0.115 m unless that is ruled first.
