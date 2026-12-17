---
phase: execute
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
Measure the new tests, then the mutations of the brief's checklist.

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

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 the fixtures take a config (settles_at_rest, rings_down, sleeps_and_wakes, is_limited_by_grip); accelerates no longer judges drift; box car figures equal baseline (997 -> 1019 passed)
- 2026-12-17 W0 to W1.4 pass on the 4x4 (22 tests in classic_w_rest_drive_test, W2 and centred control too, none missed)
