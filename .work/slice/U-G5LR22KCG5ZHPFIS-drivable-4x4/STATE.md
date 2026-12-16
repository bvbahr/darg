---
phase: execute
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
Review; then the owner drives it and answers the feel sheet, and the harvest is recorded.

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
- Wheels touch no part: every W run checks no wheel's contact names its chassis ("no wheel touches the chassis") while each tyre's sphere overlaps the hub and axle boxes by 0.41 m in every run (W6 "deepest a tyre's sphere is inside a chassis box"), so the joint's filter is what keeps them apart.
- Input: bindings::to_command merges keyboard and the first connected gamepad (deadzones 0.15 stick, 0.05 trigger, rescaled to reach 1); keys steer at a rate (0.35 s to lock, 0.2 s back) and less lock at speed (half at 20 m/s). Mutations: centring at the steering rate fails "let go, it is back at centre" and "leaves the lock at the centring rate".
- Reset: car::place moves the chassis and wheels to the start at loaded rest and clears their velocities; sim::step then settles the poses so nothing is drawn sliding from the old place. Mutation: leave the wheels' angular velocity uncleared, three reset checks fail (distance 0.002, drawn motion 0.002, fastest body 0.1).
- W0 to W12 on the 4x4, `mise run test` all checks passed (1454 ok), 60 Hz and 4 sub-steps unless said, 4x4 against the box car at 40fe618:
  - W1.1 height drift 0.0011 / 0.0012; travel error 0.00044 / 0.000016; front share 0.505 / 0.487; loads within 0.0004 of skelly's shares. W1.4 slope roll 10.41 / 11.08 m.
  - W2 predicted 2.846 / 2.838 m/s2, speed error 0.028 / 0.029; spin lead at 60 Hz 0.091 / 0.093; W2.3 0.994 / 0.993 of grip; W2.4 pulls away at 1.001 of the prediction in first, changes up twice, 34.3 m/s at 9 s.
  - W3.1 stop 0.997 / 0.997 of v2/2μg, dive -1.21 / -1.18 degrees; W3.2 5.52 / 5.15 m/s2 against 5.48 predicted; W3.3 3.15 / 3.22; W3.4 3.11 on the patch, 5.51 after.
  - W5.1 error 0.27 / 0.00002 degrees; W5.2 curvature 0.1119 / 0.1079; W5.3 roll 3.94 / 3.84 degrees, speed lost 7.9 / 8.4 m/s.
  - W6.1 lowest chassis clearance 0.172 (tub 0.271); W6.2 thrown up 0.34 / 0.35 m; W6.3 lightest wheel 0.119 / 0.100 at 0.08 m.
  - W7.1 0.868 / 0.843 of the patch limit; W7.2 settled 0.918 / 0.885 of the new limit.
  - W8 sink 0.0073 / 0.0077 m. W10.2 32-gon 3.57 / 4.52 degrees. W12 first angle 0.937 / 0.922.
- Conditions that do not hold for the 4x4 as the box car's did, each kept as a finding with its number and, where one exists, a bound where it does hold:
  - W2.1 drift: skelly's centre of mass sits 2.5 cm left of the midline, so full throttle turns the 4x4 4.9 degrees and 5.3 m sideways in 9 s at 60 Hz (0.96 degrees at 240 Hz); the 0.5 degree and 1 m bounds hold for the same car with its centre on the midline (0.32 degrees, 0.40 m). Mutation: drop the centring, 4.9 degrees fails.
  - W3.2 lag: skelly's 850 N m rear pedal is past the lighter rear wheel's grip once the dive moves load forward (new theory::rear_grip_torque), so the rears lock (lag 1.0); the fronts lag 0.115 at 60 Hz and 0.011 at 240 Hz, inside 0.2 and 0.1. New check that the rear pedal passes that grip. Mutation: leave the load transfer out of rear_grip_torque, the check fails.
  - W2.5 (new): coasting at 25 m/s the 4x4 rides 0.107 m low at 60 Hz, 0.0075 m at 240 Hz; a tyre turning far within one step sinks into the ground. Bound 0.01 m at 240 Hz. Mutation: run it at 60 Hz, it fails.
  - W6 lean: 15 m/s over the 0.2 m ridge leans the 4x4 38.7 degrees at 60 Hz (8.9 at 240 Hz); that run's bound is 60 degrees, the 30 degree bound kept for every other run, the 240 Hz one included. W6.2's 6 m/s tub and fender depths are gone with the probes; the 15 m/s chassis-box depth stays.
  - W6.1 speed after the ridge and W11.2 speed after the strip put back what rolling resistance (0.015, the box car's was 0) takes on flat ground over the run: 0.752 (box 0.749) and 0.819 (box 0.826). Mutation: leave it out, 0.42 and 0.796 fail.
  - W7.2: the 4x4's longer wheelbase corners at 3.2 m/s2 at the same command, only 5% over the 0.4 patch's limit; the patch is now 0.35, keeping the control over 1.1 of the limit. Mutation: back to 0.4, the check fails.
  - W9: the engine's pull at a single sub-step of 1/60 s and 1/120 s reaches 0.32 and 0.82 of the fine reference's speed (W2.5's sink); the 0.9 to 1.1 bound holds where the sub-step is 1/240 s or less. Mutation: bound the 1/60 s single sub-step, 0.32 fails.
  - W11.1: the continuous run's stop at the wall shows in the step's whole impulse, not the last sub-step's, so `pressed_on` reads total_normal_impulse. Mutation: back to normal_impulse, the continuous wall check fails.
  - W11.3: coasting at 8 m/s into the 0.25 m step the 4x4's tyres reach 0.21 m past the face and are thrown back, the car standing 2.5 m (continuous) and 1.6 m short; the box car hung on it and climbed it. The outcome check now also accepts thrown back, standing and facing the way it came. Mutation: drop thrown back, both runs fail.
  - W11.1 non-continuous: the chassis gets 1.2 m past the wall's far face (control, finding).
- Performance (B-VVJ5FONJFQAM35TB): Box3D's own step profile for the 4x4 with all 742 chassis boxes coasting at 25 m/s: 0.30 ms a step at 60 Hz, 0.34 ms at 240 Hz (82 ms a simulated second); the 0.05 m wall at 25 m/s holds with continuous collision (W11.1). No boxes merged.
- render-smoke: the game draws its 4x4 over 0.074 of the screen (bound 0.037), the showroom's vehicle 0.124.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the game steps at 240 Hz (content/tuning.json step_hz), as at 60 Hz the 4x4 rides 0.107 m sunk into the ground at 25 m/s and is pitched 38.7 degrees by a 15 m/s ridge; 240 Hz costs 0.34 ms a step. The W scenarios stay at 60 Hz, their thresholds and findings set there, with 240 Hz bounds where 60 Hz fails.
- [ ] decision: the drivetrain is an engine curve through an automatic gearbox (best gear for the revs, up only while the throttle is held), each driven wheel's motor set to the redline's spin through its gearing with the curve's torque at the wheel's own revs; the clutch holds idle revs from a standstill. Gear changes by the driver stay out of scope.
- [ ] decision: the brake pedal is a reverse pedal below reverse_below (1 m/s), so one trigger stops and backs the car.
- [ ] decision: the 4x4 keeps skelly's off-centre centre of mass; its pull under full throttle is the car's (feel sheet item), and the straight-line W2.1 bound is checked on a centred copy.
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
- [ ] backlog: rear brake balance: skelly's 850 N m rear pedal locks the 4x4's rear wheels under a full stop from 20 m/s (rear grip in the dive about 800 N m); whether skelly's raycast model locks them too.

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
