---
phase: finalize
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - W0 to W4 run as headless pomar tests exactly as W's DESIGN.md states them (joint frames and the warm start; settle, loads, ring-down and sleep; straight acceleration, top speed and traction; braking; the friction rule), on the box car spec through the wheel seam, each pass bound computed from the spec with its reason
  - W1 to W3 run once more on the Goose box car's spec (1785 kg, 35 degree lock, tyre 0.78) as recorded data only, with no pass bounds, their figures set beside the Goose run's in Evidence
  - Every finding is set against the Goose line's run at the same Box3D revision, and each is a Harvest line (learning, decision or backlog)
  - The pull request into pomar is merged after an astra review
---

# task/wheel-scenarios-w0-w4

## Purpose
The wheel joint fixture's first scenarios: they say whether a Box3D wheel joint, driven through one small seam, gives the vehicle the axes, loads, grip and braking the 4x4 needs, before S4 builds on it.

## Scope
In: the spec reader, the box car's spec as one removable file, the suspension derivation, the wheel seam (build, apply, read), the vehicle layer, the scenario harness, and W0 to W4; one run of W1 to W3 on the Goose spec.
Out: W5 to W12; the 4x4's own spec (S4).

## Context & constraints
The import boundary, world settings, friction callback and the binding's wheel joint calls are merged. The scenarios take a car as data (`car::Vehicle`: a spec and its chassis rigid), so deleting the box car's file removes the car and leaves the seam. A DESIGN bound is not loosened here: a failed one is recorded with its figure and reported.

## Next
Astra's second review of the draft PR into pomar. The load estimate disagrees with the car's momentum (Evidence): W5 waits on its cause.
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
`tools/pomar test src` 587 passed, `physics/box3d.sh test` 81 passed, `tools/check` clean. Run any scenario with `tools/pomar test src --run <name> -v` (wheel_axes, wheel_rest, wheel_drive, wheel_brake, wheel_coast, goose_parity). No DESIGN bound was loosened. Figures below are the last full run.

Asserted (a bound the test fails on), box car:
- W0: joint axes on the raw joint; a positive steer command turns both front wheels toward -x, -0.440 and -0.577 rad against the lock's outer and inner (bounds -0.462 to -0.418 and -0.605 to -0.548), the inner turns more; a throttle rolls toward +z and spins all four wheels positive; a steered wheel's motor delivers 1.0000 of T/I_w.
- W1: drift -1.1 mm; the axle furthest from square 5e-6 rad (absolute); the tyre furthest from the ground, hub height less radius, 1.105 mm (bound 5 mm); off-line 7e-7 m; travel 0.0621 m against the sag; loads 16542.8 N against the weight, front share 0.5052; ring-down 1.96 Hz, damping 0.719; the resting car sleeps within 3 s on the shipped sleep setting and a throttle wakes it (1.50 m/s); handbrake slip 7.6 mm in 5 s; free roll 11.09 m against 11.08 predicted.
- W2: speed error at most 3.2 % of a t (bound 8 %), 27.9 m/s at 9 s; heading 0.004 degrees, lateral 0.016 m; steady pitch 0.676 degrees against the whole-car squat bound 0.212 to 0.712 (the upper edge); the vehicle's own commands drive the run, only the traction row overrides the torque; the worst rolling wheel spin error over the whole 9 s of all four wheels at 240 Hz 1.8 % (bound 3 %) from 8324 wheel readings (at least 6912 required: nine tenths of the 8 s after the first second, four wheels at 240 Hz; reached 8.7 s), all of it ahead of the road (behind at most 0.002 %); 18.4 % ahead at 60 Hz, recorded; traction 0.992 mu g, pitch 2.65 degrees.
- W3.1: locked 0.9966 of v^2/2 mu g; no wheel's surface moves more than 0.022 % of the road's speed from 0.3 s until the car has slowed to the 1 m/s below which a wheel is not read against its speed (372 wheel readings; at least 332 required, nine tenths of the 1.5 s the grip's deceleration takes from 0.3 s to 1 m/s); heading 0.006 degrees; dive -1.196 degrees (bound -1.756 to -0.585); 7 mm in 2 s held. W3.2: 5.449 against 5.363 predicted (+1.6 %); front wheels' spin error against v / R 1.2 % at 240 Hz (bound 3 %; 1056 wheel readings, the whole 2.2 s window; at least 950 required), the front lagging the road by up to 12.2 % and leading by 0.4 % at 60 Hz, recorded. W3.3: 3.087 against 3.147 predicted (-1.9 %), the rear surface at most 0.04 % of the road's speed and the front's spin error at most 0.4 % at 240 Hz, all of it ahead of the road (the front never lags); the rear read over 144 wheel readings at 60 Hz (the whole 1.2 s window; at least 129 required), the front over 576 at 240 Hz (the whole 1.2 s; at least 518); heading 0.30 degrees. W3.4: the patch window runs from the first arrival of all four wheels on the patch alone to the first sample that is not, 27 samples, which are 26 elapsed steps or 0.433 s (bound 7 samples, six elapsed steps), the lock read from six elapsed steps in and holding 84 wheel readings (at least 4 required); the whole car's deceleration on it 3.005 against 0.31 g = 3.041 (-1.2 %), wheels locked on it (surface at most 0.008 % of the road's speed); the far slab holds all four wheels alone from the first arrival through the 0.3 s deadline and the half second after; the pedal's deceleration is back by the deadline, 5.442 in the half second after (bound 4.72 to 6.01), the whole car's.
- W10 propagation: rolling resistance applied to the tyre's shape adds 0.0149 g of deceleration against r = 0.015 (bound 0.0105 to 0.0195).
- The spec reader refuses an inertia of 0 about an axis (`chassis.inertia must be from 0.001 to 1000000.0`); building a car with a tub of no thickness is refused by name (`box 0 is not a box Box3D takes`).

Recorded, not asserted:
- The seam's load is an estimate, the mean of the two accumulated running impulses of each sub-step. With warm starting a sub-step's net impulse is the final relaxed running impulse (restitution aside), so the estimate averages the biased iterate after the solve with the relaxed one. Checked on a car whose chassis is raised 0.05 m over hubs that start at ground height and released rolling at 15 m/s for 1.5 s (a chassis release, not a drop of the whole car), against the change of the whole car's vertical momentum with gravity, in windows of 6 steps: it disagrees by a mean 26.0 % of the weight's impulse (worst window 29.8 %; Goose spec 25.1 % and 29.0 %). It is not tuned. A candidate cause, unproven: Box3D turns the contact anchors to find separation within a step but applies the impulse at the fixed anchors, which on a tyre turning 0.67 rad a step moves the anchor off the ground and may remove the relaxed impulse. W5 may not assert dynamic loads until a valid measure exists. At rest the sum of the loads is within 0.05 % of the weight on both specs (bound 2 %), not exact.
- Whole-car theory (M 1687, h 0.641, L 2.54; load transfer M h / L = 425.8 kg per m/s2) now gives the squat band centred on 0.462 degrees and the rear-lock deceleration 3.147 (it was 3.130 with the chassis' mass). The rear brake margin is 4.2 % over the road torque 850 - I_w a / R (the Goose car 19.6 %); the rear wheels' spin lags v / R by at most 23 % at 60 Hz and 10.4 % at 240 Hz (ahead of it by at most 0.2 %), the front by at most 12.2 % and, at 240 Hz in W3.2, an error of 1.2 %.
- Control: under Box3D's default mixing the whole car's deceleration on the patch is 4.759 where the geometric mean asks 5.462; four steps bear on two shapes at once.
- Rest sink: hub height less radius is 1.105 mm (box car) and 1.188 mm (Goose spec) against the Goose run's 0.7 mm, which it measured the same way (transforms, hub height less 0.375). The soft contact's static theory gives 1.09 mm; the Goose figure stays unexplained. Sleep is not it: the Goose run's world had sleep off, the shipped settings here sleep, and with sleep off the Goose spec sinks 1.196 mm against 1.188 mm. Its Box3D build flags are not on the branch (738cfd9): it builds Box3D inside `goose_physics` by CMake (`cmake_target = "goose_physics"`), Release, no SIMD or -march option; its world is step 1/60, 4 sub-steps, contact hertz 30, continuous on, one worker, sleep off (pomar's shipped settings sleep, except in that diagnostic). Not chased further.

Goose box car spec (recorded, no bounds; `goose_parity_test.pmr`), pomar | Goose run:
- W1: loads 17503.3 N | 17510.85; front share 0.4867 | 0.487; sink (hub height less radius) 1.19 mm | 0.7 mm; travel within 5e-6 of sag 0.0621 | the same; ring-down 1.96 Hz, damping 0.718 | 1.87 Hz, 0.686 (a different zero); handbrake 6.6 mm | 4 mm; free roll 11.08 m vs 11.08 predicted | within 5 %.
- W1 across the two specs: the box car and the Goose spec rest within 1 % of their weights (16542.8 and 17503.3 N) with the same travel against sag, the Goose spec's extra 98 kg being the whole difference.
- W2: acceleration predicted 2.838, speed error 2.9 % | within 3 %; 26.29 m/s | 26.3; heading 0.022 degrees | 0.02; lateral 0.015 m | 0.01; squat 0.630 degrees | 0.63; spin ahead of the road at most 18.6 % at 60 Hz, 1.8 % at 240 Hz over the whole run (8304 wheel readings) | 9.3 % and 1.5 % (a shorter window there); traction 0.9928 mu g | 0.993, pitch 2.91 degrees | 2.9.
- W3: locked 0.9966 | 0.997, heading 0.004 degrees | 0.004, lateral 0.1 mm | 1 mm, dive 1.184 | 1.18, hold 6.5 mm | 6 mm; pedal 5.152 vs 5.067 (+1.7 %) | 5.15 vs 5.07, rear margin 19.6 %, front spin error 1.1 % at 240 Hz; handbrake 3.223 vs 3.288 (-2.0 %), heading 0.28 degrees | 3.22 vs 3.28; patch, the whole car's, 3.018 against 0.78 x 0.4 x 9.81 = 3.061 (-1.4 %) | 3.13 vs 3.06, after 5.085 | 5.13, default mixing 4.715 | 4.84.
- Differences beyond rounding: the ring-down zero, the rest sink, the spin windows, the patch figures (6 m after a 1 m lead here, 6 m about the car there).
- Merged as 3ed7de0 (PR #27) after astra review and three re-reviews; CI green; 587 tests

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning (L-AVTHOATPZEICXE2S): a contact manifold point's `normal_impulse` is the last sub-step's and is zero for a wheel rolling at speed even while it carries the car; the seam's load is `total_normal_impulse / (2 period)`, an estimate: with warm starting the applied impulse of a sub-step is the final relaxed running impulse, and the estimate averages the biased iterate with it. Within 0.05 % of the weight at rest and 26 % off the momentum on a rolling car; the moving-anchor reading (contact anchors turned for separation, fixed for the impulse) is a candidate, unproven.
- [x] backlog (B-QOJYAXTBI3VQBXD5): a valid per-sub-step normal-impulse measure (for example the relaxed impulse read after the relax pass) before W5 asserts dynamic loads; the check to meet is `rest_fixture::load_matches_the_momentum`, recorded.
- [x] learning (L-HALIMNB2CP3BVIIF): DESIGN's W3.4 patch of 15 m cannot be crossed at 10 m/s under the pedal: the car stops in 16.4 m on it, and a recovery window with all four wheels on the far slab needs the rear wheel to leave first. The scenario uses a patch 6 m long starting 1 m ahead of the front axle; the bounds are DESIGN's. The patch window is 27 samples, 26 elapsed steps or 0.433 s, not about 2 s, and recovery is judged by the 0.3 s deadline counted from the first exclusive arrival on the far slab, the window contiguous from there, on the whole car's momentum.
- [x] learning (L-VOBQPZVT5VRZAQS3): the box car's rear pedal torque is 4.2 % under what its tyre holds against the road torque it must supply (the Goose car's 19.6 %), so the rear wheels lag the road by 10 % even at 1/240; the 240 Hz spin bound is asserted on the front wheels and the rear is recorded.
- [x] learning (L-AN3256MUYDN3B5H2): the W1.2 ring-down read against the settled rest gives 3.7 % undershoot; the Goose run read against absolute zero gave 5.2 %. The time to the first minimum, 0.367 s, is the same.
- [x] backlog (B-XB6XZPM3RJ3DGBER): the tyre sinks 1.1 mm at rest against the Goose line's 0.7 mm measured the same way; Box3D's soft-contact theory gives 1.09 mm; the Goose figure is unexplained: not sleep (1.196 mm with it off on the Goose spec) and its build flags are not on 738cfd9.
- [x] decision (D-SXW2OFVCDNC5KF5E): the squat and the rear-lock deceleration use the whole car's mass, centre height and wheelbase (M h / L), as DESIGN states, through the theory helpers; the road torque the rear tyre must hold is after the wheel's rotational inertia.
- [x] decision (D-FSCPOYL6I2IUQ7HJ): a car's scenarios are run by `rest_fixture`, `drive_fixture`, `brake_fixture` and `axes_fixture` for any `car::Vehicle`, in `Mode.Judge` (the box car) or `Mode.Record` (the Goose car): one body, two readings. The chassis rigid is built in the removable fixture, not in the shared spec reader.
- [x] backlog (B-QOJYAXTBI3VQBXD5): friction is read as the last sub-step's `friction_impulse` over the sub-step; unlike the load it has no total, so W5's lateral figures may need a different measure.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 spec reader, box car and Goose specs, suspension, seam, vehicle layer, harness and W0 written; W0 passes
- 2026-12-16 W1 to W3 on the box car pass; Goose spec recorded beside the Goose run
- 2026-12-16 astra review: 11 findings fixed (W3 per-wheel spin, W3.4 windows, W2 fine run on vehicle commands, load named an estimate and checked, whole-car theory, signed separation, shipped sleep, removable box car, spec refusals, evidence corrected); the load check disagrees and is recorded
- 2026-12-16 astra re-review 2: W3.4 recovery from the first exclusive arrival, patch window guarded and whole-car deceleration, spin readings counted with signed extrema, load explanation corrected for warm starting, sink compared with sleep off
- 2026-12-16 astra re-review 3: coverage floors derived from step rate, wheel count and the window's moving duration; samples told apart from elapsed steps
- 2026-12-16 merged as 3ed7de0; harvested
- 2026-12-16 phase execute → finalize
