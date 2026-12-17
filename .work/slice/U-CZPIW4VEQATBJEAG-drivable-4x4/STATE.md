---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - The assembled 4x4 from S2 drives on S3's course on wheel joints from W, road wheels mapped by site in typed content (spare excluded), with a basic drivetrain; it draws exactly the parts it simulates, the spare included
  - Gamepad (deadzones, disconnect) and keyboard (steering assistance) input with default bindings; reset to a safe spawn that clears velocities and interpolation history
  - A toggleable overlay (speed, commands, wheel contact and travel, active tuning), tuning JSON with typed partial overrides, a reload key and explicit reload errors (D-DZYKDUKDU4SMWJHG), and a chase camera
  - W's scenarios rerun on the 4x4 and the box car's spec deleted; a documented Linux build-and-run
  - The owner's feel notes come back on a dert sheet recording the build and tuning identity
  - Each pull request into pomar is merged after an astra review
---

# slice/drivable-4x4

## Purpose
The owner drives skelly's assembled 4x4 on the proving ground and says how it feels, on a car built as the Goose line's S4 built it, so the two lines' feel and effort compare (D-ZGDPJIVDXUXGOJBF); W's box car gives way to one source of each figure.

## Scope
In: the 4x4 from S2's assembly and typed vehicle on W's wheel joints in S3's world; road wheels by fitting, axle and side, spare excluded; static load shares, the placement offset and static sag; placement and recovery at the course's starts; the step rate confirmed; a basic drivetrain (engine curve, automatic gearbox, high range); gamepad and keyboard input with deadzones, disconnect, steering assistance and default bindings; reset; the overlay and the text it needs in the render contract; tuning overrides, one surface source and reload; the chase camera; W0 to W12 on the 4x4 and the box car's removal; the release path and README's build-and-run; the feel-notes sheet; retiring S1's stand-in.
Out: any further drivetrain or suspension mechanism (low range, clutch, engine braking, slip curve, anti-roll, solid axles, air drag, gear holding in the air, gears by the driver), which stay evidence-backed candidates for the S5 slices' envelopes and enter S4 only if an S4 acceptance test fails without one; cast-based wheels (D-RVOUF5ERZNJVVNK6); sound; any platform but Linux.

## Context & constraints
- Builds on unmerged work: W's seam and vehicle layer (PR #27, W5 to W12 still to come), S3's course world and paving (PR #28), S2's finalize (PR #29). PLAN.md's wave 0 needs none of them.
- The command boundary stands (D-F3G7J4PTL2L7V7IN): input assists on its side and the sim never reads a device; scripted runs replace devices and clock in one place (D-3HXIK776YJZPUUJP).
- What is drawn goes through src/render (D-TKQR7RZDDWYT3UD2); looks and bindings are content with loaders in src/content (D-BME2TSTSRWPAP4GA); tuning not owned by the export is validated JSON with a reload key (D-DZYKDUKDU4SMWJHG); driving values come from skelly at the pin (D-VI6GHHVTED4CSCEW).
- The friction rule is the milestone PLAN's: the tyre's 0.775 times the surface factor.
- The Goose line's S4 (U-G5LR22KCG5ZHPFIS) is carried by the milestone PLAN's S4 entry: only figures main's records state, or its state at af26120^ shows, are cited.
- Lead's calls (2026-12-16, on astra's design review): wheels derived by fitting, axle and side; skelly's frame with the placement offset apart from static sag; 240 Hz in 8 sub-steps as the provisional baseline, confirmed by step-rate; a licensed bitmap font through a screen-space layer.
- Pinned pomar v0.1.0; checks through tools/; build output under DARG_BUILD.

## Next

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### W-on-4x4 comparison

Filled by each row task under its own heading only (cells per the plan's P6). T6 audits it.

#### T1

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|
| W6.0 | - | car-independent: no comparison | - | - |

#### T2a

4x4 column: the local `mise run test -- -v` figures (debug and release print the same) with the verdict they printed; CI's verdict is filled once the branch is pushed (this worker does not push). Box car column: the 997-test baseline at 01fd0d60. Goose column: figures cited as `G:N`, line N of `git -C /home/agent1/devel/darg show af26120^:.work/slice/U-G5LR22KCG5ZHPFIS-drivable-4x4/STATE.md` (4x4 figure of its "4x4 / box car" pairs; line 84 and 85 are at 60 Hz with 4 sub-steps, line 92 states its rates as the solver's sub-step, 60/4 being 1/240 s, 240/4 1/960 s, 240/8 1/1920 s). "main states none" means that file and D-2DG5BJ2GEKOAFV5T (checked on main) give no figure for that row at that rate; the file's lines 92 and 125 were checked rate by rate.

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|
| W0 front left angle (band [-0.4622, -0.4182]) | 60/4 | -0.4402144, pass; CI pending | -0.4402146, pass | main states none |
| W0 front right angle (band [-0.6053, -0.5477]) | 60/4 | -0.57653236, pass; CI pending | -0.57653266, pass | main states none |
| W0 speed after the throttle | 60/4 | 3.008, recorded; CI pending | 3.008349, recorded | main states none |
| W0 steered motor torque delivered, share (within 5 %) | 60/4 | 0.99999976, pass; CI pending | 1.0000004, pass | main states none |
| W1.1 chassis height drift (bound 0.005) | 60/4 | -0.0010810196, pass; CI pending | -0.0010809898, pass | 0.0011 (G:84) |
| W1.1 chassis height drift | shipped | -0.0010941923, pass; CI pending | none: not run at shipped | main states none |
| W1.1 tyre furthest from ground (bound 0.005) | 60/4 | 0.0011386871, pass; CI pending | 0.0011052489, pass | main states none |
| W1.1 loads sum (band [16218.5, 16880.5]) | 60/4 | 16546.39, pass; CI pending | 16546.395, pass | main states none |
| W1.1 loads sum | shipped | 16549.686, pass; CI pending | none: not run at shipped | main states none |
| W1.1 front share (4x4 band [0.49499, 0.51499]) | 60/4 | 0.504987, pass; CI pending | 0.5051629, pass | 0.505 (G:84) |
| W1.1 front share | shipped | 0.5049879, pass; CI pending | none: not run at shipped | main states none |
| W1.1 resultant closure (bound 1e-5) | 60/4 | 7.376e-08, pass; CI pending | 7.376085e-08, pass | main states none |
| W1.1 closure, rolling (bound 1e-5) | 60/4 | 7.376e-08, pass; CI pending | 1.4752199e-07, pass | main states none |
| W1.1 rest with sleep off, sink | 60/4 | 0.0011475384, recorded; CI pending | none: no box car run | main states none |
| W1.2 ring-down frequency (band [1.6, 2.4]) | 60/4 | 1.9617088, pass; CI pending | 1.9616237, pass | main states none |
| W1.2 ring-down damping (band [0.55, 0.85]) | 60/4 | 0.71888715, pass; CI pending | 0.71885794, pass | main states none |
| W1.2 frequency, damping | shipped | 1.9771872, 0.69134265, recorded; CI pending | none: not run at shipped | main states none |
| W1.3 sleeps, throttle wakes it (speed, at least 0.5) | 60/4 | sleeps, 1.503621, pass; CI pending | sleeps, 1.503676, pass | main states none |
| W1.3 throttle speed | shipped | 1.5036366, recorded; CI pending | none: not run at shipped | main states none |
| W1.4 handbrake slip (bound 0.05) | 60/4 | 0.007838599, pass; CI pending | 0.0078060552, pass | main states none |
| W1.4 free roll in 3 s (band [8.861, 13.292]) | 60/4 | 11.088336, pass; CI pending | 11.088243, pass | 10.41 (G:84) |
| W2 launch speed error (bound 0.08) | 60/4 | 0.031502813, pass; CI pending | 0.032010615, pass | 0.028 (G:85) |
| W2 steady pitch (4x4 band [0.2172, 0.7172]) | 60/4 | 0.68435866, pass; CI pending | 0.6763707, pass | main states none |
| W2 spin error vs road (bound 0.03) | 240 Hz | 0.018205047, pass; CI pending | 0.01816082, pass | main states none |
| W2 spin ahead of the road | 60 Hz | 0.18354023, recorded; CI pending | 0.18357146, recorded | 0.091 (G:85) |
| W2 spin clamp control, share of the clamp | 60/4 | 0.9587247, recorded; CI pending | 0.9587331, recorded | main states none |
| W2 drift, heading degrees / lateral m (bounds 0.5 / 1) | shipped | 0.26531023 / 0.26998574, pass (step_rate_test); CI pending | none: not run at shipped | 0.223 / 0.214 (G:92) |
| W2 drift | 60/4 | 5.8360167 / 6.218709, recorded (step_rate_test); CI pending | 0.0037518106 / 0.015659753, pass | 4.90 / 5.28 (G:92) |
| W2 drift | 120/4 | 2.9977798 / 3.285724, recorded (step_rate_test); CI pending | none: not run at 120/4 | main states none (G:92 gives 1/240, 1/960, 1/1920 s, not 1/480 s) |
| W2 drift, heading only | 240/4 | 1.1640854 / 1.0619969, recorded (step_rate_test); CI pending | none: not run at 240/4 | 0.96 degrees (G:92, 1/960 s; G:113, 4 sub-steps) |
| W2 drift, centred control | 60/4 | 0.006323765 / 0.017183907, recorded; CI pending | none: no box car run | 0.008 / 0.02 (G:92; G:132, 60/4) |
| W2 drift, centred control | shipped | 0.009070171 / 0.0065337173, recorded; CI pending | none: no box car run | main states none (G:92 states one rate) |
| W2 traction share of mu g (band [0.9, 1.02]) | 60/4 | 0.99346274, pass; CI pending | 0.99204206, pass | 0.994 (G:85) |
| W2 traction pitch (bound 6) | 60/4 | 2.6919942, pass; CI pending | 2.6480684, pass | main states none |
| W2 traction share | 60 Hz in 1 sub-step | 7.778e-05, recorded; CI pending | none: not run at 60 Hz in 1 | main states none |
| W2 traction share, pitch | 60 Hz in 8 sub-steps | 0.99793017, 2.0860329, recorded; CI pending | none: not run at 60 Hz in 8 | main states none |
| W2.5 hub furthest below its place at rest, coasting (bound 0.01) | shipped | 0.0062702894, pass (step_rate_test); CI pending | none: no box car run | 0.0055 (G:101; the game's step) |
| W2.5 | 60/4 | 0.065930784, measured only (step_rate_test); CI pending | none: no box car run | 0.107 (G:101, G:125) |
| W2.5 | 120/4 | 0.016002238, recorded (step_rate_test); CI pending | none: no box car run | main states none (G:125 gives 0.019 m at 120 Hz, its sub-steps not stated) |
| W2.5 | 240/4 | 0.0067351162, recorded (step_rate_test); CI pending | none: no box car run | main states none (G:125 gives 0.0075 m at 240 Hz, its sub-steps not stated) |

#### T2b

4x4 figures: `DARG_REQUIRE_VEHICLE_SOURCES=1 mise run test -- -v`, /scratch/agent1/darg/U-IK67D4DVUIO4LGVW/after.txt (local). CI verdict on every row: pending, no CI run of this branch yet. Box car: baseline.txt in the same folder, lines 6480-6551. Goose: `af26120^:.work/slice/U-G5LR22KCG5ZHPFIS-drivable-4x4/STATE.md` (the Goose S4 Evidence), line 86 for W3.1 to W3.4 at 60/4 (its "4x4 / box car" pairs), lines 93 and 94 for W3.2's added gates.

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|
| W3.1 stop as a share of v^2/2 mu g, dive | 60/4 | 0.99657, dive -1.208 deg (pass; CI pending) | 0.9966, dive -1.196 deg | 0.997, dive -1.21 deg (line 86) |
| W3.2 deceleration against predicted | 60/4 | 5.4214 against 5.3634 (pass; CI pending) | 5.4490 against 5.3634 | 5.52 against 5.48 (line 86) |
| W3.2 rear and front spin lag at the pedal, ordinary run | 60/4 | rear 1.0009 (the locked RL), front 0.1362 (measured only, as the box car's; CI pending) | rear 0.2318, front 0.1223 | main states none |
| W3.2 rear spin lag and front spin error, ordinary fine run | 240/4 | rear lag 1.0000 (the locked RL), front error 0.0132 against 0.03 (pass; CI pending) | rear lag 0.1037, front error 0.0122 | main states none |
| W3.2 added: 0.8 pedal, each wheel's lag, bound 0.2 | 60/4 | FL 0.1037, FR 0.0934, RL 0.1321, RR 0.1183 (pass; CI pending) | none: no box car run | fronts 0.087, rears 0.115 (line 93, pass) |
| W3.2 added: 0.8 pedal, each wheel's lag, bound 0.1 | shipped | FL 0.0074, FR 0.0070, RL 0.0119, RR 0.0132 (pass; CI pending) | none: no box car run | fronts 0.0056, rears 0.011 (line 93, pass) |
| W3.2 added: full pedal, least signed spin ratio, lighter rear in [-0.05, 0.05], others in [0.75, 1.1] | 60/4 | FL 0.8638, FR 0.8865, RL -0.00089, RR 0.7998 (pass; CI pending) | none: no box car run | FL 0.885, FR 0.903, RL -0.0007, RR 0.807 (line 94) |
| W3.2 added: full pedal, same | shipped | FL 0.9903, FR 0.9940, RL -0.0000015, RR 0.9492 (pass; CI pending) | none: no box car run | FL 0.992, FR 0.995, RL -0.000005, RR 0.925 (line 94) |
| W3.2 added: window count 133 per wheel | 60/4 | 133 on every wheel (pass; CI pending) | none: no box car run | main states none |
| W3.2 added: window count 529 per wheel | shipped | 529 on every wheel (pass; CI pending) | none: no box car run | main states none |
| W3.3 deceleration against predicted | 60/4 | 3.0836 against 3.1424 (pass; CI pending), heading swing 1.19 deg | 3.0866 against 3.1466, heading 0.298 deg | 3.15 (line 86) |
| W3.4 patch deceleration, then after the patch | 60/4 | 3.0049 on the patch against 0.31 g, 5.3623 after (pass; CI pending) | 3.0047 on the patch, 5.4422 after | 3.11 on the patch, 5.51 after (line 86) |

#### T3

4x4 figures: `DARG_REQUIRE_VEHICLE_SOURCES=1 mise run test -- -v` at task/w-bump-landing-4x4 (7f113b63; since then only labels naming the 60/4 run were reworded, no figure or line moved), /scratch/agent1/darg/U-SPFHEO3CQLWDTCJF/after1.txt, cited as A:line. Box car: the P5 baseline, B:line (baseline.txt, same folder). CI verdict on every 4x4 cell: pending, the lead's push (CI prints no passing figure, P6). Goose: G1 = D-2DG5BJ2GEKOAFV5T line 20 and 26-27, G2 = `af26120^:.work/slice/U-G5LR22KCG5ZHPFIS-drivable-4x4/STATE.md` lines 88-96, both read from the Goose checkout's main; the Goose 4x4 carried rolling resistance 0.015, this 4x4 has 0 (the box car's), so Goose's speed figures are not like for like.

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|
| W6 run 1 (0.10 m at 3 m/s): hub rise most / least, travel, pitch, settle, 1.01 | 60/4 | every W bound passes: hub rise 0.10337 / 0.10214 m, pitch 2.85 deg, speed after over before 0.5576 (A:293-312) | hub rise 0.103375 m, pitch 2.847 deg, speed after over before 0.55686 (B:6614-6625) | main states none |
| W6 run 1: tub's least clearance over the ridge (CLEARANCE_LEAST 0.10 m) | 60/4 | 0.11573 m, pass; the per-box reading (A:301) | 0.16143742 m, the same reading (B:6622) | main states none |
| W6 run 1: largest lean (30 deg, added) | 60/4 | 2.85 deg, pass (A:311) | none: no box car run | main states none |
| W6 run 1: structure (meets the ridge, finite, no wheel touches the chassis, hubs back on their lines, rear tyres clear, flat coast matches) | shipped 240/8 | passes; hub rise 0.10247 m, pitch 2.87 deg, lean 2.87 deg, clearance 0.1115 m recorded (A:320-345) | none: not run at shipped | main states none for the structure; lean 2.70 deg (G2:95) |
| W6.1 speed when both rear tyres clear the ridge over the matched flat coast, in [0.6, 1.0] (added) | 60/4 | 0.55587, FAIL: local miss, CI pending (P9, Q-O1); both existence checks hold (A:313-314) | none: no box car run | main states none like for like (rolling resistance differs; see the context below) |
| W6.1 the same ratio | shipped 240/8 | 0.58354, recorded (A:344) | none: no box car run | main states none like for like (see the context below) |
| W6 0.20 m ridge at 6 m/s: largest lean (30 deg, added) | 60/4 | 4.46 deg, pass; the stroke's end is not reached, -0.0207 m (recorded); speed lost 6.84 m/s (A:348-358) | none: no box car run | main states none |
| W6 run 2 (0.20 m at 15 m/s): the stroke's end, W's 30 mm give | 60/4 | +0.0317342 m past it, the tracked exception pinned in (30, 35] mm; lean 17.19 deg recorded (B:462,469; the pin B:719) | +0.0150568 m, lean 15.88 deg (B:6557,6564) | W6 lean 38.7 deg at 15 m/s at 60 Hz, measured (G2:95) |
| W6 run 2 | shipped 240/8 | -0.0359678 m past it (within W's give), lean 10.86 deg, structure judged (B:411,418) | none: not run at shipped | 8.81 deg lean at the game's step (G2:95) |
| W6.3 crossed ground (0.06 m): the least share of static load, at least 0.10 | 60/1 reference (the contact loads); the crossing's check at 60/4 | 0.11014 (wheel rear left, 5.58 s), pass; static_load from `car::corner` asserted to 1.1e-4 against golden (A:401) | 0.13642877 (B:6594) | main states none |
| W6.3 tilt under 6 deg (judged inclusive at 6 deg, W's `within`) | 60/4 | 1.7402 deg, pass (A:402); the one-sub-step (60/1) reference run reads 1.8248 deg (A:391) | 1.7279 deg (B:6600) | main states none |
| W6.3 the 0.15 m run, recorded | 60/1 and 60/4 | at 60/1: least share 0.3135, speed at the end 0.209 m/s, 9.54 m; at 60/4: tilt 4.18 deg (A:367-379) | 0.28348285 least share (B:6575) | main states none |
| W8 landing from 0.1 m and 0.5 m: every bound at 2 and 4 sub-steps, 8 control but sink | 60 Hz | every bound passes; tub clearance 0.1726 / 0.1154 m, sink 0.0021 / 0.0040 m at 4 sub-steps (A:424,423,459,458) | tub 0.3001 / 0.2429 m, sink 0.0021 / 0.0039 m (B:6711,6710,6746,6745) | main states none |
| W8 landing from 0.1 m and 0.5 m: the step-rate's own gates, sink under 0.05 m | shipped 240/8 | sink 0.0020449 / 0.0037410 m, tub 0.1697 / 0.1117 m, pass (B:430,441,431,442; this task changes nothing in them, they run in holds_every_gate) | none: not run at shipped | main states none |
| W8 landing from 2.0 m: 2 and 4 sub-steps | 60 Hz | every bound passes; sink 0.0235 m at 2, 0.0075 m at 4 sub-steps (A:490) | sink 0.00727 m at 4 (B:6777) | 0.0073 m (G2:90) |
| W8 landing from 2.0 m: 8 sub-steps control, chassis speed at the end (at most 0.02 m/s) | 60 Hz | 0.058886 m/s, FAIL: local miss, CI pending (P9, Q-O2); sink 0.079 m recorded (A:494,498); a 12 s diagnostic at 8 sub-steps reads 0.058 to 0.0616 m/s, at 4 sub-steps 0.0 | 0.0 (B:6781), sink 0.0790 m (B:6785) | main states none |
| W8 landing from 2.0 m, constraint hertz 30, 60, 120, recorded | 60 Hz, 4 sub-steps | sink 0.0075025 m and tub 0.0082 m at all three; the peak off-line distance 0.00016746 m at 30 and 0.00014359 m at 60 and at 120 (A:509,517,525 and the lines after each) | sink 0.0072702 m and tub 0.1358 m at all three (B:6791-6808) | main states none |
| W8 landing from 2.0 m: the step-rate's own gates, sink under 0.05 m | shipped 240/8 | speed 0.0, sink 0.00693 m, pass (B:448,452; this task changes nothing in it, it runs in holds_every_gate) | none: not run at shipped | 0.0077 m (G2:90) |

Context, not comparison cells (a different quantity, height, rate or rolling resistance from the 4x4 row above, so it is kept out of them): the Goose 4x4's W6.1 speed ratio, at rolling resistance 0.015, was 0.692 at 60 Hz and 0.700 at the game's step (G2:96), and G1:20 gives its end-of-run share 0.42 / 0.43; its W6.1 tub clearance 0.172 m was read over all 742 chassis boxes above the ground (G2:88); its W6 lean at the game's step was 2.70 deg for the small ridge, 9.80 deg at 6 m/s and 8.81 deg at 15 m/s, gated at 60 Hz for the small ridge and 6 m/s (G1:26, G2:95); its W6.3 lightest wheel was 0.119 at 60 Hz and 0.100 at the game's step, at 0.08 m (G2:88); its W8 sink at 2 m was 0.0073 m at 60 Hz and 0.0077 m at the game's step (G2:90); and at 2.0 m and 8 sub-steps at 60 Hz its tyre sank 7.9 cm (landing_fixture header).

#### T4

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|

#### T5a

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|

#### T5b

Figures from `DARG_REQUIRE_VEHICLE_SOURCES=1 mise run test -- -v` (/scratch/agent1/darg/U-YHAKN2YM3NW57ZZF/after.txt), the box car's from the baseline taken before the change (baseline.txt). CI: pending for every 4x4 cell, the branch is not pushed; local figures only. W9 cells read speed m/s / spin rad/s / lower-stop travel m / upper-stop travel m / pitch deg / roll deg / ride-height difference from the 240/4 reference m / throttle share of a t; the first six and the share at 60 Hz and finer are judged, the ride difference where its bound is over 0, the rest recorded. Goose 4x4 source `af26120^:.work/slice/U-G5LR22KCG5ZHPFIS-drivable-4x4/STATE.md` (60/4 unless said).

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|
| W9 cell | 15 Hz, 1 sub-step | 7.73 / 0.278 / -0.0922 / 0.0135 / 0.066 / 0.462 / 0.192 / 0.767 (all judged bounds pass, the upper stop included; CI: pending) | 11.68 / 0.526 / 0.0724 / 0.1347 / 0.264 / 0.439 / 0.273 / 1.293 (upper stop past 0.1: its expected failure) | main states none |
| W9 cell | 15 Hz, 4 sub-steps | 7.19 / 0.506 / -0.1445 / -0.1048 / 0.0083 / 0.0341 / 0.0164 / 0.763 (pass; CI: pending) | 9.99 / 0.763 / -0.1480 / -0.0066 / 0.0086 / 0.0544 / 0.0164 / 1.094 | main states none |
| W9 cell | 15 Hz, 8 sub-steps | 9.79 / 0.769 / -0.1440 / -0.1040 / 0.0020 / 0.0167 / 0.0032 / 1.069 (pass; CI: pending) | 9.86 / 0.779 / -0.1440 / -0.1037 / 0.0016 / 0.0071 / 0.0032 / 1.076 | main states none |
| W9 cell | 30 Hz, 1 sub-step | 9.99 / 1.285 / -0.1198 / -0.0507 / 0.0315 / 0.0652 / 0.0695 / 1.097 (pass; CI: pending) | 9.99 / 1.402 / -0.1170 / -0.0207 / 0.0317 / 0.106 / 0.0695 / 1.097 | main states none |
| W9 cell | 30 Hz, 4 sub-steps | 9.31 / 0.751 / -0.1460 / -0.1262 / 0.0020 / 0.0121 / 0.0032 / 1.025 (pass; CI: pending) | 9.31 / 0.745 / -0.1460 / -0.1267 / 0.0024 / 0.0013 / 0.0032 / 1.025 | main states none |
| W9 cell | 30 Hz, 8 sub-steps | 9.22 / 0.760 / -0.1458 / -0.1430 / 0.00047 / 0.0031 / 1.3e-5 / 1.017 (pass; CI: pending) | 9.22 / 0.759 / -0.1458 / -0.1429 / 0.00051 / 5.0e-6 / 1.3e-5 / 1.017 | main states none |
| W9 cell | 60 Hz, 1 sub-step | 9.26 / 0.859 / -0.1457 / -0.1209 / 0.0081 / 0.0262 / 0.0163 / 1.0225 (pass; CI: pending) | 9.26 / 0.843 / -0.1455 / -0.1229 / 0.0084 / 0.0163 / 0.0163 / 1.0225 | share 1.004 to 1.022 over its cells to 1/60 s (:97); other figures: main states none |
| W9 cell | 60 Hz, 4 sub-steps | 9.08 / 0.755 / -0.1471 / -0.1478 / 0.00051 / 0.0029 / 1.3e-5 / 1.0045 (pass; CI: pending) | 9.08 / 0.754 / -0.1471 / -0.1492 / 0.00048 / 0.00024 / 1.3e-5 / 1.0044 | share 1.004 to 1.022 over its cells to 1/60 s (:97); other figures: main states none |
| W9 cell | 60 Hz, 8 sub-steps | 9.08 / 0.774 / -0.1468 / -0.1521 / 0.00051 / 0.0027 / 6.0e-8 / 1.0048 (pass; CI: pending) | 9.08 / 0.773 / -0.1468 / -0.1521 / 0.00053 / 0.00013 / 1.2e-7 / 1.0048 | share 1.004 to 1.022 over its cells to 1/60 s (:97); other figures: main states none |
| W9 cell | 120 Hz, 1 sub-step | 9.08 / 0.873 / -0.1478 / -0.1512 / 0.0029 / 0.0106 / 0.0032 / 1.0054 (pass; CI: pending) | 9.08 / 0.873 / -0.1478 / -0.1537 / 0.0021 / 0.00093 / 0.0032 / 1.0054 | main states none |
| W9 cell | 120 Hz, 4 sub-steps | 9.03 / 0.791 / -0.1468 / -0.1522 / 0.00052 / 0.0027 / 1.4e-6 / 1.0023 (pass; CI: pending) | 9.03 / 0.788 / -0.1469 / -0.1522 / 0.00052 / 2.5e-5 / 1.3e-6 / 1.0024 | main states none |
| W9 cell | 120 Hz, 8 sub-steps | 9.03 / 0.800 / -0.1461 / -0.1508 / 0.00043 / 0.0030 / 7.2e-7 / 1.0018 (pass; CI: pending) | 9.03 / 0.795 / -0.1462 / -0.1508 / 0.00054 / 0.00017 / 7.2e-7 / 1.0018 | main states none |
| W9 cell | 240 Hz, 1 sub-step | 9.04 / 0.871 / -0.1465 / -0.1531 / 0.00055 / 0.0027 / 1.3e-5 / 1.0014 (pass; CI: pending) | 9.04 / 0.870 / -0.1465 / -0.1520 / 0.00045 / 0.00046 / 1.3e-5 / 1.0014 | main states none |
| W9 cell | 240 Hz, 4 sub-steps (the reference) | 9.03 / 0.841 / -0.1458 / -0.1503 / 0.00058 / 0.0027 / 0 / 1.0016 (pass; CI: pending) | 9.03 / 0.836 / -0.1458 / -0.1503 / 0.00053 / 3.2e-5 / 0 / 1.0016 | main states none |
| W9 cell | 240 Hz, 8 sub-steps (shipped) | 9.03 / 0.848 / -0.1457 / -0.1499 / 0.00052 / 0.0029 / 1.8e-7 / 1.0016 (pass; CI: pending) | 9.03 / 0.850 / -0.1457 / -0.1499 / 0.00053 / 9.5e-5 / 2.4e-7 / 1.0016 | main states none |
| W9 fine cell | 1000 Hz, 1 sub-step | 9.03 / 0.870 / -0.1458 / -0.1509 / 0.00064 / 0.0030 / 4.2e-7 / 1.0015; speed at rest after 2 s 0.0 (bound 0.005) (pass; CI: pending) | 9.03 / 0.869 / -0.1458 / -0.1509 / 0.00057 / 5.6e-5 / 4.2e-7 / 1.0015; speed at rest 0.0 | main states none |
| W9 repeats | 60 Hz, 4 sub-steps | the same drive twice, and with 4 workers, agrees in every component to the bit; +0 and -0 differ (pass; CI: pending) | the same (pass) | main states none |
| W9 workers | 60 Hz, 4 sub-steps | touching contacts after a second 2406 (one worker) / 2406 (four), bound 800; 180 splittable steps, all 180 with more tasks with four; same bits; the cars stood 0.0 m from the placement offset before the first step (bound 1e-5) (pass; CI: pending) | 2406 / 2406; 180 / 180; same bits; none: no box car run of the placement check (new) | main states none |
| W10.1 sphere | 60 Hz, 4 sub-steps | start speed 14.984 (0.99894 of 15, bound 0.97 to 1.03); loss 9.5e-6 (bound 0.03); vertical rms 0.0111 m/s2 (bound 0.5); cold launch rms 0.562 (pass; CI: pending) | 14.984 (0.99893); loss 4.4e-6; rms 0.0119; cold launch 0.551 | main states none |
| W10.1 prisms (recorded) | 60 Hz, 4 sub-steps | 32 sides loss 0.743, rms 2.78; 16 sides loss 0.995, rms 3.09 (recorded; CI: pending) | 32 sides loss 0.736, rms 2.88; 16 sides loss 1.009, rms 3.03 | main states none |
| W10.1 standstill steering (recorded) | 60 Hz, 4 sub-steps | left front angle / heading / drift, sphere -25.22 deg / -0.0099 deg / 0.0059 m; 32 sides -21.00 / 0.0239 / 0.0363; 16 sides -21.12 / 0.2348 / 0.0694 (recorded; CI: pending) | sphere -25.22 / -0.0091 / 0.0012; 32 sides -20.91 / 0.0297 / 0.0365; 16 sides -20.99 / 0.2494 / 0.0699 | main states none |
| W10.2 | 60 Hz, 4 sub-steps, production tyre | deceleration 0.146645 m/s2 against r g = 0.14715, share 0.99657 (bound 0.7 to 1.3) (pass; CI: pending) | 0.146681 against 0.14715, share 0.99681 (r 0.015 set by the caller) | main states none (`:90` states a W10.2 32-gon figure, 3.57 degrees, a different quantity) |
| W10 coast | 60 Hz, 4 sub-steps, production tyre | the deceleration rolling resistance adds 0.014944 g against r = 0.015 (bound 0.0105 to 0.0195): 0.015485 with, 0.000541 without (pass; CI: pending) | 0.014941 g: 0.015483 with, 0.000542 without | main states none |
| W12 toward +x | 60 Hz, 4 sub-steps | theory 49.779 deg; tips at 44.6875 deg (0.8977 of theory, band 39.323 to 50.279), over toward +x (roll -103.1); stable at 30 deg: lean 2.35 deg, drift 0.0110 m (pass; CI: pending) | 49.211 deg; tips at 44.0625 (0.8954, band 38.869 to 49.711); roll -69.5; lean 2.28, drift 0.0116 | main states none |
| W12 toward -x | 60 Hz, 4 sub-steps | theory 48.022 deg; tips at 43.4375 deg (0.9045 of theory, band 37.918 to 48.522), over toward -x (roll +159.8); stable at 30 deg: lean 2.36 deg, drift 0.0128 m (pass; CI: pending) | 49.211 deg; tips at 44.0625 (0.8954, band 38.869 to 49.711); roll +70.4; lean 2.28, drift 0.0116 | first angle 0.937 of theory (:90); Goose raises the left side and tips about the right wheels, and reports the first angle at which it tips, not a bisected threshold |


## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
Durable records promoted from these keep the why and resolving refs (path#symbol) only; figures stay in tests and Evidence.
- [ ] decision: road wheels are derived from the typed vehicle by fitting, axle and side, joined to their bodies by fitting id; no mapping document (lead's call)
- [ ] decision: the chassis keeps skelly's frame; the hub's rest is its site, so the car stands at the placement offset, apart from the spring's static sag; springs sized by skelly's static load shares (lead's call)
- [ ] decision: the game's step rate and sub-steps as step-rate confirms them against its five gates (baseline 240 Hz in 8, lead's call); refs content/tuning.json, content/world_settings.json
- [ ] decision: the stepper's catch-up budget is 8/60 s, not a step count, so a faster rate does not shrink it; refs src/sim/stepper.pmr
- [ ] decision: a step's 95th-percentile cost is under 1 ms in release on the fixed runup workload, a new pomar budget (24 % of a core at 240 Hz), not inherited from the Goose line
- [ ] decision: (Q3, owner chose (a); Q6 (a) keeps the Goose chase camera) S4's drivetrain is the engine curve through an automatic gearbox in high range, reverse on the brake below a set speed, the fixture's constant drive kept apart
- [ ] decision: rolling resistance belongs to the tyre; surfaces stay at 0, answering S3's open point; W's theory runs with it at 0
- [ ] decision: a tuning reload and a placement are separate requests; a launch (start, `-start`, restart) gives a fly-by start its authored speed, a recovery (reset) is at rest and never replays it (a departure from the Goose line, which ignored start speeds)
- [ ] decision: a step rate ships only if it passes every step-rate gate; else the owner decides the trade-off
- [ ] decision: a tuning override is a partial document over the named content documents, merged by member and by id, refusing what the base lacks, then read by each document's own loader
- [ ] decision: the course's materials are the one source of surface grip; content/materials.json keeps the tyre (with S3)
- [ ] decision: (Q7, owner chose (a)) R reloads the tuning and then recovers at rest, as D-DZYKDUKDU4SMWJHG says; the restart command reloads and launches; no third key
- [ ] decision: supersede D-447YERD6PZCFC5AJ: the chase camera follows the chassis from its own content document
- [ ] decision: the render contract gains a screen-space text layer; the font is licensed content (lead's call)
- [ ] decision: S1's stand-in retires; the playable launch opens in Chase; the orbit view turns about the driven car, with no separate inspection mode (Q8, owner chose (a)); the first drive opens at s5a_standing_runup (Q9)
- [ ] decision: (Q10, owner chose (a)) the Goose rulings carry as gates unless they conflict with a pomar decision or this line measures materially differently; W7's patch moves to 0.35 only on DESIGN §4's measured rule
- [ ] decision: (owner, pomar-s2-showcase) S2's orbit view keeps the release's showcase; S4 draws exactly the parts it simulates, the spare included
- [ ] backlog: S5a input on this line too: the Goose owner's first-drive notes (gearing, coasting drag, understeer; af26120^ STATE) and the off-centre drift question (B-5OBP6ABKE24XUF6S on main)
- [ ] backlog: S5 candidates with evidence, not commitments: gear holding in the air (B-DTCOKS3Q6YYFOX7M on main), axle beams on crossed ground (B-6HQ4DFTH67RYX6NT on main)
- [ ] backlog: S2's "load content/vehicle_tuning.json in Content.load" and "measure the 742 boxes" close in rig and step-rate
- [ ] backlog: W's "the handbrake has no device binding yet" closes in input; B-ATUWHLHXZDVQNXX2 closes with the owner's drive
- [ ] learning: (to confirm in step-rate) W's corner rig measured height variation per step, not absolute sink, so it cannot speak for the road drop the Goose line measured on the 4x4 (D-WLIIH7NBQGAYV46D on main)
- [ ] process: a slice that ran on another line after its milestone retired its units needs a carry entry when the line's slice opens, not at its design review
- [ ] process: two task PRs green apart broke pomar together (#48's tests named a fixture call #49 renamed); before merging the second of two open PRs, merge pomar into it and let its CI run again

## Log
- 2026-12-16 initialized
- 2026-12-16 design and plan written from wave A's PRs and the Goose line's S4; ten questions for the owner
- 2026-12-16 design review (astra, not ready, 12 findings) answered: lead settled Q1, Q2, Q4, Q5; per-scenario gate table; step-rate acceptance and S3 migration; one surface source; reload against D-DZYKDUKDU4SMWJHG; golden shares; placement apart from recovery; release path; Chase by default; ownership of shared boundaries; S5 kept out; Goose citations verified and carried in the milestone PLAN
- 2026-12-16 re-review 2 (astra, not ready, 9 findings) answered: anchor below the site by the 62.1 mm sag, W1.1's lean bound; the gate table splits kept from Q10(a) assertions with rates and controls, W11.3 at production rolling resistance; reload apart from placement, restart launches; step-rate ships only a passing candidate, after #28, with an 8/60 s catch-up and a labelled 1 ms budget; W7 read on the matched unswitched control; W10's runs named
- 2026-12-16 re-review 3 (astra, not ready, 6 findings; the lead corrected the sheet's Q10(a)) answered: the gate table splits always, replaced and added gates, step-rate's unconditional; W11.3's continuous-off penetration diagnostic; W3.2's exact spin ratios; the cost workload on a fixed runup route at 15 m/s; W6.3's tilt and W11.2's control restored
- 2026-12-16 2026-12-16 owner answered Q3, Q6 to Q10 (each (a)) and accepted S2's showcase (S4 draws the parts it simulates, spare included); held on the owner's pause of new starts
- 2026-12-16 phase initialize → execute
- 2026-12-16 owner resumed new starts; tasks rig (U-RD5ITCW2WHZKO72U), input (U-BEUYFN5P5LVGUY4I) and override-merge (U-APP5JNLMI562SW3J) opened
- 2026-12-16 task render-text (U-GKLAA42MRME5B7FG) opened; override-merge in astra review (PR #38)
- 2026-12-16 task chase-camera (U-YJMUJMVZ5JGIUHVI) opened on input's branch; input in astra review (PR #39)
- 2026-12-16 task drivetrain (U-ME6ZFMDVL2VRX2HA) opened beside rig; render-text in astra review (PR #40), input in re-review (PR #39)
- 2026-12-17 2026-12-17 waves 0-2 merged but w-on-4x4 (rig #44, drivetrain #48, showroom #49, step-rate #58, game-drive #64, tuning-integration #72, overlay #78); w-on-4x4 being planned (survey of DESIGN §4's rows, split into tasks, astra review before coding); drive-and-feel after it
- 2026-12-17 w-on-4x4 plan reviewed by astra over six rounds (physics and figures independently confirmed); kept as W-ON-4X4.md; T1 w-harness-4x4 (U-W72PVN36ZDH43HSD) started
