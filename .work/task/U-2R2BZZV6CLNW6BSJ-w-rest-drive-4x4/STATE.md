---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - W0, W1.1-W1.4, W2 launch, spin, drift, traction run on the 4x4 (classic_fixture::w_4x4) in src/assets/classic_w_rest_drive_test.pmr at the rates and with the bounds W-ON-4X4.md's T2a brief sets
  - the centred drift control's precondition holds within its derived bounds (shares sum within 1e-6, balance within 2e-6 m), or its failure is reported
  - the slice's W-on-4x4 comparison table under T2a is filled for W0, W1.1-W1.4, W2 and W2.5
  - every added or changed bound has its disproof written before measuring and a mutation that fails it, in Evidence
---

# task/w-rest-drive-4x4

## Purpose
Run W's rest and drive rows (W0, W1.1-W1.4, W2 launch, spin, drift, traction) on the 4x4, at the rates DESIGN section 4 gives them, with W's bounds unchanged, and fill the comparison.

## Scope
In: rest_fixture, drive_fixture (config argument; the drift gate leaves `accelerates`), the new src/assets/classic_w_rest_drive_test.pmr, the box car's callers, the T2a comparison table.
Out: any W bound or window; every other task's files (W-ON-4X4.md P8).

## Context & constraints
Brief: W-ON-4X4.md, "Brief: w-rest-drive-4x4 (T2a)" and its common preamble. Baseline of the box car: /scratch/agent1/darg/U-2R2BZZV6CLNW6BSJ/baseline.txt (997 passed, 0 failed at 01fd0d60).

## Next
Review and the lead's merge; CI's verdicts fill the T2a table's pending cells after the push.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### Disproofs, written before measuring
Each W bound reused on the 4x4 is disproved by its assertion failing in Judge mode at its rate, with the sources fetched; the bound is W's, worked from the vehicle's own theory, and is not moved toward a figure.
- W1.1 rest (60/4 and shipped): any of its labels outside its bound. Hub off the line, separation, squat of the travel against sag, the loads, the front share and the momentum closure are W's.
- W1.2 ring-down: a heave frequency more than 20 % (HERTZ_SHARE) from body_hertz, or a damping ratio more than 0.15 from the spec's, at 60/4. The claim behind it is that skelly's shares balance on the centre, so heave decouples from pitch and roll and rings at the spring's own frequency.
- W1.3: a rest that does not sleep within 3 s, or a throttle that does not wake it to 0.5 m/s within 0.5 s, at 60/4.
- W1.4: a slip over 0.05 m, or a resultant that disagrees with the slope's weight parts by more than slack.
- W2 launch: a worst |v - a t| / (a t) over 0.08 at 60/4 (along the car's instantaneous forward), or a steady pitch more than 0.25 degrees from theory's squat. The 60/4 heading drift (5.84 degrees, step-rate's Evidence) is recorded beside it as a diagnosis, not a cause.
- W2 spin: a worst spin error over 3 % of the road's at 240 Hz, or fewer wheel readings than the coverage.
- W2 traction: an acceleration outside [0.9, 1.02] of mu g, or a pitch over 6 degrees, at 60/4.
- Centred control: shares that do not sum to 1 within 1e-6 or balance on the moved centre within 2e-6 m (derivation in the test).

### Measured
`mise run test` (debug): 1019 passed, 0 failed (baseline 997 + the 22 new). `mise run test -- --release --run classic_w_rest_drive`: 22 passed, 0 failed. All 22 pass in Judge or Record, so there is no P9 verified miss and no bound was changed. The box car's figures equal the baseline's, bar the added W2 drift lines its accelerates test now prints (the box car keeps its 60/4 drift gate through `drives_straight_under`). The figures are in the slice STATE.md's T2a table.

60/4 against shipped, the diagnosis: the 4x4's W2 drift is 5.84 degrees at 60/4 and 0.265 at shipped, falling with the rate (120/4 2.998, 240/4 1.164), as the Goose S4 record found (4.90 at 60/4). The centred control (centre and shares both moved to the hubs' mean x) shows 0.0063 degrees at 60/4 and 0.0091 at shipped. That removes the drift but moves both centre and shares at once, so it does not separate them and claims no cause. The other W rows judged at 60/4 sit inside W's bounds (the judged and the recorded rows are listed in the Harvest), so only the drift is rate-bound.

Centred control precondition: the shares sum to 1 within 1e-6 (SHARES_SUM_BOUND) and the shares' moment about the centred centre balances within 2e-6 m (BALANCE_BOUND); both bounds are derived from the f32 rounding of four shares and the hubs' levers in the comments beside them in classic_w_rest_drive_test.pmr. Measured 0.0 and 0.0; the mutations below fail them at 0.00999999 and -0.0245.

Slope slack 1e-5 is W's own; two times the slack is far under the 0.0999 the doubled slope moves the normal term by. Squat: theory gives about 0.4672 degrees, so a squat of the wrong sign gives 2|theta| = 0.934, over the band's 0.25 half-width.

### Mutations (P10)
Each defect was local to one test or one label's readout, applied one round at a time, and reverted with `git checkout -- src` (empty `git status --short` before the next). Logs: /scratch/agent1/darg/U-2R2BZZV6CLNW6BSJ/mut/{A,B,C,E,F}.txt, the round map in mut/LOG.md. Each failed its own label (the figure is the failing one):
- W0: steer reads -1.0, `turns both front wheels towards -x` FAIL. Front angles swapped: `the inner wheel turns more` and both angle labels FAIL. Lock 0.5: both angle labels FAIL (bands [-0.2601, -0.2354], [-0.3030, -0.2742]). Spin negated: `moves towards +z` and the four `spins each wheel positive` FAIL. Torque denominator x 1.2: 0.8333331 against [0.95, 1.05] FAIL.
- W1.1: sag reference from body_hertz x 1.6: travel 0.0621 against [0.0194, 0.0291] FAIL (4 wheels, both rates). Mass x 1.6: loads sum against [25949.57, 27008.738] and resultant load against [26478.889, 26479.42] FAIL. Front share + 0.05: 0.504987 against [0.54498845, 0.56498843] FAIL (rest and rolling). The car built 0.1 m high fails the drift label alone (-0.10098923 at 60/4, -0.10097385 shipped), so each other label got its own fallback defect, all FAIL: square + 0.0051 (0.00510608), separation + 0.0051 (0.0062386873), off line + 0.0011 (0.0011006866), closure + 1.1e-5 (1.1073761e-05), validity inverted (4 wheels), resultant unavailable, chassis touch read from wheel 0's `grounded`. Rolling load: closure + 1.1e-5 and validity inverted FAIL.
- W1.2: frequency reference x 1.6: 1.9617 against [2.56, 3.84] FAIL. Damping reference + 0.31: 0.71888715 against [0.7935714, 1.2264286] FAIL. Settle window from 0 s: 0.0510297 against 0.005 FAIL.
- W1.3: never_sleeping: `sleeps within three seconds` FAIL. No throttle: speed 0.0 and `woke it` FAIL.
- W1.4: handbrake 0: slip 30.771847 FAIL. Weight parts from twice the slope: 0.09990046 and -0.24118109 against 1e-5 FAIL. Resultant unavailable on the 90 % sample: `the resultant is available` FAIL. Free roll with 2x slope: 11.088336 against [17.118176, 25.677265] FAIL.
- W2: torque x 0.5: speed error 1.0630056 FAIL. Spin clamp x 100: `the car passes the spin clamp's speed` FAIL. Squat reference negated: 0.68435866 against [-0.7171974, -0.21719745] FAIL. Spin read x 1.1: 0.120025635 against 0.03 FAIL. Every second sample: 4164 readings against at least 6912 FAIL. Traction grip x 1.2: 0.82788557 against [0.9, 1.02] FAIL. Pitch as 90 - pitch: 87.30801 against [0, 6] FAIL.
- Centred control: old shares kept: moment less centre -0.024545804 against 2e-6 FAIL. Shares x 1.01: sum less one 0.00999999 FAIL.

### Arena peaks (P7) and wall times
Peaks are bytes, read through `mem::usage(&arena).peak`, identical in debug and release (logs /scratch/agent1/darg/U-2R2BZZV6CLNW6BSJ/peak_debug.txt, peak_release.txt). Arena caps: rest_fixture 16 MB, peaks 50 KB to 627 KB (settles_at_rest and rings_down 60/4 at 159 KB, shipped 627 KB; sleeps_and_wakes 117 KB / 454 KB; slopes 97 to 159 KB). drive_fixture: accelerates 284 KB of 64 MB, straight_drive_report 284 KB (60/4) and 1126 KB (shipped) of 64 MB, spin_follows_the_road 1410 KB of 256 MB, clamps 284 KB of 64 MB, is_limited_by_grip 66 KB of 32 MB. axes_fixture: 34 KB, 34 KB, 2.7 KB of 8 MB. The test file's own arena: 107.4 MB peak (102.46 MiB) of 160 MB (the vehicle's JSON and assembly load into it; 64 MB failed with `BadJson ... does not fit in the allocator`, so the cap was raised, see the correction below). The fixtures' own arenas did not fail and were not resized (axes_fixture.pmr is unchanged); their caps sit far above the peaks and the box car already uses them.

Correction (review round 1): the 64 MB test arena did fail, with `BadJson ... does not fit in the allocator` in all 22 tests, which is why the arena is 160 MB (`ARENA_BYTES`, derived in the test file from the 107434088-byte peak with a margin of half again, rounded up to 160 MB). The rest and drive fixtures' own arenas did not fail and were not resized.

Wall time per test, each passing test run alone as `mise run test -- [--release] --run NAME` (the whole command: test build, start-up, vehicle load, the run; log /scratch/agent1/darg/U-2R2BZZV6CLNW6BSJ/t_debug.txt and t_release.txt, 1 passed, 0 failed each, LC_ALL=C). An earlier timing run used a panicking assert and is void. Seconds, debug / release (the release command includes its own build):
- steers 1.10 / 2.32; rolls 1.16 / 2.31; steered torque once 1.09 / 2.72; unsteered recorded 1.10 / 2.96
- settles at rest 60/4 1.10 / 2.69; settles shipped 1.10 / 2.51; sleep-off sink 1.09 / 2.50; load matches momentum 1.13 / 2.22
- ring-down 60/4 1.14 / 2.34; ring-down shipped 1.11 / 2.15; sleep and wake 60/4 1.10 / 2.21; sleep and wake shipped 1.12 / 2.37
- handbrake slope 1.09 / 2.35; free slope 1.15 / 2.23
- accelerates 1.23 / 2.66; spin follows the road 1.76 / 2.79; spin clamp 1.23 / 2.22; traction 60/4 1.13 / 2.21; traction 60 Hz in 1 1.12 / 2.16; in 8 1.15 / 2.38
- centred drift 60/4 1.24 / 2.39; centred drift shipped 1.64 / 2.64
`mise run box3d-test`: 118 passed, 0 failed.
- Astra r2 (01MA1S0PAEMMZ4A4N21VF8G7GN): ready after fixes, done by the lead: 240/4 drift also cites G:113 (4 sub-steps); centred control cites G:132 (60/4); W2.5 at 120 and 240 Hz back to main states none since G:125 states no sub-steps; arena comment's loader claim removed; mise run test-timing alone 1/0 before this commit.
- merged as #121 (CI green, run on the merged tree)

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning (→ L-N6SJAZZPQCXH22A5): judged on the 4x4, W's bounds hold: W0, W1.1 to W1.4, W2 launch, spin (at 240 Hz) and traction at 60/4, and W1.1 rest also at the shipped rate. Only recorded or diagnostic, with no bound: W1.1's sleep-off sink, W1.2 and W1.3 at the shipped rate, W2's spin at 60 Hz, traction at 60 Hz in 1 and in 8 sub-steps, and the centred drift control. The drift is the one row that depends on the rate (5.84 degrees at 60/4, 0.265 shipped, judged at shipped only by step_rate_test). Toolchain: none. FFI: none. Correctness: the heave decouples from pitch and roll, so the ring-down matches the spring's own frequency (1.9617 against 2.0 Hz). Performance: each test run alone takes 1.1 to 1.2 s in debug (spin_follows_the_road 1.76 s, centred drift shipped 1.64 s) and 2.2 to 3.0 s in release, as whole commands that include the build. Separating pomar from Box3D: the centred control removes the 60/4 drift (5.84 to 0.0063 degrees) but moves centre and shares together, so it does not say which of them the solver's sub-step acts on.
- [x] learning (→ L-TWFPA7QW46CPPUYG): loading the 4x4's vehicle and assembly into a test arena needs well over 64 MB (peak 107 MB); a test arena for the 4x4 is 160 MB (ARENA_BYTES, 1.5 times the peak rounded up).
- [x] process (dropped: an ancestor mise config on this host, not the repo's): `tools/project-mise mise install --locked` fails on a tera template for a GH_TOKEN variable in an ancestor mise config; the pinned tools were already installed so setup went on without it.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 the fixtures take a config (settles_at_rest, rings_down, sleeps_and_wakes, is_limited_by_grip); accelerates no longer judges drift; box car figures equal baseline (997 -> 1019 passed)
- 2026-12-17 W0 to W1.4 pass on the 4x4 (22 tests in classic_w_rest_drive_test, W2 and centred control too, none missed)
- 2026-12-17 W2 passes on the 4x4 at 60/4 and shipped, none missed
- 2026-12-17 the mutations are done: every assertion fails its own defect (mut/LOG.md)
- 2026-12-17 phase execute → finalize
