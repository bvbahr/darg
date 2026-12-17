---
phase: initialize
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-17
awaiting: owner
success_criteria:
  - 'One source per figure: the 4x4 the game and the W scenarios drive is derived in src/sim from S2''s assembly and typed vehicle, content/vehicle_tuning.json and content/tuning.json (chassis mass, centre and inertia from the assembly, each corner''s site, tyre radius and mass, the tyre''s friction as the mean of the typed grips, rolling resistance, static load share, travel, brake and handbrake torques, drive shares, ride, steering lock with Ackermann, engine curve, gears, reverse and final drive); tests hold each figure to the golden or the pinned vehicle, and no figure of the 4x4 is typed in code'
  - 'The 4x4''s wheels touch none of its body''s parts: in W1.1 and every W6 run no wheel''s contact names its chassis, and in each of the three W6.2 ridge runs (6 m/s and 15 m/s at 60 Hz in 4 sub-steps, 15 m/s at the game''s step) each tyre''s maximum depth inside the chassis boxes over the run is asserted above 0, twelve checks, so a run in which a tyre never reaches into a chassis box fails and the joint''s filter is shown to be what keeps them apart (D-L4XFPUD4MV7OZTA5); spheres a metre smaller fail all twelve'
  - 'The tyre shape is chosen with the export''s wheel width: W10 on the 4x4 runs the sphere against 32- and 16-sided hulls of the export''s width at 15 m/s, its gates held, and the choice (the sphere, D-LSGJGT7RDXZBPSIH, unless the run says otherwise) is recorded with the figures'
  - 'The S2 assembly drives as one body on four Box3D wheel joints: road wheels taken from the typed vehicle by fitting with the stowed spare not a wheel, through the automatic gearbox on skelly''s engine curve with the game''s brake pedal, in its conversion of a command and never in the car, reversing below reverse_below (D-FPHPJDPBSYO2GXX2). Two offsets are kept apart: the frame is placed at the typed vehicle''s standing height, which lifts the export''s assembled pose by the 7 mm its wheel centres sit below their rolling radius (L-H2CW5SSIRP6KKUPV), the export''s geometry; and each joint is anchored for its spring''s static sag, the spring sized to its corner''s static share, so the hub settles at its site. Settled on flat ground in W1.1 (60 Hz, 4 sub-steps), every bound inclusive: the frame within 5 mm of the standing height, each joint''s travel within 20 % of the spring theory''s rest, each hub within 5 mm of a tyre radius above the ground, and the lean from the showroom''s level pose at most 0.02 degrees'
  - 'W2.4 passes on the 4x4 as a mandatory gate (D-YTRKL7I4OAIK6FAZ), with Goose''s drive_tests at d4e4fb3 as its thresholds, in the 60 Hz, 4-sub-step fixture, against numbers worked by hand from skelly''s figures: the curve''s torque at 500, 1250, 2400, 3600, 4700 and 6000 rpm strictly less than 0.01 N m from the hand-worked value; for each change up, the gearbox in the lower gear at 0.999 and in the next at 1.001 of the output speed worked by hand (5200 rpm over 2.9, 1.9 and 1.4, then 5093.75 over 1.0); fifth held past its redline; a reversing throttle selects reverse, and the rear wheel''s target spin (-5200 rpm over 2.6 and 3.5) and its torque from a standstill (280 N m through 2.6 and 3.5, a quarter share) each within 0.1 % of the hand value, relative as Goose''s harness::near is; pulling away in first at 0.4 s at 0.9 to 1.05 of the idle-torque prediction, inclusive; 2 to 4 changes up and none down in 9 s of full throttle, a change that skips a gear counted once'
  - 'Input: the keyboard and the first connected gamepad make one command on the input side (D-F3G7J4PTL2L7V7IN): stick and trigger deadzones rescaled to reach 1, a trigger at SDL3''s rest reading no pedal, a pad pulled mid-drive releasing its pedals at once, the keyboard''s steering assistance from content/tuning.json''s input section, and default bindings for every action the README''s driving table lists, the handbrake''s key and button among them; each is held by a headless test on readings'
  - 'Reset to a safe spawn: the reset command puts the 4x4 at the start the tuning names, clears every body''s linear and angular velocity, the drivetrain''s gear and the interpolation history (each body drawn at its placed pose at any alpha) and puts the props back (D-YSJDWFH3TAOY6YOA), a press in a frame too short for a step being taken by the next step; a reset always places at rest; whether the key also reloads, and whether a launch (program start, restart) gives the start''s authored speed, follow the owner''s rulings on questions 1 and 2 of DESIGN.md, each with its test; leaving the wheels'' spin uncleared fails the reset tests'
  - A toggleable overlay (F1, --overlay) shows the speed in km/h and m/s, gear and revs, the command, each wheel's contact and travel from rest in mm, the tuning in force, the step rate and sub-steps, and what the last reload said; it reads the simulation and changes nothing; its lines are tested for a given state and its panel by a render check that finds pixels where it is shown and none where it is hidden
  - 'Tuning JSON with typed partial overrides: --tuning-override lays a partial content/tuning.json over the base (D-XNEH4PPE6B2WOPZU), refusing by full path a key the base lacks or one given twice, and checks the merged tuning whole; the reload key reads every document again and builds the new simulation and the new drawing of the course and the 4x4 whole, start and vehicle included, before the running ones are let go, so a refusal at any stage leaves the drive and its picture as they were and is shown in the overlay and on stderr; one test per refusal'
  - A chase camera follows the 4x4's interpolated chassis and eases round as it turns; a drag turns it as the showroom's orbit does and the right stick the stick's way, the wheel zooms within the look's limits, and C or the stick's click recentres (D-76YBHRUV3EERDRE6); headless tests hold each, and a render check finds the 4x4 over a bounded share of the frame
  - 'Scripted runs (D-ZAA42NSQAI672DDV): --script plays the timed commands of content/scripts in whole frames, as the only source of commands, and the corner and jump scripts with their overrides load and play; tests hold each segment ending on its exact frame and the frame''s steps counted without the stall cap'
  - 'A documented Linux build-and-run: README.md says how to fetch the vehicle sources, build, run and drive the 4x4 (keys and pad), with the options; the smoke drives the 4x4 headless in CI'
  - 'W0 to W12 run headless on the 4x4 in the C3 CI job behind the wheel seam, with their predictions recomputed from the 4x4 (W12''s static tipping angle from its own centre and track, W6.3 through its own drivetrain at Goose''s throttle of 0.12 with the match-torque throttle retired, D-GURURFGVIIJ2O7KZ): every gate and structural assertion holds at its unchanged threshold and at the rate the milestone PLAN''s "What parity fixes" names, W7''s 0.35 patch in both scenarios included, and each figure marked measured is reported beside its gate; a gate the 4x4 fails at its threshold goes to the owner with the run'
  - 'Once W0 to W12 run on the 4x4, the box car is gone: src/box_car, fixtures/box_car.json and fixtures/fender_probes.json are deleted, and a search of src for box_car finds nothing'
  - 'The step''s cost for the 4x4 with all its 742 chassis boxes is measured on both lines'' workloads, each named with its figure, the build and the host''s CPU: Goose''s (coasting at 25 m/s on flat ground, Box3D''s step profile, at 60 Hz in 4 sub-steps and at the game''s step) and pomar''s (release, one worker, the course world, launched at 15 m/s from s5a_standing_runup and coasting, the 95th percentile of a step''s wall time over 10 s after 1 s of warm-up); it is reported as evidence for the evaluation, held to whatever the owner rules on question 4 of DESIGN.md (D-WLIIH7NBQGAYV46D holds)'
  - The owner drives the 4x4 on the proving ground with keyboard and with gamepad and returns feel notes on a dert sheet that records the build and tuning identity
  - Every pull request merges into c3 with the C3 CI job green after an independent review, and a learning records the slice's evidence on the five dimensions, saying for each finding whether C3 or a library causes it (D-UJCKJY3HR4YHVRY7)
---

# slice/drivable-4x4

## Purpose
The owner drives skelly's classic 4x4 on the proving ground and says how it feels, on a car built as the Goose line's S4 built it, so the lines' feel and effort compare (D-UJCKJY3HR4YHVRY7); W's box car gives way to the one source S2 reads, and W0 to W12 move onto the car they were written for.

## Scope
In:
- the 4x4 in the simulation from S2's assembly and typed vehicle, on W's wheel seam, in S3's world, replacing the stand-in;
- the drivetrain (engine curve, automatic gearbox, high range, reverse on the brake);
- input from keyboard and gamepad, the handbrake's and reset's bindings, reset and placement;
- the overlay and the text it needs, typed partial overrides, the reload key, the chase camera's turn and zoom, scripted runs;
- W0 to W12 on the 4x4 with W2.4 (B-FXUNYSXDQU5SM3A2, D-YTRKL7I4OAIK6FAZ), the box car's removal;
- the step's cost measured on this line, README's build-and-run, the owner's first drive on a dert sheet.

Out:
- any drivetrain or suspension mechanism beyond the Goose S4's. Wave C's plan takes the gearing and air drag and the open differential (S5a) and the gear held in the air (B-DTCOKS3Q6YYFOX7M, S5b); low range, a clutch's slip, engine braking, anti-roll bars and gears by the driver are candidates no slice has taken; the wheels on the axle beams (B-6HQ4DFTH67RYX6NT) stay deferred outside the milestone, coming in only if S5b's crossed-ground runs fail through the independent corners and the owner widens the scope;
- tuning the feel (S5a takes the owner's notes); cast-based wheels (D-NX224MMW3L42D7YP); sound; other platforms;
- contact filters and pre-solve callbacks (D-PV3AU6XJN4FGTJT5).

## Context & constraints
- The authority for what S4 carries is the retired Goose unit U-G5LR22KCG5ZHPFIS, read with `dp dig U-G5LR22KCG5ZHPFIS` in the Goose checkout (its last version at af26120^), and Goose's code and tests at d4e4fb3 and af26120^ there; pomar's S4 (`origin/pomar:.work/slice/U-CZPIW4VEQATBJEAG-drivable-4x4/`) is an input. The milestone PLAN's S4 entry names what is kept, recomputed and asked.
- Parity fixes the gates: no ruling here changes a W gate's threshold or rate, and a recomputed figure is a prediction (milestone PLAN, "What parity fixes").
- Each divergence between the Goose and pomar lines goes to the owner when S4 opens (D-5JO7DWGY6YPT64RZ); DESIGN.md's Owner questions list them with the PRs each shapes, and all of them are answered before the unit enters execute.
- Builds on: S2 (delivered: assembly, typed vehicle, chassis mass, render contract, showroom); S3 (in execute: the world, poses, props, the free camera; its PR 7, drawing, Tab and the devices' side of the bindings, is in review on c3-s3-pr7); W (every scenario in c3, its finalize merged: B-FXUNYSXDQU5SM3A2 and D-YTRKL7I4OAIK6FAZ set this slice's W scope, and D-GURURFGVIIJ2O7KZ, D-RKHKLOY4V3W4X6PR, D-XNVOZVUSGPVTDVFY and the learnings that ref src/box_car are the records its PRs move or retire).
- The game steps at 240 Hz in 8 sub-steps (D-WLIIH7NBQGAYV46D); the simulation reads no device, window, clock or file (D-F3G7J4PTL2L7V7IN), so the vehicle sources reach it as data the app reads from the verified cache (D-VQ76JK7EYXSGP4JQ).
- No cornerstone decisions before the milestone closes (B-5CH27PXD6MLYRGBK).

## Next
Held for the owner: sheet drive-calls/c3-s4-questions.ask.json on the dert shelf asks the seven questions of DESIGN.md (reset key, launch speed, catch-up, step cost, bindings, identity, overlay text). The design passed Astra's review in three rounds. On the answers: record them in DESIGN, then phase execute and start PR 1 (physics lane).

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] backlog: B-FXUNYSXDQU5SM3A2 is this unit's scope; drop it once PR 9 merges, with a note naming this unit

## Log
- 2026-12-17 initialized
- 2026-12-17 design, plan and owner questions drafted from the Goose S4 (U-G5LR22KCG5ZHPFIS), pomar's S4 and the C3 line as of c3 0cac413
- 2026-12-17 revised on Astra's review of 00898af (ten findings), rebased onto c3 with W's finalize merged: W2.4's tolerances, one dependency graph and one rule for execute, record refs moved with their targets, the drive each scenario uses as Goose's, Q3 settled by D-XNEH4PPE6B2WOPZU, Q2(c) dropped, pomar's catch-up and cost consequences, reload's drawing, the observables, wave C's candidates, and a crosswalk from Goose's twelve criteria
- 2026-12-17 revised on Astra's second review of fdf316f: scenarios drive the car's controls below the game's reverse-on-brake conversion, W2.1's game-step drift on the constant rig with its whole-torque shares, a stall test that keeps the remainder, and PR 4 shaped by question 2
