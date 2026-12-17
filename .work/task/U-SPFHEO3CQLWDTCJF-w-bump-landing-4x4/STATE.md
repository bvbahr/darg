---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - W6 run 1, the 0.20 m ridge at 6 m/s, W6.1 with its matched flat coast, W6.3 and W8 run on the 4x4 (classic_fixture::w_4x4) in src/assets/classic_w_bump_landing_test.pmr with the bounds W-ON-4X4.md's T3 brief sets, at 60/4 and recorded or structurally judged at the shipped rate
  - bump_fixture exposes static_load, asserted against the golden shares within 1.1e-4 relative
  - the slice's comparison table under T3 is filled for W6 runs 1 and 2, the 6 m/s ridge, W6.1, W6.3 and W8
  - every added or changed bound has its disproof written before measuring and a mutation that fails it, per the brief's checklist, in Evidence
---

# task/w-bump-landing-4x4

## Purpose
DESIGN section 4's bump and landing rows are W's own gates; the 4x4 meets them only if the same fixtures judge it, at the rates the rows name.

## Scope
In: W6 run 1, the 0.20 m ridge at 6 m/s, W6.1's matched flat coast, W6.3 and W8 on `classic_fixture::w_4x4`; the comparison of W6 run 2.
Out: run 2's judges and pin (step_rate_test), the other rows, any W bound.

## Context & constraints
The box car's callers keep their figures (the baseline is /scratch/agent1/darg/U-SPFHEO3CQLWDTCJF/baseline.txt, 997 passed). Files: P8's T3 row.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### Derivations and disproofs, written before any 4x4 figure was measured
Baseline: /scratch/agent1/darg/U-SPFHEO3CQLWDTCJF/baseline.txt (`mise run test -- -v` at origin/pomar 138316c4, 997 passed, 0 failed).

- Rest clearance (no physics): placement_offset + the lowest chassis box corner's y in the chassis frame, recorded. Disproof of W6.1's 0.10 m clearance over the 0.10 m ridge: a rest clearance under 0.20 m is a risk (the chassis rises as the wheels climb), not a miss; `least_clearance` is the judge.
- W6.1 clearing: the first sample at which both rear hubs' z less R is past LOW_NEAR + RIDGE_LENGTH (the tyre's rear edge past the ridge's far edge). Disproof: none found (a ridge run that never clears, or a far edge read wrong).
- W6.1 matched flat coast: the same car, config and start speed on flat ground, run as long as the ridge run (LOW_RUN); the matched sample is the first whose chassis z from its own start reaches the ridge run's at the clearing sample. At rolling resistance 0 a flat coast never exceeds v0, so it covers at most v0 t. Disproof: not found (run too short).
- W6.1 ratio in [0.6, 1.0] (DESIGN section 4): the bounds are DESIGN's, not derived here (the ratio is a forward-speed share, and is not claimed to measure the kinetic energy lost). Disproof: a ratio outside [0.6, 1.0] with both existence checks holding: a miss under 0.6 is P9 and Q-O1.
- Largest lean at most 30 degrees, run 1 and the 6 m/s ridge (DESIGN section 4's added gate): disproof, a lean over 30 degrees at 60/4 on the 4x4 (a regression from Goose, which gated 6 m/s at 60 Hz).
- 6 m/s ridge constants (W6_MID_*): the reference is taken at SETTLED_BY_HIGH = 1 s, so the front tyre's nearest point (front hub z 1.34 + R 0.375 = 1.715 m ahead of the chassis origin) must reach the ridge later than 1 s: near = 12 m is 6 m/s x 2.0 s, a front tyre contact at (12 - 1.715) / 6 = 1.71 s, 0.71 s after the reference sample (one and a half periods of the 2 Hz body mode); asserted, so a car slower than nominal fails the precondition, not the lean. Run = approach 12 / 6 = 2.0 s + crossing (wheelbase 2.54 + RIDGE_LENGTH 0.8 + 2R 0.75) / 6 = 0.68 s + SETTLE_SECONDS 2.0 s + a margin of 1.0 s for a car that the ridge slows to a half of its speed across the crossing (the crossing then lasts 1.36 s: 0.68 s more, inside the margin) = 5.68 s, 5.7 s. The run's reach past the crossing by SETTLE_SECONDS is asserted. Disproof: the trace does not reach it (a harness defect: lengthen only by a new derivation); a lean over 30 degrees.
- W6.3: `static_load` = (car::corner(...).sprung_kg + m_w) g, against (golden chassisLoadShare x M_c golden + m_w) g within 1.1e-4 relative (share 1e-5 absolute over a share near 0.25 is 4e-5, the chassis mass 0.1 kg over 1580.6 is 6.3e-5; m_w shared). Disproof: a corner off by more than that (the centred shares are 3.3 % off). Every wheel keeps at least 10 % of its static load and the tilt is under 6 degrees (W): disproof, a wheel under 10 % or a tilt over 6 degrees (the inherited `within` is inclusive at 6 degrees, W's bound for both cars, kept by the lead's call).
- W8: W's bounds at 60 Hz, 2 and 4 sub-steps every bound, 8 every bound but the sink, the tub's, the stop's and the off-line peak's only under TUB_MAY_TOUCH_FROM; disproof, any judged bound missed.
- Arenas (P7): peaks read with `mem::usage(&arena).peak`, under debug and release, before any size is changed.
- Harness defect found and fixed with a derivation, before anything was pinned: `least_clearance` read the tub as one unit, its lowest corner anywhere whenever the tub's z-range met the ridge's span. A point of the tub is over the ridge when its z lies in the ridge's span, so a lowest corner outside the span is not over it. The 4x4's lowest box is at the front axle (box centre z 1.34, its lowest corner at y +0.1855 m in the chassis frame, of 742 boxes) while the rear is over the ridge, so the one-unit reading read the front box's corner while the rear boxes were over the ridge: 0.07097 m at 60/4 against 0.10, where the per-box reading (each box whose own z-range meets the span, at its own lowest corner) is 0.11573 m at 60/4 and 0.11149 m shipped. The box car's figure is unchanged, 0.16143742 m (baseline.txt:6622, wheel_bump_test -v). Disproof of the per-box reading: a box over the ridge whose lowest corner is under CLEARANCE_LEAST above it; the ridge height read as 10 m (mut_g2, below) fails the row.

### What ran, 4x4 (`classic_fixture::w_4x4`)
Full suite: `DARG_REQUIRE_VEHICLE_SOURCES=1 mise run test -- -v` after the fixture changes: 1005 passed, 2 failed (/scratch/agent1/darg/U-SPFHEO3CQLWDTCJF/after1.txt); against baseline.txt (997 passed) the diff holds no removed or changed line of a box car figure, only the 252 added lines of the new file's tests, so the box car (`Judged.WsBounds`) reads as before. The two failures are local misses, CI pending, below, left red on purpose (no pin, no known_to_miss, no expected failure for the 4x4).
- Rest clearance 0.1925 m (placement offset 0.007 + lowest chassis box corner 0.1855), under 0.20 m: the W6.1 clearance was at risk, written before running, and the per-box reading above answers it (0.11573 m).
- static_load: FL 4050.5837, FR 4306.7075, RL 3968.028, RR 4224.1514 N, each inside 1.1e-4 of (golden chassisLoadShare x M_c + m_w) g (after1.txt, the static-load test).
- W6 run 1 at 60/4: every W bound passes (hub rise 0.10337 / 0.10214 m, travel, sides 0.00016 / 1.3e-6 m, axles 0.0168 m, pitch 2.85 deg, speed after over before 0.5576, settled height 0.0043 m, rate 0.00012 m/s, crossings 2), lean 2.85 deg. Shipped 240/8: structure judged, passes.
- The matched flat coast: both existence checks hold at both rates. The ratio is 0.55587 at 60/4 (FAIL: the [0.6, 1.0] bound; local miss, CI pending) and 0.58354 shipped (recorded). Disproof written first: "a ratio under 0.6 with both existence checks holding is P9, then Q-O1". Checked harness: the clearing sample (both rear hubs' z less R past 20.8 m, sample 486, t 8.1 s, chassis z 22.38 m), the matched flat sample 448 (flat run speed 2.9996 against the start 3.0: the flat coast loses 0.0004 m/s over its length), the ridge run 1.667 m/s at the clearing sample, and the ratio of the two is the figure; diagnostic /scratch/agent1/darg/U-SPFHEO3CQLWDTCJF/diag2.txt (the 0.10 m ridge takes the 4x4's speed 3.0 to 2.29 m/s at its first wheel, 2.29 to 1.65 across the second axle, none returned). The 4x4 loses 1.327 m/s over the run (the box car 1.329, B:6624); its Goose figure of 0.692 had rolling resistance 0.015 and a different flat control, so the two do not compare. The cause is not investigated here. Local miss, CI pending: P9 needs CI to reproduce it, which the lead asks for.
- 6 m/s ridge at 60/4: passes (settled-before check and run-length check hold; lean 4.46 deg, finite, off line 3.1e-4 m). The car does not cross: speed 6.0 to -0.30 m/s within 0.25 s at z about 10.5, then it rolls back at -0.84 m/s (diag1.txt); the stroke's end is not reached, -0.0207 m past it (recorded).
- W6.3 at 60/4 (the contact-load reference run is 60/1): least share 0.11014 (bound 0.10), tilt 1.7402 deg at 60/4 (bound 6 deg; the 60/1 run reads 1.8248 deg), both occupancy checks 1.0; 0.15 m recorded. The fixture's variable and labels that said "shipped" for this 60/4 run now say 60/4.
- W8: 0.1 m and 0.5 m pass at every sub-step count. 2.0 m: 2 and 4 sub-steps pass; the 8 sub-step control FAILS "chassis speed at the end" 0.058886 m/s against [0, 0.02] (the sink 0.079 m is recorded only, as the brief sets). Checked harness: the 2 and 4 sub-step runs read exactly 0.0 at the end of the 4 s run; a 12 s diagnostic of 4 and 8 sub-steps read 0.0 from 2 s for 4, and for 8 a speed of 0.058 to 0.0616 m/s with the height at 0.0055 to 0.0058 m (diag1.txt). Shipped rate 2.0 m passes with speed 0.0 (baseline.txt:448). Local miss, CI pending, at 60 Hz, with the shipped-rate figure beside it; Q-O2.

### Mutations (P10), each temporary, reverted, `git status` clean after each
Logs in /scratch/agent1/darg/U-SPFHEO3CQLWDTCJF: mut_g1_run1.txt, mut_g2.txt, mut_g3.txt, mut_g4_far.txt, mut_g4_cut.txt, mut_g4_a.txt, mut_g4_b.txt, mut_g4_c.txt, mut_g5_static.txt, mut_g5_counted.txt, mut_g5_seen.txt, mut_g5_sign.txt, mut_g6.txt. Every assertion printed pass first (after1.txt) except the 60/4 ratio and the 8 sub-step control's speed at 2.0 m, which already fail, so each assertion is shown by a figure that moved from inside to outside, and the bound that already fails is shown from a calibrated base (see its row).
- mut_g1_run1 (60/4 and shipped walk; the box car's own walk test ran too): hub rise x 1.4 -> 0.14471 / 0.14300 m; travel + 1.116 -> 1.16425 m; front sides + 0.006 -> 0.00616 m, rear sides + 0.006 -> 0.00600 m, axles + 0.031 -> 0.0478 m; chassis-on-a-wheel negated; pitch read as the forward's angle from the world's up -> 92.85 deg; "after" read as after + 1.02 x before -> 1.5776; settled height + 0.011 -> 0.01532; rate + 0.021 -> 0.02112; crossings + 4 -> 6; off-line + 0.006 -> 0.006008 (and 0.006052 at shipped); a NaN sample judged with the trace -> "every dynamic state ... finite" FAIL at both rates. All FAIL.
- mut_g2 (whole file): ridge height read as 10 m in `least_clearance` -> -9.784 m, FAIL; lean read off the forward -> run 1 lean 92.85 deg, 6 m/s lean 90.58 deg, W6.3 tilt at the 60/4 step 90.86 deg, each FAIL; coverage target + 10 x SETTLE_SECONDS -> "the run lasts SETTLE_SECONDS past the last wheel's crossing" FAIL with the crossing found; the 6 m/s off-line + 0.006 -> 0.006306, FAIL; its NaN -> FAIL.
- mut_g3: ridge moved 20 m along x: "W6.1 the wheels meet the ridge" FAIL at both rates, "W6.2 the wheels meet the ridge" FAIL; its effect on "W6 6 m/s: the car is settled before a wheel meets the ridge" is only through `crossing.found`, so it does not test that assertion's timing comparison (the next row does).
- Round 1 mutations, patches saved beside their logs in /scratch/agent1/darg/U-SPFHEO3CQLWDTCJF/r1: `mut_settled_before.patch` / `.txt`: `SETTLED_BY_HIGH` 1.0 -> 2.5 moves the reference past the first contact (1.71 s by the derivation) with the crossing still found: "W6 6 m/s: the car is settled before a wheel meets the ridge" FAIL, and it is the only FAIL of the test (the run-length check, the structure checks and the lean 4.462254 deg pass). `mut_w8_speed_base.patch` / `.txt`: the 2.0 m rest-speed readout x 0.25 (a temporary passing readout, 0.0147213945 m/s against [0, 0.02], pass at 2, 4 and 8 sub-steps, test ok); `mut_w8_speed_defect.patch` / `.txt`: that readout + 0.021 m/s -> 0.021, 0.021 and 0.035721395 m/s, all three FAIL; `mut_w8_speed_restored.txt`: the code restored, the genuine miss again, 0.058885578 m/s at 8 sub-steps FAIL, 0.0 at 2 and 4 pass.
- mut_g4_far: far edge + 100 m: "both rear tyres clear the ridge" and the matched-coast check FAIL. mut_g4_cut: the flat run cut to d / (2 v0) seconds: "both rear tyres clear" pass, "the flat coast goes as far as the ridge run had" FAIL, at both rates.
- mut_g4_a, b, c: the ratio's bounds from a calibrated base. The 60/4 ratio fails at 0.5559, so its two bounds cannot be shown apart from that figure: with the ridge's speed read x 1.2 (0.6670, in band, the test passes), the flat coast read x 0.5 on top -> 1.3341 FAIL (the 1.0 bound); the ridge's speed read x 0.6 -> 0.3335 FAIL (the 0.6 bound).
- mut_g5_static: static_load through `Corner.derive` (centred shares) -> 4178.646 / 4178.646 / 4096.090 / 4096.090 N against intervals around 4050.6 / 4306.7 / 3968.0 / 4224.2 N (3.2 % off), all four FAIL.
- mut_g5_counted: the one-sub-step run's `Occupancy.of` given shapes that are not the steps -> "the reference run is the diagonal crossing" FAIL (the flag 0.0), "the 60/4 run is the same crossing" (then labelled "shipped") pass. mut_g5_seen: the same in the 60/4 run only -> "the 60/4 run is the same crossing" FAIL, the other passes. mut_g5_sign: each contact load's sign reversed -> least share -2.339 FAIL.
- mut_g6 (W8, all heights and sub-step counts, 87 FAIL lines): finite (NaN) FAIL at 0.1, 0.5, 2.0 at 2, 4, 8 sub-steps; upward share + 1.06 x impact -> 1.142 / 1.224 / 1.237 FAIL; rest height + 0.021 -> 0.0199 FAIL; rest speed + 0.021 -> 0.021 FAIL (at 2.0 m at 8 sub-steps the figure already failed, so that cell is shown from a passing readout in the round 1 mutations above); pitch and roll read from the world's up -> 90.0 deg FAIL; off-line at rest + 0.006 -> 0.0060 FAIL; sink + 0.051 -> 0.0585 FAIL at 2.0 m 4 sub-steps (judged) and printed without a verdict at 8 sub-steps (0.130, recorded: the control does not judge it); tub clearance (the ground read as 10 m) -> -9.83 FAIL at 0.1 and 0.5 m (not judged at 2.0 m); past the stop + 0.031 -> 0.031 FAIL; off-line peak + 0.031 -> 0.031013 FAIL.

### Checks and timing
- `mise run check` clean, `mise run fmt` clean (nothing changed after it).
- `mise run test-timing` alone: 1 passed, 0 failed (test-timing.txt). `mise run box3d-test`: 118 passed, 0 failed (box3d-test.txt).
- Time of each of the ten new tests apart from compile and runner start-up (information, none asserts a time; r1/timing.txt): the invocation's wall time of `--run NAME` minus the `--time` compile total of that invocation minus the start-up of a run whose filter matches no test (wall 0.313 s, of which parse and check 0.060 s, debug; 0.199 s and 0.039 s, release). Loading the pack stays in each figure, it is part of what each test does. Debug / release in seconds: rest clearance 0.749 / 0.432, static load 0.754 / 0.542, walk at 60/4 1.531 / 0.964, walk at shipped 3.579 / 2.501, 6 m/s ridge 0.808 / 0.518, diagonal steps 1.301 / 1.067, landing 0.1 m 1.046 / 0.544, landing 0.5 m 1.045 / 0.543, landing 2.0 m 1.092 / 0.598, constraint hertz 1.071 / 0.567. The earlier wall-clock figures, which included compile, are replaced.
- Arena peaks (P7), `mem::usage(&arena).peak` of the pack-loading arena before any fixture call, identical under debug and release (/scratch/agent1/darg/U-SPFHEO3CQLWDTCJF/peaks_r1.txt and peaks_r1--release.txt): 107,428,784 bytes (102.45 MiB) in the nine tests that load the rig through `w_4x4`, both failing tests (60/4 walk, 2.0 m landing) among them, 107,439,280 bytes (102.46 MiB) in the static-load test, the largest. `LOADING_ARENA` = 128 MiB (134,217,728) leaves 26,778,448 bytes, 24.9 % of the largest peak, margin written in the file's comment; the temporary prints are not committed. The fixtures' own arenas (16, 32, 64 MB) never failed and peaked at 817,624 (walk 60/4), 3,251,224 (walk shipped), 181,048 (6 m/s), 1,267,700 (steps), 388,156 (landing) bytes, so none is resized.
- The golden share helper (`golden_share`) is a private copy again in the new test (classic_rig_test and classic_theory_test hold theirs): three copies now.
- CI run 50040629193 (#124, draft): 1035 passed, 2 failed, exactly the two local misses, W6.1 0.55587226 and the W8 2.0 m 8-sub-step rest speed 0.058885578 (P9 holds). Diagnostic on the production tyre (the_4x4, rolling resistance 0.015), disproofs written first, nothing committed (/scratch/agent1/darg/U-SPFHEO3CQLWDTCJF/diag_rr/): W8 2.0 m rest speed 0.0 at 2, 4 and 8 sub-steps (the creep is absent at 0.015); W6.1 is not formed at either rate, because the 4x4 does not clear the 0.10 m ridge at 3 m/s and rolls back (end over before -0.1023 at 60/4), so rolling resistance 0 does not explain the W6.1 miss.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: `least_clearance` reads each chassis box whose own z-range meets the ridge's span at its own lowest corner, not the tub as one unit; the box car's figure is unchanged (0.16143742 m) and the 4x4's is 0.1157 m instead of 0.0710 m. A harness defect, not a loosened bound.
- [ ] decision: `takes_a_ridge_at_a_walk` takes `Judged` (WsBounds for the box car's caller, WsAndAdded at 60/4, Structure at shipped), so the box car's lines do not change and the added gates are judged only where DESIGN names them.
- [ ] learning (toolchain): a mutated or failing row is not lost behind the first failure in this fixture style: `Report` prints every label and panics in `finish`, so one run shows every mutated label. A bound that already fails cannot be shown beside its own mutation; a calibrated base (the figure scaled into the band first) separates its two bounds.
- [ ] learning (correctness): at rolling resistance 0 the 4x4 on the 0.10 m ridge at 3 m/s keeps 0.556 of the matched flat coast's speed at 60/4 and 0.584 at shipped, below DESIGN's 0.6 (local miss, CI pending); the Goose 4x4 read 0.692 / 0.700 with rolling resistance 0.015 and a different flat control, so the figures are not a comparison. On the 0.20 m ridge at 6 m/s the 4x4's speed went from 6.0 to -0.30 m/s within 0.25 s, then -0.84 m/s. Whether that is the car or the gate is the owner's (Q-O1).
- [ ] learning (separating pomar from Box3D): the 8 sub-step 2.0 m drop at 60 Hz leaves a residual chassis speed of 0.058 to 0.0616 m/s over a 12 s diagnostic that 4 sub-steps (0.0 from 2 s), the 2 sub-step run at the end of 4 s (0.0) and the shipped 240/8 step (0.0) do not show (local miss, CI pending); its cause is not investigated.
- [ ] learning (development friction): `-v` prints a time only for a failing test, so a passing test's time needs a run of its own through `--run`, which times the build and the pack load as well; a per-test time would help P3.
- [ ] learning (FFI): `box3d::ShapeId` is a plain struct of three integers (`index1`, `world0`, `generation`) that a fixture can construct, which made the step-shape association mutation possible; nothing guards a hand-built id.
- [ ] learning (performance): the pack load (102 MiB of arena, about 1 s in debug) is paid by each test that builds the 4x4, so splitting a test into more functions costs about a second each.
- [ ] backlog: `golden_share` is private in three test files (classic_rig_test, classic_theory_test, classic_w_bump_landing_test); one shared helper in classic_fixture removes the copy that must be kept equal by hand.
- [ ] backlog: a per-test time in `pomar test -v` for passing tests.
- [ ] process: the brief's mutation table says "8 sub-steps judges every bound but sink" while the 4x4 misses its rest speed; the brief should say what to do with a miss at the control (it went to P9 here) before the table is run.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 rest clearance (0.1925 m, under 0.20 m) and static_load done
- 2026-12-17 W6 run 1, W6.1 coast, the 6 m/s ridge, W6.3 and W8 run on the 4x4 (WIP 7f113b63); W6.1 ratio and W8 2 m control miss: P9
- 2026-12-17 mutations done; evidence, T3 table and harvest written
- 2026-12-17 round 1 review fixes: W6.3 60/4 naming, P6 table cells, W8 2 m control mutation, settled-before mutation, P3 timing, P7 peaks, "local miss, CI pending", claims
- 2026-12-17 round 1 fixes done
- 2026-12-17 lead: astra round 2 fixes applied (W6.3 rows split 60/1 reference from 60/4, nine w_4x4 tests and peak log path, Goose W6.1 speed figures moved to context); next a draft PR for CI (P9)
