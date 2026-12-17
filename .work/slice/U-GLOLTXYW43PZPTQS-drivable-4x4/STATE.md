---
phase: initialize
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-17
success_criteria:
  - 'One source per figure: the 4x4 the game and the W scenarios drive is derived in src/sim from S2''s assembly and typed vehicle, content/vehicle_tuning.json and content/tuning.json (chassis mass, centre and inertia from the assembly, each corner''s site, tyre radius and mass, the tyre''s friction as the mean of the typed grips, rolling resistance, static load share, travel, brake and handbrake torques, drive shares, ride, steering lock with Ackermann, engine curve, gears, reverse and final drive); tests hold each figure to the golden or the pinned vehicle, and no figure of the 4x4 is typed in code'
  - 'The 4x4''s wheels touch none of its body''s parts: in W1.1 and every W6 run no wheel''s contact names its chassis, and each tyre''s depth inside the chassis boxes is asserted above 0 where it overlaps them, so the joint''s filter is what keeps them apart (D-L4XFPUD4MV7OZTA5); spheres a metre smaller fail the overlap checks'
  - 'The tyre shape is chosen with the export''s wheel width: W10 on the 4x4 runs the sphere against 32- and 16-sided hulls of the export''s width at 15 m/s, its gates held, and the choice (the sphere, D-LSGJGT7RDXZBPSIH, unless the run says otherwise) is recorded with the figures'
  - 'The S2 assembly drives as one body on four Box3D wheel joints: road wheels taken from the typed vehicle by fitting with the stowed spare not a wheel, through the automatic gearbox on skelly''s engine curve with the brake pedal reversing below reverse_below (D-FPHPJDPBSYO2GXX2); settled on flat ground each hub rests at its site and the chassis at the showroom''s level pose, leaning under 0.02 degrees (W1.1)'
  - 'W2.4 passes on the 4x4 as a mandatory gate (D-YTRKL7I4OAIK6FAZ), thresholds as Goose''s drive_tests at d4e4fb3: the torque at 500, 1250, 2400, 3600, 4700 and 6000 rpm within 0.01 N m of the hand-worked curve; each change up within 0.1 % of the output speed worked by hand (5200 rpm over 2.9, 1.9 and 1.4, then 5093.75 over 1.0); fifth held past its redline; reverse''s target spin and torque within 0.001 of hand values; pulling away in first at 0.4 s at 0.9 to 1.05 of the idle-torque prediction; 2 to 4 changes up and none down in 9 s of full throttle'
  - 'Input: the keyboard and the first connected gamepad make one command on the input side (D-F3G7J4PTL2L7V7IN): stick and trigger deadzones rescaled to reach 1, a trigger at SDL3''s rest reading no pedal, a pad pulled mid-drive releasing its pedals at once, the keyboard''s steering assistance from content/tuning.json''s input section, and default bindings for every action the README''s driving table lists, the handbrake''s key and button among them; each is held by a headless test on readings'
  - 'Reset to a safe spawn: the reset command puts the 4x4 at the start the tuning names, clears every body''s linear and angular velocity, the drivetrain''s gear and the interpolation history (each body drawn at its placed pose at any alpha) and puts the props back (D-YSJDWFH3TAOY6YOA), a press in a frame too short for a step being taken by the next step; what the key does besides and the speed a placement gives follow the owner''s rulings on questions 1 and 2 of DESIGN.md, each with its test; leaving the wheels'' spin uncleared fails them'
  - 'A toggleable overlay (F1, --overlay) shows the speed in km/h and m/s, gear and revs, the command, each wheel''s contact and travel from rest in mm, the tuning in force, the step rate and sub-steps, and what the last reload said; it reads the simulation and changes nothing; its lines are tested for a given state and its panel by a render check that finds pixels where it is shown and none where it is hidden'
  - 'Tuning JSON with typed partial overrides: --tuning-override lays a partial document over the base as the owner''s scope ruling (DESIGN.md question 3) and D-XNEH4PPE6B2WOPZU set, refusing by full path a key the base lacks or one given twice, and checks the merged tuning whole; the reload key reads every document again and builds and checks the new simulation whole, start and vehicle included, before the running one is let go, so a refusal leaves the drive as it was and is shown in the overlay and on stderr; one test per refusal'
  - 'A chase camera follows the 4x4''s interpolated chassis and eases round as it turns; a drag turns it as the showroom''s orbit does and the right stick the stick''s way, the wheel zooms within the look''s limits, and C or the stick''s click recentres (D-76YBHRUV3EERDRE6); headless tests hold each, and a render check finds the 4x4 over a bounded share of the frame'
  - 'Scripted runs (D-ZAA42NSQAI672DDV): --script plays the timed commands of content/scripts in whole frames, as the only source of commands, and the corner and jump scripts with their overrides load and play; tests hold each segment ending on its exact frame and the frame''s steps counted without the stall cap'
  - 'A documented Linux build-and-run: README.md says how to fetch the vehicle sources, build, run and drive the 4x4 (keys and pad), with the options; the smoke drives the 4x4 headless in CI'
  - 'W0 to W12 run headless on the 4x4 in the C3 CI job behind the wheel seam, with their predictions recomputed from the 4x4 (W12''s static tipping angle from its own centre and track, W6.3 through its own drivetrain at Goose''s throttle of 0.12 with the match-torque throttle retired, D-GURURFGVIIJ2O7KZ): every gate and structural assertion holds at its unchanged threshold and at the rate the milestone PLAN''s "What parity fixes" names, W7''s 0.35 patch in both scenarios included, and each figure marked measured is reported beside its gate; a gate the 4x4 fails at its threshold goes to the owner with the run'
  - 'Once W0 to W12 run on the 4x4, the box car is gone: src/box_car, fixtures/box_car.json and fixtures/fender_probes.json are deleted, and a search of src for box_car finds nothing'
  - 'The game''s step for the 4x4 with all its chassis boxes, on the course, is measured (Box3D''s step profile and the wall time a step takes, at 60 Hz in 4 sub-steps and at the game''s step) and reported as evidence for the evaluation, beside whatever the owner rules on question 5 of DESIGN.md (D-WLIIH7NBQGAYV46D holds)'
  - 'The owner drives the 4x4 on the proving ground with keyboard and with gamepad and returns feel notes on a dert sheet that records the build and tuning identity'
  - 'Every pull request merges into c3 with the C3 CI job green after an independent review, and a learning records the slice''s evidence on the five dimensions, saying for each finding whether C3 or a library causes it (D-UJCKJY3HR4YHVRY7)'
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
- any drivetrain or suspension mechanism beyond the Goose S4's: low range, a clutch's slip, engine braking, air drag, anti-roll bars, solid axles (B-6HQ4DFTH67RYX6NT), holding the gear in the air (B-DTCOKS3Q6YYFOX7M), gears by the driver; these are wave C's;
- tuning the feel (S5a takes the owner's notes); cast-based wheels (D-NX224MMW3L42D7YP); sound; other platforms;
- contact filters and pre-solve callbacks (D-PV3AU6XJN4FGTJT5).

## Context & constraints
- The authority for what S4 carries is the retired Goose unit U-G5LR22KCG5ZHPFIS, read with `dp dig U-G5LR22KCG5ZHPFIS` in the Goose checkout (its last version at af26120^), and Goose's code and tests at d4e4fb3 and af26120^ there; pomar's S4 (`origin/pomar:.work/slice/U-CZPIW4VEQATBJEAG-drivable-4x4/`) is an input. The milestone PLAN's S4 entry names what is kept, recomputed and asked.
- Parity fixes the gates: no ruling here changes a W gate's threshold or rate, and a recomputed figure is a prediction (milestone PLAN, "What parity fixes").
- Each divergence between the Goose and pomar lines goes to the owner when S4 opens (D-5JO7DWGY6YPT64RZ); DESIGN.md's Owner questions list them with the PR each gates, and no PR starts on a question before its ruling.
- Builds on: S2 (delivered: assembly, typed vehicle, chassis mass, render contract, showroom); S3 (in execute: the world, poses, props, the free camera; its PR 7, drawing, Tab and the devices' side of the bindings, is in review on c3-s3-pr7); W (every scenario in c3; its finalize is in review on c3-w-finalize, where B-FXUNYSXDQU5SM3A2, B-WWRWLTCGCXCTTTVN, D-YTRKL7I4OAIK6FAZ, D-GURURFGVIIJ2O7KZ, D-RKHKLOY4V3W4X6PR and D-XNVOZVUSGPVTDVFY live until it merges).
- The game steps at 240 Hz in 8 sub-steps (D-WLIIH7NBQGAYV46D); the simulation reads no device, window, clock or file (D-F3G7J4PTL2L7V7IN), so the vehicle sources reach it as data the app reads from the verified cache (D-VQ76JK7EYXSGP4JQ).
- No cornerstone decisions before the milestone closes (B-5CH27PXD6MLYRGBK).

## Next
Initialize: the design, the plan and the owner questions are drafted for review; the questions then go to the owner on a dert sheet. The unit moves to execute once the owner has answered and the review is through.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] backlog: B-FXUNYSXDQU5SM3A2 (on c3-w-finalize until W's finalize merges) is this unit's scope; once it is on c3, drop it with a note naming this unit

## Log
- 2026-12-17 initialized
- 2026-12-17 design, plan and owner questions drafted from the Goose S4 (U-G5LR22KCG5ZHPFIS), pomar's S4 and the C3 line as of c3 0cac413
