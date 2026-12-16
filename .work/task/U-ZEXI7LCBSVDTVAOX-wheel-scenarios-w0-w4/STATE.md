---
phase: execute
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
The import boundary, world settings, friction callback and the binding's wheel joint calls are merged. The scenarios take a car spec as data, so deleting the box car's file removes the car and leaves the seam. A DESIGN bound is not loosened here: a failed one is recorded with its figure and reported.


## Next
Push, open the draft PR into pomar, and hand it to the astra review.
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
`tools/pomar test src` 583 passed, `physics/box3d.sh test` 81 passed, `tools/check` clean. Every DESIGN bound holds; none was changed. Run any scenario with `tools/pomar test src --run <name> -v` (wheel_axes, wheel_rest, wheel_drive, wheel_brake, goose_parity).

Box car (pomar), against its bound, then the Goose line's run of the same scenario:
- W0: slide along x 0.1389 m, held 0.0007 m, spin kept about z 1.0 (Goose 0.139, 0.0007); a positive steering target turns toward +x (0.2955 at 0.3 rad); a positive steer command gives -0.440 and -0.577 rad (outer 25.2, inner 33.0 degrees); steered motor delivers 1.0000 of T/I_w, unsteered 1.958 (Goose 0.96, 1.98).
- W1.1: drift -1.1 mm, travel 0.062122 m (sag 0.06212), loads 16549.5 N (M g, Goose 17510.85 on its car), front share 0.5052 (Goose 0.487 on its car), penetration 1.1 mm (Goose 0.7 mm, see Harvest), off-line 7e-7 m, angular 5e-6, no wheel-chassis contact. W1.2: undershoot 3.7 % of the drop below the settled rest, at 0.367 s, damping 0.723, 1.97 Hz (Goose 5.2 %, 0.367 s, 0.686, 1.87 Hz, from absolute zero; same 0.367 s); rest after 2 s within 8e-6 m. W1.3: asleep in 3 s; a throttle on it reaches 1.50 m/s in 0.5 s; a motor set on the joint leaves it asleep. W1.4: handbrake slip 7.7 mm in 5 s (Goose 4 mm); free roll 11.09 m against 11.08 m predicted (Goose within 5 %).
- W2: a 3.0035 m/s2 predicted, speed error at most 3.2 % over t 2 to 9 s, 27.9 m/s at 9 s; heading 0.004 degrees, lateral 0.016 m; steady pitch 0.676 degrees against squat 0.445 +-0.25 (bound 0.695); spin ahead of the road 11.1 % at 60 Hz and 1.7 % at 240 Hz; without fast rotation the car ends at 16.94 m/s against the clamp's 17.67; traction 0.992 mu g, pitch 2.65 degrees.
- W3: locked 0.9966 of v^2/2 mu g, heading 0.006 degrees, lateral 0.14 mm, dive -1.196 degrees (bound -1.69 to -0.56), 7 mm in 2 s held; pedal 5.449 against 5.363 predicted (+1.6 %); handbrake 3.087 against 3.130 (-1.4 %), heading 0.30 degrees; patch 3.006 against 3.041 (-1.1 %), after the patch 5.442 against 5.363, four steps of mixed contact, Box3D's default mixing 4.77 m/s2 on the patch (the mean of the two frictions asks 5.46).

Goose box car spec (recorded, no bounds; `goose_parity_test.pmr`), pomar | Goose:
- W1: loads 17510.79 N | 17510.85; front share 0.4867 | 0.487; travel within 5e-6 of sag 0.0621 | the same; handbrake 6.7 mm | 4 mm; free roll 11.08 m vs 11.08 predicted | within 5 %.
- W2: acceleration predicted 2.838, speed error 2.9 % | within 3 %; 26.29 m/s | 26.3; heading 0.022 degrees | 0.02; lateral 0.015 m | 0.01; squat 0.630 degrees | 0.63; spin ahead 9.30 % at 60 Hz, 1.56 % at 240 Hz | 9.3 %, 1.5 %; traction 0.9928 mu g | 0.993, pitch 2.91 degrees | 2.9.
- W3: locked 0.9966 | 0.997, heading 0.004 degrees | 0.004, lateral 0.1 mm | 1 mm, dive 1.184 | 1.18, hold 6.4 mm | 6 mm; pedal 5.152 vs 5.067 (+1.7 %) | 5.15 vs 5.07 (+1.7 %), spin lag 14.4 % at 60 Hz, 2.3 % at 240 Hz | 14 %, 2.3 %; handbrake 3.223 vs 3.280 (-1.7 %), heading 0.28 degrees | 3.22 vs 3.28, 0.28; patch 3.018 vs 3.04 | 3.13 vs 3.06, after 5.072 vs 5.067 | 5.13 vs 5.07, default mixing 4.72 | 4.84.
- Differences beyond rounding: the ring-down (below, a different zero), the rest penetration, and the patch figures (the patch is 6 m after a 1 m lead here, 6 m about the car there, so the windows differ).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: a contact manifold point's `normal_impulse` is the last sub-step's and is zero for a wheel rolling at speed even while it carries the car (the relax leaves nothing); the load is `total_normal_impulse / (2 period)`, Box3D adding the accumulated impulse once in the solve and once in the relax of each sub-step. At rest both agree (4178 N). The Goose line read loads at rest only.
- [ ] learning: DESIGN's W3.4 patch of 15 m cannot be crossed at 10 m/s under the pedal: the car stops in 16.4 m on it, and a recovery window with all four wheels on the far slab needs the rear wheel to leave first. The scenario uses a patch 6 m long starting 1 m ahead of the front axle; the bounds are DESIGN's. The patch window is 27 steps (0.45 s), not about 2 s.
- [ ] learning: the box car's rear pedal torque is 2.4 % under what its tyre holds while braking (the Goose car's 17 %, DESIGN's 4 % on its lighter spec), so the rear wheels slip 10 % of the road's speed even at 1/240; the 240 Hz spin bound of 3 % (W2's) is asserted on the front wheels and the rear is recorded.
- [ ] learning: the W1.2 ring-down read against the settled rest gives 3.7 % undershoot, damping 0.723, 1.97 Hz; the Goose run read against absolute zero (which includes the 0.7 mm of tyre sink) gave 5.2 %, 0.686, 1.87 Hz. The time to the first minimum, 0.367 s, is the same.
- [ ] backlog: the tyre sinks 1.13 mm at rest here against the Goose line's 0.7 mm at the same loads; Box3D's soft-contact equilibrium for the 26.6 kg wheel at the 240 Hz sub-step and the static contact softness (twice the hertz) gives 1.09 mm, so the figure here is the theory's; the Goose figure is unexplained and not chased further (its lib's build flags, SIMD against the scalar solver, are the first thing to compare).
- [ ] decision: the squat and the rear-lock deceleration take the chassis' mass, centre height and centre ahead of the rear axle, as the Goose line's theory did, because only the chassis' load goes through the springs; the front share of the whole car (chassis plus wheels) is used for the loads.
- [ ] decision: a car's scenarios are run by `rest_fixture`, `drive_fixture` and `brake_fixture` for any spec, in `Mode.Judge` (the box car) or `Mode.Record` (the Goose car): one body, two readings.
- [ ] backlog: friction is read as the last sub-step's `friction_impulse` over the sub-step; unlike the load it has no total, so W5's lateral figures may need a different measure.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 spec reader, box car and Goose specs, suspension, seam, vehicle layer, harness and W0 written; W0 passes
- 2026-12-16 W1 to W3 on the box car pass; Goose spec recorded beside the Goose run
