---
phase: execute
awaiting: owner
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
  - BR
created: 2026-12-16
success_criteria:
  - Each figure below has one source, the box car's copies gone or derived from it
  - The 4x4's wheels are shown to touch none of its body's parts
  - The tyre shape is chosen with the export's wheel width
  - 'The S2 assembly drives as one body on wheel joints: road wheels mapped by site from typed content, spare excluded, with a basic drivetrain'
  - 'Input: gamepad with deadzones and disconnect handling, keyboard with steering assistance, default bindings'
  - Reset to a safe spawn clears velocities and interpolation history
  - A toggleable overlay shows speed, commands, wheel contact and travel, and the active tuning
  - Tuning JSON with typed partial overrides, a reload key and explicit reload errors
  - A chase camera follows the 4x4
  - A documented Linux build-and-run
  - W's scenarios W0 to W12 run on the 4x4 with their pass conditions, and the box car fixture is removed
  - The owner's feel notes come back on a dert sheet that records the build and tuning identity
---

# slice/drivable-4x4

## Purpose
The owner can drive the assembled classic 4x4 on the proving ground and judge its feel; the box car's typed-in copies of skelly's figures give way to the one source S2 reads.

## Scope
In: the 4x4 on wheel joints from the typed vehicle and assembly; a basic drivetrain; gamepad and keyboard input as commands; reset; overlay; tuning overrides and reload; chase camera; W0 to W12 on the 4x4; the box car's removal; backlog B-F3YF7NW2EAHG2A63, B-VVJ5FONJFQAM35TB, B-4CXOEEAQKL5E33GB, B-I3ILTVEBYIJMT373.
Out: tyre models beyond Box3D friction, skelly's raycast suspension, gear shifting by the driver, sound.

## Context & constraints
S2 reads the 4x4's assembly, wheels, drive and suspension from skelly content at pin 2fef84e1f1f1b199e4f4ebc94c8db9ffcfde8fa5; S3's course and the command boundary (D-F3G7J4PTL2L7V7IN) stand.

### Origin
Promoted from backlog: B-XDY2FUMSUMPSJWJZ S4 makes one source of each box car figure S2 reads from skelly

### Why
W's box car (src/carspec.goose, src/tests/fixtures/boxcar.json) types in figures that S2 now reads from skelly, and some are stale: its chassis is 1678.6 kg with inertia 2994 / 3101 / 581 kg m2, from S2's superseded box method and the 1785 kg kerb weight, where the assembly's skelly-golden chassis is 1580.6 kg and 2879 / 2972 / 582. Two copies of one figure drift; S4, retiring the box car, makes one source of each.

### Done-when
- Each figure below has one source, the box car's copies gone or derived from it
- The 4x4's wheels are shown to touch none of its body's parts
- The tyre shape is chosen with the export's wheel width

### Notes
- Steering lock: carspec steering.centre_lock_radians 0.5 and vehicle_tuning steering_lock 0.5, both citing MAX_STEER_RADIANS; carspec::steering_angles (Ackermann) is what S4's steering of the typed vehicle's steered wheels needs.
- Ride: carspec ride.body_hertz 2.0 / damping_ratio 0.7 and vehicle_tuning spring_hz / damping_ratio, both citing RAYCAST_TUNING; carspec's droop and bump 0.2 against the typed vehicle's articulationMetres 0.4.
- Brakes: boxcar 900 / 850 / 1700 N m typed in, which the typed vehicle reads from skelly's brake blocks.
- Drive: boxcar's constant 490 N m per wheel against the engine curve, gearbox, range and final drive.
- Tyre: boxcar radius 0.375 m, width 0.1875 m, mass 26.6 kg, friction 0.78 as the mean of the two grips, rolling resistance 0, against the export's wheel, the assembly's wheel mass, the typed vehicle's two tyre axes and vehicle_tuning's rolling_resistance 0.015.
- Axles: boxcar half track 0.743 and axle z 1.34 / -1.2 against the assembly's wheel sites.
- Wheel contact: the wheel joint's filter covers only the body it joins (D-L4XFPUD4MV7OZTA5), and tyres overlap the axle and brake boxes by design.
- Tyre shape: the sphere (D-LSGJGT7RDXZBPSIH) has no width; revisit it against the export's wheel width.
- Friction: the world multiplies a tyre's friction by the surface's (sim::FRICTION_MIXING, MIX_MULTIPLY, D-D6H3QNYNRVQ63EBN), and S3's course gives each material its own friction; S4 sets the 4x4's tyre friction from the typed vehicle's grip against that rule, through sim::world_def, so the course's materials scale it as they scale the box car's.


## Next
Owner decides the revised W gates and judges the feel (sheet: /opt/coding/share/darg/s4-feel/s4-feel.ask.json)

The commits carry failing tests on purpose: the original W gates the 4x4 does not meet (W2.1 and W6 lean at 60 Hz; W3.2 rear lag; W6.1 and W11.2 speed after; W11.1's non-continuous control; W11.3's outcome), kept unloosened for the owner to rule on each with its numbers and a proposed criterion (Evidence). Main is merged (19b8267) and review approved the fixes and the merge. Once the owner has answered, the harvest is recorded.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Static load shares: vehicle::static_load_shares ports skelly's staticLoadShares (vehicleWeight.ts) with MIN_LOAD_SHARE as vehicle_tuning min_load_share; the golden now carries skelly's own shares for the whole car (0.2602 / 0.2448 / 0.2552 / 0.2398) and the test matches them to 1e-5. Mutation: flip the sign of the z lever, the test fails.
- Each road wheel names the suspension it hangs from (Wheel.hanger); the test checks each hangs from its own axle. Mutation: take hangers from the first suspension found, the test fails.
- Axle beams (B-F3YF7NW2EAHG2A63): vehicle::beams ports skelly's suspensionOf for solid axles and bogies: ends far side first, pivot, offsets, articulation and twist share (spring track over track, squared: 0.4529 for the 4x4). The golden gains `suspensionBeams`, by skelly's own suspensionOf at the pin (the golden tool now writes it; this once computed from vehicleSuspension.ts at the pin over the blueprint's fittings and the golden's wheels); the test matches both axles. The riders skelly moves with a beam are not read, as darg's chassis is one rigid body; no darg physics uses the beams yet (W6.3: independent corners). Mutation: leave the spacing unsquared, the test fails.
- Showroom at its settled pose (B-4CXOEEAQKL5E33GB): suspension::corner sizes each spring to its static share so its hub sits at its site at rest, so the settled pose is the assembled one, level, at vehicle::standing_height, which the showroom draws. W1.1 holds it: height drift 0.0011 m and the new "settled lean from the showroom's level pose" 0.0007 degrees (bound 0.02). Mutation: size each spring by the other axle's share, the lean reads 0.061 and fails.
- Tuning overrides: content::overridden lays a partial document over a base, an object's members one by one and anything else whole, refusing a key the base has not ("vehicle.steering.hertzz is not a known key") or a value where the base has an object; tuning::read_overridden then checks the result as the base is checked, so a bad value is refused naming its key. tuning_tests: 12 checks (what it names changes, the rest stays, empty loads, unknown keys at two depths, object replaced, bad value, wrong type, not an object, not JSON, missing file). Mutation: skip the unknown-key walk, both unknown-key checks fail.
- Override keys given twice are refused before the merge, anywhere in the override, by full path ("vehicle.steering.hertz is given 2 times", "vehicle.probe[0].a ..."), as a lookup finds only the first and the merge would drop the other unseen. Three checks: top level, nested, inside an array. Mutation: allow a key twice, all three fail.
- Reload: `--tuning-override PATH` and F5 read content/tuning.json and the override again, and check the result whole, start and blueprint included (darg.goose refusal_of), before the running drive is let go: a refusal stays on screen in the overlay ("reload: ...") and leaves the drive as it was, place, speed, camera and all. Leaving a drive releases the mouse the free camera may hold. Not covered by a headless test: the key needs a window; the parts it calls are (tuning override checks above).
- Overlay (src/overlay.goose, F1, `--overlay`): speed in km/h and m/s, gear and revs, the command, each wheel's contact (`grounded`) and travel from its rest in mm, the tuning files, step rate, sub-steps, tyre shape, steering joint, key steering and deadzones, and the last reload's word. It reads the sim and changes nothing; drawn on lavapipe in the screenshots.
- Chase camera orbit and zoom (B-I3ILTVEBYIJMT373): camera::Command (turn, zoom steps, recentre) is a view command, built by chase_bindings from a left-button drag, the wheel and the right stick, and taken by view::draw beside the free camera's; the camera keeps its turn as the 4x4 turns and eases round to it, zooms within min_distance..max_distance keeping its angle down, and C or the right stick's click puts it back. look_tests: quarter turn rests on the right, the turn stays as the subject turns, zoom limits both ways, recentre, eased round; refusals for max_distance short of distance and a whole-distance zoom step. input_tests: deadzone, drag and stick directions and rates, recentre passes. `mise run boundary` passes. Mutation: drop the turn from the resting bearing, two camera checks fail.
- Scripts (src/script.goose, `--script PATH`): timed commands played in place of the devices, in whole frames of 1 / frame_hz, so the simulation runs the same every time; content/scripts/corner.json and jump.json with their tuning overrides setting the start. Each segment ends on the frame nearest its time from the start, kept in f64, so ten 0.1 s segments end on frame 60, not 59; the frame's steps come from stepper::Paced, integer counts with no stall cap, so a 10 Hz script at 240 Hz steps 24 a frame and the script never runs ahead of the simulation. input_tests: segments in turn to their exact frames, none once run out, ten tenths, the shipped corner's turn-in on frame 180 exactly, refusals (steer, no time, shorter than a frame, unknown key, frame rate, segments false / {} / 3 not an array), the shipped scripts and overrides load; paced: 24 steps a 10 Hz frame, 240 over fifty 50 Hz frames, alpha 0.8. Mutations: count each segment twice as long, two checks fail; truncate rather than round the end frame, ten tenths fails; cap the paced steps at 8 a frame, two paced checks fail; take segments as any node, the three not-an-array checks fail.
- Reset: a press in a frame too short for a step is kept for the next step (darg.goose), where before it was lost.
- Screenshots, 1280x720, lavapipe headless, in /scratch/agent2/darg/U-G5LR22KCG5ZHPFIS/shots/ (taken by /scratch/agent2/darg/U-G5LR22KCG5ZHPFIS/shots.sh): chase.png (half throttle, 3 s, chase camera behind on the runup), overlay.png (the same with the overlay), corner.png (r15 skidpad, 7 s in, steer -0.6 at 49 km/h, inner wheels -42 / -33 mm, outer +30 / +38 mm), jump-480.png (on J1's kicker at 107 km/h, rear wheels pressed 160 / 137 mm), jump-540.png (in the air past the lip, all four at full droop -62 mm, rolled about 10 degrees), jump-630.png (landed upright at 109 km/h).
- One source per figure: src/rig.goose derives the chassis (1580.6 kg, centre and inertia from the assembly's boxes), each corner (site, tyre from the export's wheel and the assembly's wheel mass, friction the mean of the typed grips 0.8 / 0.75, rolling resistance 0.015, static share, droop and bump, brake 900 / 850 / 1700, drive share), ride (2 Hz, 0.7), steering lock 0.5 with Ackermann, and the engine curve, gears 2.9 / 1.9 / 1.4 / 1.0 / 0.8, reverse 2.6 and final drive 3.5, from skelly at 2fef84e1f1f1b199e4f4ebc94c8db9ffcfde8fa5. carspec.goose, boxcar.json, probes.goose and fender_probes.json are gone; `rg -i "boxcar|carspec" src` finds nothing.
- Wheels touch no part: W1.1 and the W6 runs (ridges, crossed ground) check that no wheel's contact names its chassis ("no wheel touches the chassis"); the other W runs do not. In the big-ridge runs every tyre's sphere overlaps the hub and axle boxes, the fronts by 0.41 m and the rears by 0.35 to 0.38 m (W6.2 "deepest the <corner> tyre's sphere is inside a chassis box", asserted above 0 for each tyre at 6 m/s, 15 m/s and 15 m/s at the game's step, scenario::the_games()), so the joint's filter is what keeps each apart. Mutation: take each sphere a metre smaller, all twelve overlap checks fail.
- Unique claims (vehicle.goose, skelly's suspensionOf at vehicleSuspension.ts:234-239): each road wheel counts the parts with a suspension or an anti-roll bar that carry it (Wheel.claims, a part with both counted once), and vehicle::beams couples only wheels claimed once. vehicle_tests: the cart's wheels are each claimed once and its front axle makes its one beam; the cart with front_left resting on both axles reads, front_left is claimed twice and no beam is made. Mutation: couple a wheel claimed more than once, "no beam couples a wheel two suspension parts claim" fails.
- Drivetrain, as built (car.goose): one shaft speed, the mean of the driven wheels' spin through their final drives, sets the revs for every wheel; the gear is chosen again every step from that speed, coasting included, as the gear of the most output torque below the redline, and REVERSE while the throttle is negative. New checks against hand-worked numbers from skelly's figures, not engine_torque: the curve at 500, 1250, 2400, 3600, 4700 and 6000 rpm; the changes up at fourth's crossover 5093.75 rpm and the other gears' redline; fifth held past its redline; reverse at -59.84 rad/s and 637 N m a wheel; the launch in first predicted from 280 N m at idle through 2.9, 3.5 and a quarter (4.19 m/s2, pulling away at 1.001 of it). W2.4 counts a change that skips gears as one. Mutation: first's ratio 1.9 in the launch's prediction, the pull-away check fails. Mutations: torque 0 past the curve's end, the curve check fails; shift at 0.98 of the redline, the shift check fails; reverse through first's ratio, both reverse checks fail.
- Production step: sim::SUB_STEPS is 8 (was 4), so the game steps 1/240 s in 8 sub-steps. Box3D's step profile at 240 Hz coasting at 25 m/s: 0.240 ms at 4 sub-steps, 0.244 to 0.253 ms at 8; the 742 chassis boxes' collision costs most of a step. scenario::the_games() is that step (content/tuning.json's step_hz, sim::SUB_STEPS) and the 240 Hz checks of W2.1, W2.5 and W3.2 run at it.
- Input: bindings::to_command merges keyboard and the first connected gamepad (deadzones 0.15 stick, 0.05 trigger, rescaled to reach 1); keys steer at a rate (0.35 s to lock, 0.2 s back) and less lock at speed (half at 20 m/s). Mutations: centring at the steering rate fails "let go, it is back at centre" and "leaves the lock at the centring rate".
- Reset: car::place moves the chassis and wheels to the start at loaded rest and clears their velocities; sim::step then settles the poses so nothing is drawn sliding from the old place. Mutation: leave the wheels' angular velocity uncleared, three reset checks fail (distance 0.002, drawn motion 0.002, fastest body 0.1).
- Props with the 4x4 (main merged at 19b8267): the reset command also calls sim::reset_props, which settles B-F2RKJIFYFZ6SWFH7 (drop it at finalize). prop_tests run on the game's sim with the 4x4 at the fixture start, clear of every prop, and gain "a reset command's step draws the thrown cone from its authored pose" and "and leaves it this far from there" (within 0.002 m). Mutation: leave reset_props out of sim::step, both fail. The props are drawn after the vehicle's parts and the targets (view::prop_item), and render-check throws a prop in the same world it draws the 4x4 in.
- W0 to W12 on the 4x4, 60 Hz and 4 sub-steps unless said, 4x4 against the box car at 40fe618; `mise run test` fails 11 checks, the original gates listed further down:
  - W1.1 height drift 0.0011 / 0.0012; travel error 0.00044 / 0.000016; front share 0.505 / 0.487; loads within 0.0004 of skelly's shares. W1.4 slope roll 10.41 / 11.08 m.
  - W2 predicted 2.846 / 2.838 m/s2, speed error 0.028 / 0.029; spin lead at 60 Hz 0.091 / 0.093; W2.3 0.994 / 0.993 of grip; W2.4 pulls away at 1.001 of the prediction in first, changes up twice, 34.3 m/s at 9 s.
  - W3.1 stop 0.997 / 0.997 of v2/2μg, dive -1.21 / -1.18 degrees; W3.2 5.52 / 5.15 m/s2 against 5.48 predicted; W3.3 3.15 / 3.22; W3.4 3.11 on the patch, 5.51 after.
  - W5.1 error 0.27 / 0.00002 degrees, within 1 degree; the rise is the tyres' rolling resistance (0.015, the box car's 0), which Box3D applies against the steering joint too: with it at 0 the 4x4's error is 0.0009 degrees. W5.2 curvature 0.1119 / 0.1079; W5.3 roll 3.94 / 3.84 degrees, speed lost 7.9 / 8.4 m/s.
  - W6.1 lowest chassis clearance over the ridge 0.172 m, now over all 742 chassis boxes (the box car's was its tub alone, 0.271), against the unchanged 0.10 m minimum; W6.2 thrown up 0.34 / 0.35 m; W6.3 lightest wheel 0.119 / 0.100 at 0.08 m.
  - W7.1 0.868 / 0.843 of the patch limit; W7.2 settled 0.918 / 0.885 of the new limit. Both cars have a 2.54 m wheelbase; the 4x4 corners at 3.2 m/s2 at the same command, only 5% over the 0.4 patch's limit, so the patch is now 0.35 to keep the control over 1.1 of the limit (back to 0.4, the control check fails). This changes the gate's scenario and is the owner's to confirm.
  - W8 sink 0.0073 / 0.0077 m. W10.2 32-gon 3.57 / 4.52 degrees. W12 first angle 0.937 / 0.922.
- Every original W gate is back as it was (review, physics 1-5); the production step is checked beside the 60 Hz one where a gate names a rate. Status, 60 Hz with 4 sub-steps / the game's 1/240 s with 8:
  - W2.1 drift, bounds 0.5 degrees and 1 m: 4.90 degrees, 5.28 m (FAIL) / 0.22 degrees, 0.21 m (pass). Skelly's centre of mass sits 0.02455 m right of the midline (x = -0.02455, left is +x) and the car turns right. Control, the same car with its centre on the midline and each corner's share worked again for it: 0.008 degrees, 0.02 m; its shares balance on the moved centre (new check, within 1 mm). The drift shrinks with the solver's sub-step (1/240 s 4.9, 1/960 s 0.96, 1/1920 s 0.22 degrees), which set SUB_STEPS to 8. Mutation: the control without its shares worked again, the balance check fails (-0.0245 m); SUB_STEPS 4, the game's-step drift fails (0.96 degrees).
  - W3.2 lag, bounds 0.2 at 60 Hz and 0.1 at the game's step: fronts 0.115 / 0.008 (pass), rears 1.0 / 1.0 (FAIL): the rear left locks, and it alone. Each wheel's signed spin as a share of v / R while braking, least to most, 60 Hz / the game's step (measured): front left 0.885 to 1.009 / 0.992 to 1.003, front right 0.903 to 1.020 / 0.995 to 1.003, rear left -0.0007 to 0.865 / -0.000005 to 0.825 (locked), rear right 0.807 to 1.001 / 0.925 to 1.001 (rolling, lagging 0.19 at 60 Hz). The rear left is the lighter rear, the centre of mass being right of the midline: theory::rear_grip_torque takes it, its static load the chassis share plus its own wheel's mass, less half the whole car's transfer: 811 N m against skelly's 850 N m pedal there.
  - W6 lean, bound 30 degrees on every run: 15 m/s over the 0.2 m ridge 38.7 degrees at 60 Hz (FAIL), 8.81 at 1/240 s and 8 sub-steps, the game's (pass); 6 m/s 9.8 (pass). The overlap checks at 6 m/s and 15 m/s are back as within, now for each tyre (pass, above).
  - W6.1 speed after the ridge, bound 0.6 to 1.0 of before: 0.421 / 0.426 (FAIL); with rolling drag on flat ground put back (measured only) 0.752 / 0.757.
  - W9 speed after the throttle against a t from theory::drive_acceleration at a constant 490 N m a wheel, bound 0.9 to 1.1 on every cell to 1/60 s: 1.004 to 1.022 (pass, all 10 cells). Mutation: the reference at 1.2 times the torque, all 10 fail.
  - W11.1 non-continuous control, bounds chassis 0.1 to 0.5 m and tyres -0.05 to 0 m past the far face: chassis 1.195 m, tyres -0.059 m (FAIL both) / chassis -0.05 m, tyres -0.42 m (FAIL both: nothing tunnels at the game's step). The continuous run passes (tyres 0.026 m short of the near face).
  - W11.2 speed after the strip, bound 0.8 to 1.05: 0.796 (FAIL) / 0.963 (pass); rolling drag put back (measured only) 0.819 / 0.986.
  - W11.3 outcome, climbed, hung or arrested within STAND_OFF 0.5 m: neither run (FAIL both): the front tyres reach 0.21 m past the face, the car is thrown back at 0.10 of its 8 m/s and rolls to stand 2.51 m (continuous) and 1.61 m short / 1.96 m and 1.92 m short. The rebound speed is measured.
  - W2.5 (new): coasting at 25 m/s the 4x4 rides 0.107 m low at 60 Hz, 0.0055 m at the game's step; a tyre turning far within one step sinks into the ground. Bound 0.01 m at the game's step. Mutation: run it at 60 Hz, it fails.
  - W11.1: the continuous run's stop at the wall shows in the step's whole impulse, not the last sub-step's, so `pressed_on` reads total_normal_impulse. Mutation: back to normal_impulse, the continuous wall check fails.
- Performance (B-VVJ5FONJFQAM35TB): Box3D's own step profile for the 4x4 with all 742 chassis boxes coasting at 25 m/s: 0.30 ms a step at 60 Hz, 0.24 to 0.34 ms at 240 Hz (under 82 ms a simulated second), 8 sub-steps costing about 0.01 ms more than 4; the 0.05 m wall at 25 m/s holds with continuous collision (W11.1). No boxes merged.
- render-smoke: the game draws its 4x4 over 0.074 of the screen (bound 0.037), the showroom's vehicle 0.124.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the game steps at 240 Hz (content/tuning.json step_hz) in 8 solver sub-steps (sim::SUB_STEPS), as at 60 Hz the 4x4 rides 0.107 m sunk into the ground at 25 m/s and is pitched 38.7 degrees by a 15 m/s ridge, and at 4 sub-steps full throttle veers it 0.96 degrees in 9 s against 0.22 at 8; the step costs about 0.25 ms. The W scenarios keep the design's 60 Hz with their original bounds, and the gates that name a rate are checked at the game's step too.
- [ ] decision: the drivetrain is an engine curve through an automatic gearbox: one shaft speed, the mean of the driven wheels' spin through their final drives, sets the revs; every step, coasting included, the gearbox takes the gear of the most output torque below the redline, or reverse for a negative throttle; each driven wheel's motor is set to the redline's spin through its gearing with the curve's torque at those revs; the clutch holds idle revs from a standstill. Gear changes by the driver stay out of scope.
- [ ] decision: the brake pedal is a reverse pedal below reverse_below (1 m/s), so one trigger stops and backs the car.
- [ ] decision: the 4x4 keeps skelly's centre of mass, 0.02455 m right of the midline; its pull to the right under full throttle comes of the solver's sub-step, not of the car (0.22 degrees at the game's step), and a centred copy with its shares worked again is W2.1's control.
- [ ] decision: W scenarios that need a constant torque at the wheels (constant_drive) cap its target spin at 40 m/s of road speed, as a tyre spun 2.3 rad a sub-step sinks into the ground and drops the chassis onto its boxes.
- [ ] decision: a tuning override is a partial tuning laid over content/tuning.json, member by member, refusing any key the base has not, and checked whole after: the base stays the one place every key is named and given a value, and a misspelt override key is an error rather than a silent no-op.
- [ ] decision: F5 restarts the drive under the tuning read again, at the start it names, rather than changing the running world: the step rate, gravity, the vehicle and the start are all built into it, and one path for every key is simpler and cannot leave half a change applied. The new tuning is checked whole, start and vehicle included, before the running drive is let go, so a refused reload costs nothing.
- [ ] decision: a scripted run (`--script`) guarantees the simulation, not the picture: the script is the only source of sim commands, counted in whole frames, so every run steps the same; reset, F5 and the driving devices do nothing in it. The view's controls (chase camera, F1, Tab, Escape) stay live, as they change nothing simulated; a screenshot repeats when they are left alone.
- [ ] decision: the chase camera turns by a drag as the showroom's orbit does (the vehicle turns with the drag) and by the right stick as a game's camera stick does (the camera goes the stick's way); its turn and zoom stay until C or the stick's click, as the overlay lists.
- [ ] backlog: the automatic gearbox hunts once the wheels leave the ground: on J1 it shifts from 2nd to 5th in the air and back to 2nd at the redline on landing (jump-540.png, jump-630.png); hold the gear while no driven wheel is grounded.
- [ ] backlog: J1's course note says about 85 km/h at the lip from rest; the 4x4 reaches 107 km/h, so the run-up or the note wants a look with the owner.
- [ ] learning: Goose checks an entry point's uncalled functions on their own, so a content check that throws (exception::throw needs a caller's handler) and is called by no module of that entry fails its typecheck; such a check lives beside its only caller. A recursive fn may not take or build a non-fixed-size temporary in its cycle: pass buffers in by reference.
- [ ] learning: a Box3D wheel spinning far within a step sinks into the ground: the contact is found once a step and its anchors turn away with the wheel in the sub-steps, so the solver lets it in. 25 m/s on a 0.375 m tyre sinks the 4x4 0.107 m at 60 Hz, 0.019 m at 120 Hz, 0.0075 m at 240 Hz; more sub-steps at 60 Hz barely help (0.034 m at 16). Polygon tyres make it worse.
- [ ] learning: Box3D's ManifoldPoint.total_normal_impulse counts the relax pass as well as the sub-steps, so over the step it is about twice the weight a resting car puts on the ground; it tells whether a contact pressed at all in the step, but is no force.
- [ ] learning: wheel::read's normal force is the last sub-step's impulse; a rolling wheel can read 0 while grounded (separation < 0) when only earlier sub-steps pushed. The overlay shows contact from `grounded`.
- [ ] backlog: hang the 4x4's wheels on its axle beams (vehicle::beams) instead of four independent corners, so crossed ground keeps all four wheels loaded as skelly's solid axles do (W6.3 finding: 0.12 of static at 0.08 m).
- [ ] backlog: rear brake balance: skelly's 850 N m rear pedal locks the 4x4's lighter rear wheel, the rear left, under a full stop from 20 m/s (its grip in the dive 811 N m); whether skelly's raycast model locks it too.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 the typed vehicle gives each road wheel its suspension and skelly's static load share
- 2026-12-16 the game drives skelly's 4x4 from gamepad and keys, resets it, and W0 to W12 run on it; the box car is gone; D-D6H3QNYNRVQ63EBN and L-ZKHGBSKAS25GP6BY now ref src/rig.goose, where the tyre friction and the steering angles moved
- 2026-12-16 the typed vehicle derives each axle's beam as skelly's suspensionOf does
- 2026-12-16 W1.1 holds the settled 4x4 to the showroom's level pose
- 2026-12-16 the tuning takes a partial override, refused naming any key it does not have
- 2026-12-16 the game shows an overlay, reads its tuning again on F5, turns and zooms its chase camera by view commands, plays driving scripts, and the README says how to build, run and drive it
- 2026-12-16 review (runtime): a reload is checked whole before the drive is let go; override keys given twice are refused; scripts count whole frames, step without the stall cap, refuse segments that are not an array, and are the only source of sim commands
- 2026-12-16 review (physics): the original W gates are restored, the game's step checked beside 60 Hz, and the game steps in 8 sub-steps; a wheel two suspension parts claim is coupled by neither; the drive is checked against hand-worked numbers
- 2026-12-16 main merged: props, the grid's line width, the joined profile's toe and the closure check; the reset puts the props back too
- 2026-12-16 review approved; its nits: the launch is predicted from skelly's idle torque by hand, each tyre's overlap is asserted, the structural ridge runs at the game's step, and each wheel's signed spin shows only the rear left locks; awaiting the owner on the gates and the feel
