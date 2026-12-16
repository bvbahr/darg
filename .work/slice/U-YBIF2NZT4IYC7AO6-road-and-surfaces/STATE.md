---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - BR
  - claude
created: 2026-12-16
awaiting: owner
success_criteria:
  - S5a has taken each note in hand
  - Acceleration, braking and cornering at road speed (100 km/h) have gates on the 4x4, each derived from skelly's values or a stated physical bound, at the game's step
  - A slip-angle sweep at fixed speeds measures side-slip against lateral acceleration; the decision whether the tyre needs a slip curve is recorded, and lean, grip and slide are progressive by a stated measure
  - Each grip patch's effect on braking and cornering is gated
  - Coasting applies the air drag skelly's values imply, the transfer case's ranges are decided and the gearing makes sense against skelly, and the owner's 80 km/h in 1st is explained
  - The owner's off-centre drift question has an answer with measurements and options, on a dert sheet
  - The owner judges the road feel on a dert sheet, against an identified build and tuning
---

# slice/road-and-surfaces

## Purpose
Make the 4x4 right on paved ground at road speed: acceleration, braking and cornering, progressive lean, grip and slide, and the grip patches; take the owner's first-drive feel notes in hand and answer their off-centre drift question.

## Scope
- **In:**
  - air drag; engine braking;
  - the gearbox mechanism, its state transitions, and the interface S5b builds on (held gear, shift state, inhibit);
  - the reverse latch on planar speed;
  - the coupled driveline (unified signed engine output, separate wheel brakes, typed centre coupling, and per-axle differential: `open` default, `locked` mode), the brake override, the steering aid and the shift interruption, as tuning-switched mechanisms gated in both settings;
  - gates G1–G10 on paved ground and the grip patches;
  - the drift answer and the owner's s5a-feel sheet;
  - B-XOIRITSN4EDKGIRA and B-5OBP6ABKE24XUF6S, both dropped when S5a closes.
- **Out:**
  - S5b, built on the gearbox interface after S5a merges: the in-air shift inhibit (B-DTCOKS3Q6YYFOX7M) and the low-range selector. Slopes and standstill on slopes are also S5b's.
  - Moving contact and drag on a moving deck: S5c.
  - The slip-curve tyre, if the owner defers it (question 4 (a)): a backlog task, and the third success criterion is reworded as PLAN step 9 gives. If the owner keeps it (question 4 (b)), it moves to In as a child task and the slice stays open until it passes.

## Context & constraints
- Box3D's tyre force is its isotropic Coulomb contact friction. Goose exposes no friction callback, so any slip curve comes from game code, through `physics::set_friction` per step.
- Skelly's values are the reference (classic 4x4 at skelly 2fef84e1).
- Gates hold at the game's step (D-2DG5BJ2GEKOAFV5T).

### Origin
Promoted from backlog: B-LPYD3IR6FZRSRQFG S5a input: the owner's first-drive feel notes

### Why
The owner's first drive of the 4x4 (sheet s4-feel), verbatim:

> overall, i feel when playing that the coasting has too low drag and that the car understeers too much on all surfaces
> engine power and gearing is off
> it reaches 80 km/h in 1st gear. I don't think that makes sense

### Done-when
- S5a has taken each note in hand

### Notes
- Gears 2.9 / 1.9 / 1.4 / 1.0 / 0.8, reverse 2.6, final drive 3.5; tyre rolling radius 0.375 m; redline 5200 rpm; rolling resistance 0.015.
- Speed at the redline, v = 5200 rpm / (ratio x 3.5) x 2 pi / 60 x 0.375: 1st 72.4 km/h, 2nd 110.5, 3rd 150.0, 4th 210.0, 5th 262.5, reverse 80.8.
- Skelly has a transfer case with a low range of 2.7213 (the golden's lowRange). darg reads it (vehicle::low_range), and S5b adds its selector.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Held for the owner's four remaining answers (DESIGN, "For the owner", on the s5a-decisions sheet): 1 braking, skelly's 900/850 parity (stops straight in 65.1 m, 0.24°, no lock with coupled front/rear shafts, drag and planned gearbox), the 1000/600 override (70.6 m, 0.19°, front-biased for uncoupled/2WD), or ABS later; 2 character, skelly's curve or a slower car, the shift interruption, and where 1st at 80 km/h was seen; 3 steering, less scrub or unrestricted recovery, aid on keys, both or none; 4 progressive slide, deferred or in S5a's acceptance. The load-split assist has been replaced by the coupled driveline (typed centre coupling + open/locked per-axle differential); the drift comparison goes on the dert sheet as an informational record.
PLAN steps 1–8 can start without the answers; step 9 takes them.

## Evidence
`src/tests/baseline_tests.goose` reproduces the failings the decisions rest on, and runs in `mise run test` (the full suite's test task takes 37–42 s on this host, 85 s on astra's). Game step, ground 0.9:

| Reproduction | Measured |
|---|---|
| full-pedal stop from 100 km/h: 1st first shown at | 87.9 km/h, the slowest wheel's tread then at 0.48 of road speed (no lock yet) |
| handbrake from 100 km/h: 1st first shown at | 98.8 km/h |
| full-pedal stop, 900/850: rest, path, off line, heading at rest | 4.83 s, 67.6 m, 8.1 m, 165° |
| the same: first lock per wheel, with the heading then | RL 0.85 s at 2.4°; FL 1.98 s at 37°; RR 2.73 s at 79°; FR 2.88 s at 88° |
| the same, centre of mass on the midline: rest reached; heading at rest | 155° |
| 9 s from rest at full throttle: heading, x | −0.969°, −2.23 m |
| 9 s from rest, W2.1 `constant_drive`: heading | −0.224° |
| 9 s from rest at throttle 0.3: heading | −0.039° |
| coast at 100 km/h | 0.143 m/s² |
| half lock fed directly, 72 km/h: front slip, radius | 14.7°, 60.3 m |
| right key held through the shipped bindings and `sim::controls`, 72 km/h: front slip, radius | 14.7°, 61.0 m, turning right |

Lock is the tread's speed along the direction of travel under 0.1 of planar speed; rest is planar speed under 0.05 m/s held 0.5 s; slip uses the axle projected into the chassis plane. Once the car has turned, a front wheel's "lock" by that measure is partly the car's own rotation, so the test asserts only the order: a rear wheel first, near straight; the fronts after the car has turned 10° or more.

The other numbers come from throwaway probes, since removed. Game step (240 Hz × 8), ground 0.9 (μ 0.6975 with the tyre's 0.775), the 4x4 fixture.

### Revision measurements (planar speed; rest = planar < 0.05 m/s held 0.5 s)
- **Stops from 100 km/h on dry (provisional, pre-step-4 independent motors; see coupled driveline braking table below for the complete configuration):**

  | Setting | Rest at | Path | Off line | Turn | First lock | 1st shown at |
  |---|---|---|---|---|---|---|
  | 900/850 (skelly) | 4.83 s | 67.7 m | 8.1 m | 165° | 0.85 s, rear-left; all four by 2.9 s | 87.9 km/h |
  | 900/850 (skelly), drag and engine braking | 4.64 s | 63.6 m | | 165° | | |
  | handbrake | 5.99 s | 88.8 m | 10.4 m | 180° | | 98.8 km/h, 0.11 s in |
  | 900/595 | 5.88 s | 81.6 m | 0.10 m | 0.16° | no lock | |
  | 900/595, drag and engine braking | | 75.0 m | | 0.17° | | |
  | 1000/600 | 5.50 s | 76.4 m | 0.09 m | 0.17° | no lock | |
  | 1000/600, drag and engine braking | 5.21 s | 70.6 m | 0.10 m | 0.19° | | |

  - The pedal-only estimate for 1000/600 is 79.1 m.
  - "Drag and engine braking" means added by the probe, the latter in a held 3rd gear stepping down below idle.
- **Stops on other surfaces**, all three balances, with drag and engine braking:
  - Wet 0.55 from 100 km/h: every wheel locks; 87.3 m; heading under 0.05°; 1st shown at 95–97 km/h.
  - Loose 0.4 from 100 km/h: every wheel locks; 117.7 m.
  - Ice 0.12 from 50 km/h: every wheel locks; still sliding at 15 s, 99 m on.
- **Coupled driveline probe (`U-YBIF2NZT4IYC7AO6_diff_probe`)**, game step (240 Hz × 8) and 60 Hz × 4 where noted, uniform dry 0.9 unless stated; built with `mise x -- goose build -o /scratch/agent2/darg/U-YBIF2NZT4IYC7AO6/U-YBIF2NZT4IYC7AO6_diff_probe /scratch/agent2/darg/U-YBIF2NZT4IYC7AO6/probe_src/U-YBIF2NZT4IYC7AO6_diff_probe.goose` and reproduced by `mise x -- /scratch/agent2/darg/U-YBIF2NZT4IYC7AO6/U-YBIF2NZT4IYC7AO6_diff_probe`:

  | Case (240 Hz × 8) | Independent (today) | Open diff + centre coupling | Locked diff + centre coupling |
  |---|---|---|---|
  | 9 s full throttle, hdg / x / max \|yr\| (>1 s) | −0.969°, −2.23 m, 0.0063 rad/s | −0.560°, −1.10 m, 0.0024 rad/s | −0.482°, −0.67 m, 0.0027 rad/s |
  | 9 s throttle 0.3, hdg / x / max \|yr\| (>1 s) | −0.039°, −0.009 m, 0.0004 rad/s | −0.039°, −0.009 m, 0.0004 rad/s | −0.002°, −0.005 m, 0.0006 rad/s |
  | L/R split 0.12 / 0.9 fwd, 0.5 s (on slabs: hdg / x) | +1.67°, +0.04 m | +0.57°, +0.01 m | +6.50°, +0.01 m |
  | L/R split 0.12 / 0.9 rev, 0.5 s (on slabs: hdg / x) | — | −0.21°, +0.005 m | −1.71°, +0.019 m |
  | L/R split 0.12 / 0.9 fwd, 5 s (z / x / v / hdg) | 25.2 m, 8.40 m, 28.9 km/h, +47.2° | 20.1 m, 0.14 m, 24.5 km/h, +0.24° | 18.9 m, 10.66 m, 15.7 km/h, −31.7° (crossed seam) |
  | L/R split 0.0 / 0.9 fwd, 5 s (z / x / v / a_[3,5s]) | 17.9 m, 5.96 m, 16.1 km/h, +0.0001 m/s² | 10.8 m, 0.13 m, 9.30 km/h, −0.0034 m/s² | 18.8 m, 10.10 m, 18.2 km/h, +0.0014 m/s² |
  | L/R split 0.3 / 0.9 fwd, 5 s (z / x / v / hdg) | 37.5 m, 10.31 m, 49.4 km/h, +31.6° | 32.6 m, 0.03 m, 43.4 km/h, −0.28° | 37.6 m, 13.42 m, 36.2 km/h, +175.0° (crossed seam) |
  | L/R split 0.12 / 0.9 rev, 3 s (z / v / hdg) | — | −6.00 m, 12.0 km/h, −0.22° | −14.4 m, 27.9 km/h, −94.7° (crossed seam) |
  | Steady corner R30 at 36 km/h (R / U / ω_in:ω_out F) | 30.27 m, 0.03°, 26.02:27.34 | 30.57 m, 0.08°, 25.97:27.31 | 41.11 m, 1.30°, 26.81:26.81 |
  | Steady corner R30 at 46 km/h (R / U / ω_in:ω_out F) | 31.08 m, 0.16°, 33.30:34.96 | 31.35 m, 0.20°, 33.25:34.92 | 47.25 m, 1.76°, 34.29:34.29 |
  | Limit corner half-lock 72 km/h (R / a_lat / ω_in:ω_out F) | 60.15 m, 6.40 m/s², 53.65:52.63 | 60.04 m, 6.38 m/s², 53.43:52.42 | 62.21 m, 6.16 m/s², 53.14:53.14 |
  | Step cost (2160 steps, warmed up; indicative) | 259.3 μs/step | 255.3 μs/step (~0 %) | 256.8 μs/step (~0 %) |

  - **F/R split grip & unloaded front axle (open diff, measured strictly while axles stay on assigned slabs, seam `z = +0.8 m`, `on_slabs = true`):**

    | Case | Open diff (centre bypass) | Open diff + centre coupling (240 Hz) | Open diff + centre coupling (60 Hz) |
    |---|---|---|---|
    | F/R split 0.12 / 0.9 (~0.88 s, v / rear share / Δω_p) | 8.61 km/h, 50.0 %, 766.6 rad/s | 13.34 km/h, 91.1 %, 6.19 max (0.05 end) | 13.41 km/h, 88.9 %, 25.89 max (0.69 end) |
    | F/R split 0.0 / 0.9 (~0.88 s, v / rear share / Δω_p) | 6.97 km/h, 50.0 %, 988.4 rad/s | 13.31 km/h, 91.5 %, 7.23 max (0.03 end) | 12.21 km/h, 88.5 %, 31.23 max (1.13 end) |
    | Unloaded front axle (0.4 s, v / rear share / Δω_p) | 1.57 km/h, 50.0 %, 448.0 rad/s | 2.40 km/h, 87.3 %, 7.43 max (1.04 end) | — |

  - **Independent impulse, limiter & zero-drive checks:**
    - Zero-gravity free-floating car (open diff, 0.25 s): 240 Hz `J_cmd_fl = 16.864156` vs `L_w_fl = 16.864155 N·m·s` (`err = 1.4e-6`), `|L_fl − L_fr| = 0.0`, `L_ch + L_orb + ∑ L_w = −0.013` on `67.46 N·m·s` (`0.019 %`); 60 Hz `err = 4.3e-6`, `|L_fl − L_fr| = 0.0`, `L_total = −0.012` on `64.03 N·m·s`.
    - Zero-grip split (`0.0/0.9`): with `rr = 0.0`, `J_fl = 836.545` vs `I_w·ω_fl = 836.540 N·m·s` (`residual = 0.005 N·m·s`); with `rr = 0.015`, `J_fl = 945.80` vs `I_w·ω_fl = 836.34 N·m·s`, `v = 9.30 km/h`, `a_[3,5s] = −0.0034 m/s²` (over `[3.0, 5.0] s`).
    - Airborne limiter: forward 1st `max_shaft = 187.78` vs `ω_lim = 187.77 rad/s` (`max_carrier = 53.652` vs `53.650`); reverse `max_shaft = 209.45` vs `ω_lim = 209.44 rad/s` (`max_carrier = 59.842` vs `59.840`). Zero-drive guard (`drive_share = 0`, `final_drive = 0`): `T_shaft = 0.0`, no NaN.
    - Dry → 0.12/0.9 → dry transition (open): recovers from `w_FL = 241.6 / w_FR = 19.0 rad/s` to `41.74 / 41.64 rad/s` (25.6 → 55.3 km/h) with no latch-up.
  - **Lock & centre stress tests (every completed step including the last accounted for):**
    - 240 Hz: split brake `max_dw = (2.02, 1.88, 1.16)`, `e_net = (−16.7, −11.1, −1.36) J`, `max_se ≤ 3.8e-6 J`; airborne pit (`air_steps = 42`, `recovered = true`) `max_dw_f = 5.10`, `e_net = (−119.6, −31.3) J`, `max_se = (1.1e-4, 0.773) J`; contact reversal `max_dw = (3.72, 2.34)`, `e_net = (−101.7, −5.43) J`, `max_se ≤ 7.5e-6 J`; saturation (`300 N·m`, 357 steps) + release `e_net = (−54 325, −3.18) J`, `max_se ≤ 4.2e-6 J`.
    - 60 Hz (`ω_n = 0.40/dt = 3.82 Hz`): split brake `max_dw = (8.83, 6.84, 6.95)`, `e_net = (−384.5, −161.6, −50.0) J`, `max_se ≤ 4.5e-5 J`; airborne pit (`air_steps = 24`, `recovered = true`) `max_dw_f = 11.80`, `e_net = (−577.3, −645.2) J`, `max_se ≤ 1.1e-5 J`; contact reversal `max_dw = (21.25, 9.56)`, `e_net = (−1129, −53.8) J`, `max_se ≤ 4.4e-6 J`; saturation (87 steps) + release `e_net = (−41 995, −128.5) J`, `max_se ≤ 1.3e-6 J`.
  - **Complete-configuration braking comparison (air drag + planned off-throttle gearbox seeded in 3rd + engine braking, dry 0.9 from 100 km/h):**

    | Balance | Rate | Coupled (path / max \|hdg\| / max \|x\| / lock / rest) | Centre bypass (path / max \|hdg\| / max \|x\| / lock / rest) |
    |---|---|---|---|
    | 900/850 (skelly parity) | 240 Hz × 8 | 65.10 m, 0.24°, 0.14 m, no lock, 4.95 s | 63.50 m, 164.7°, 6.62 m, RL @ 0.71 s, 4.63 s |
    | 1000/600 (reference) | 240 Hz × 8 | 70.58 m, 0.19°, 0.11 m, no lock, 5.21 s | 70.58 m, 0.19°, 0.10 m, no lock, 5.21 s |
    | 900/850 (skelly parity) | 60 Hz × 4 | 62.81 m, 22.2°, 3.67 m, no lock, 4.87 s | 63.13 m, 141.0°, 3.28 m, RL @ 0.85 s, 4.68 s |
    | 1000/600 (reference) | 60 Hz × 4 | 67.72 m, 22.4°, 5.03 m, no lock, 5.25 s | 67.51 m, 50.2°, 5.78 m, RL @ 2.90 s, 5.18 s |

  - **Isolated mutations:** open `35/65` split on 0.12/0.9 pulls `+2.22°` at 0.5 s (`+15.4°` at 5 s); `centre_bypass = true` gives `max_prop_err = 448–988 rad/s` and `50.0 %` rear share on F/R slabs, and `164.7°` spin / RL lock @ 0.71 s on 900/850 braking; `lock_bypass = true` gives `max |Δω| = 353.6 rad/s` on split grip and `−0.56° / −1.10 m` on launch.
  - On uniform dry W2.1 `constant_drive` (490 N·m, no wheelspin): −0.223°, −0.21 m (test).
- **Steer sweeps, front slip where lateral acceleration stops rising:** about 2.2° on dry at 36 km/h, 1.7° on wet at 72, 0.9° on ice at 36.
- **Held key for 4 s, then release: today's key against a 3° window** (steady lateral acceleration, then the front slip at its largest, the settling time after release, and the heading overshoot after release):

  | Ground | Speed | Steady lateral accel. | Front slip | Settle | Heading after release |
  |---|---|---|---|---|---|
  | dry | 36 km/h | 6.41 vs 6.59 | 14.0° vs 3.8° | 0.29 vs 0.23 s | |
  | dry | 72 km/h | 6.33 vs 6.37 | 15.2° vs 3.4° | 0.66 vs 0.57 s | 5.5° vs 4.0° |
  | dry | 100 km/h | 6.46 vs 6.28 | 15.0° vs 3.4° | | |
  | wet | 72 km/h | 3.95 vs 3.96 | | 0.48 vs 0.38 s | |
  | ice | 72 km/h | 0.88 vs 0.89 | | | |
  | ice | 100 km/h | 0.89 vs 0.89 | | | |

  - At 100 km/h on dry, lateral acceleration at 1 s is 6.14 vs 7.66 m/s², and peak side-slip 2.7° vs 3.7°.
  - On ice at 100 km/h the radius is 863 m both ways.
  - Dry to ice at 2.5 s, at 72 km/h: peak side-slip 85° vs 36°, heading after release 70° vs 23°. At 36 km/h both spin.
- **Typed data.** brakingNm 70 and manual shiftSimSeconds 0.25 are in the golden (`classic_4x4_golden.json:237–251`). Skelly's automatic shifts in zero time (`vehicleDriveline.ts:626,646`).

### Design measurements (ff4720e; the stop rows were void and are replaced above)

- **Rig.** 1687 kg; wheelbase 2.54 m; centre-of-gravity height 0.648 m; rear share 0.495. Centre x −0.023 m. Corner shares FL 0.244, FR 0.261, RL 0.239, RR 0.256. Frontal area by skelly's rule 2.11 × 1.85 = 3.91 m².
- **Full throttle.**
  - 1st to 72.1 km/h; shifts at 72, 109, 148 and 201 km/h.
  - 0–100 km/h in 6.39 s.
  - Launch wheelspin: wheels at 53 km/h against the car's 34 km/h at 2 s.
  - Heading −0.97° and x −2.23 m at 9 s.
- **Coast from 100 km/h.** 0.143 m/s² (rolling resistance only), in 2nd.
- **Steer sweeps.**
  - Peak lateral acceleration: 0.679 g at 36 km/h, 0.655 g at 72 km/h, 0.678 g at 100 km/h.
  - U at 72 km/h: 0.016° at 0.08 g, 0.08° at 0.34 g, 0.33° at 0.47 g, 1.0° at 0.59 g.
  - At the limit the front slips 3.5–4.2° and the rear 1.65°.
  - Below the limit the slip angle is 0.05° at 0.08 g: an order-of-magnitude stiffness of about 100·Fz per rad, against the 4.17·Fz of skelly's lateral law. This is not a measured derivative.
  - Roll is linear, 0.19° to 3.06°.
- **Constant steer for a 30 m radius, speed ramped.** The radius holds at 30 m up to 0.4 g and reaches 39.9 m at 0.6 g.
- **Understeer candidates at 72 km/h**, peak lateral acceleration:

  | Change | Peak |
  |---|---|
  | base | 0.655 g |
  | centre of mass 0.3 m forward | 0.661 g |
  | centre of mass 0.3 m back | 0.639 g |
  | front tyre +10 % | 0.717 g |
  | contact 60 Hz | 0.662 g |

- **Held key**, radius done against radius asked, then front and rear slip:
  - 72 km/h (half lock): 60.2 m against 9.3 m; front slip −14.6°, rear −1.7°.
  - 100 km/h: 117 m against 11.1 m.
  - 36 km/h: 15.0 m against 7.0 m.
  - 36 km/h on ice: 111 m against 7.0 m.
  - At 0.95 of the peak's steer at 72 km/h: 77 m against 61.5 m.
- **Drift options at 9 s full throttle**, heading and sideways:

  | Option | Heading | x |
  |---|---|---|
  | none | −0.97° | −2.23 m |
  | yaw assist k = 0.5 s | −0.57° | −1.50 m |
  | yaw assist k = 2 s | −0.37° | −0.91 m |
  | yaw assist k = 8 s | −0.26° | −0.48 m |
  | 16 sub-steps | −0.70° | |
  | contact 60 Hz | −1.19° | |
  | centred centre of mass | +0.013° | 0.016 m |
  | drive shares by load | +0.11° | 0.21 m |


- **Slip-curve spike** (friction = μ·clamp(s, 0.05, 1), with s skelly's combined slip; the floor-free min(1, s) is unmeasured):
  - At 72 km/h: the front slip runs 0.3° → 10.3° at 0.66 g; U 0.17° → 1.23°; side-slip −7.8° at the peak.
  - At 100 km/h: peak 0.629 g.
  - 0–100 km/h in 7.19 s, against 6.39 s unscheduled (12.5 % slower).
  - Drift −3.75° (x −6.75 m); with drive shares by load, +0.37°.
  - Full pedal: 103° spin with skelly's brakes, and also with the rear at 0.7.
  - Held key at 72 km/h: side-slip −45°, a spin.
  - At the peak's steer: R 82.9 m against 58.5 m.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the automatic gearbox follows skelly's automatic rule (pullIn with the limiter, the typed automatic margin or, for a manual-typed vehicle, the 5 % bench fallback, hold off throttle), plus two darg choices: an over-rev guard on planar road speed, and an optional shift interruption of the typed manual shift time. It exposes held gear, shift state and an inhibit for S5b.
- [ ] decision: air drag and engine braking follow skelly's rules, with values from the typed vehicle and `vehicle_tuning`'s pinned stand-ins
- [ ] decision: reverse is a latch in the sim, entered under `reverse_below` of planar speed with the brake held and the throttle off, held while they stay so, cleared by release, throttle or reset
- [ ] decision: the coupled driveline (one signed engine output through the gearbox, typed centre coupling, and open/locked per-axle differentials via equal-and-opposite `apply_torque` across all 8 sub-steps, with wheel brakes applied separately via Box3D's spin motor) replaces independent per-wheel spin motors in `car.goose`; the brake override, the steering aid and the shift interruption remain darg tuning-switched mechanisms gated in both settings, with owner questions 1–3 picking their shipped defaults
- [ ] decision: the steering aid stays on the input side (D-F3G7J4PTL2L7V7IN) and keeps the key's steer within a window of the front axle's course, applied once to the summed command, in the tangent-scaled command space
- [ ] decision: the tyre stays Coulomb unless the slip-curve spike passes its invariant gates with re-derived calibrations (owner question 4)
- [ ] learning: equal drive torques do not give equal ground forces; the 4x4's full-throttle drift builds during wheelspin, and W2.1's constant drive does not show it
- [ ] learning: braking measures need planar speed and a sustained rest; signed forward speed passes zero in a spin
- [ ] learning: the 4x4's hard-stop spin starts with a rear wheel locking under skelly's 900/850 brakes while the car is near straight; the off-centre centre of mass is not needed for it
- [ ] learning: the gearbox drops to 1st as the brakes slow the wheels, before any wheel locks
- [ ] learning: a latch is needed to hold reverse on planar speed; a stateless rule hovers at the threshold
- [ ] learning: a steering aid cannot raise the Coulomb tyre's cornering limit; it removes front scrub and shortens recovery
- [ ] backlog: ABS as an alternative to brake balance, for steering under full pedal on low grip
- [ ] backlog: tell S5b that drag changes J1's lip speed (B-FT6UP4XCLR5DH2AK) and that the gearbox interface is ready for its in-air inhibit and low-range selector
- [ ] backlog: S5b driver lock control (key, optional speed refusal, HUD), on the low-range pattern
- [ ] backlog: cross-slice note for S5b (and S5c): with open differentials, redline limiting acts on shaft/carrier speed rather than the fastest individual wheel (update S5b R8.5's fastest-rim assertion and low-range motor-target check); recheck S5b's climb and landing predictions after centre coupling; include differential and centre-coupling state in S5c's reset and isolation checks

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 design: measured coast, gearing, understeer sweeps, drift, braking and a slip-curve spike; wrote DESIGN.md and PLAN.md
- 2026-12-16 design revised for astra's FIX review: re-measured stops, drift and the steering aid; kept the baselines as tests; set the gearbox interface for S5b
- 2026-12-16 design revised for astra's second FIX review: steering law in the command's conventions, the reverse latch, the reference configuration for gates, independent bounds; the baselines now record lock order, rest and the held key through the bindings
- 2026-12-16 design revised for astra's third FIX review: steps ordered so each gate's configuration exists first; the aid's two input pipelines; G7 and G8 bounds the physics can meet; the reverse latch on reset; owner-option consequences
- 2026-12-16 design revised for astra's fourth FIX review: G1's provisional form at step 2; neutral first in the aid's targets; G8's countersteer checked frame by frame
- 2026-12-16 design revised for astra's fifth FIX review: the countersteer oracle uses each pipeline's own target and a piecewise deadline across centre; held for the owner's answers
- 2026-12-16 design revised: replaced rejected load-split assist with per-axle differential (open default, locked mode), measured via U-YBIF2NZT4IYC7AO6_diff_probe, updated G4/G4b and removed drift owner question
- 2026-12-16 design revised for astra's FIX review of 7b09b08: unified signed engine output and separate wheel brakes via apply_torque + spin_motor, added skelly's typed centre coupling, passive energy-bounded torsional couplings (Jury stability + stored-twist energy clamp, engaged under brakes), separated physical invariants from trajectory calibrations, ran isolated mutations, and logged S5b/S5c cross-slice note in Harvest
- 2026-12-16 design revised for astra's FIX review of 3cf091d: rate-adapted compliant torsional coupling (ω_n = min(2π·15, 0.40/dt), safe at 240 and 60 Hz) with pre-step free-pair passivity bound and scoped compliant approximation, real dt passed through car::apply, independent 0g wheel/chassis impulse and rr=0/0.015 tests, airborne/reverse limiter & zero-drive guard, separated forward/reverse G4b expectations, F/R measured strictly on assigned slabs, genuinely airborne pit wheel + contact reversal + saturation release stress tests, G5 centre-bypass mutation, G6 centre-transfer demand model, and complete-configuration braking comparison (drag + planned gearbox + engine braking) at 240 and 60 Hz
