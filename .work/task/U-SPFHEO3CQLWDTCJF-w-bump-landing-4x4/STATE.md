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
- W6.1 ratio in [0.6, 1.0] (DESIGN section 4): above 1.0 would be a ridge that adds speed, which the ridge cannot (the road does no work: a rolling car on a ridge converts, at rolling resistance 0, kinetic into potential energy and back); under 0.6 loses more than 64 % of the kinetic energy to a 0.10 m ridge at 3 m/s. Disproof: a ratio outside [0.6, 1.0] with both existence checks holding: a miss under 0.6 is P9 and Q-O1.
- Largest lean at most 30 degrees, run 1 and the 6 m/s ridge (DESIGN section 4's added gate): disproof, a lean over 30 degrees at 60/4 on the 4x4 (a regression from Goose, which gated 6 m/s at 60 Hz).
- 6 m/s ridge constants (W6_MID_*): the reference is taken at SETTLED_BY_HIGH = 1 s, so the front tyre's nearest point (front hub z 1.34 + R 0.375 = 1.715 m ahead of the chassis origin) must reach the ridge later than 1 s: near = 12 m is 6 m/s x 2.0 s, a front tyre contact at (12 - 1.715) / 6 = 1.71 s, 0.71 s after the reference sample (one and a half periods of the 2 Hz body mode); asserted, so a car slower than nominal fails the precondition, not the lean. Run = approach 12 / 6 = 2.0 s + crossing (wheelbase 2.54 + RIDGE_LENGTH 0.8 + 2R 0.75) / 6 = 0.68 s + SETTLE_SECONDS 2.0 s + a margin of 1.0 s for a car that the ridge slows to a half of its speed across the crossing (the crossing then lasts 1.36 s: 0.68 s more, inside the margin) = 5.68 s, 5.7 s. The run's reach past the crossing by SETTLE_SECONDS is asserted. Disproof: the trace does not reach it (a harness defect: lengthen only by a new derivation); a lean over 30 degrees.
- W6.3: `static_load` = (car::corner(...).sprung_kg + m_w) g, against (golden chassisLoadShare x M_c golden + m_w) g within 1.1e-4 relative (share 1e-5 absolute over a share near 0.25 is 4e-5, the chassis mass 0.1 kg over 1580.6 is 6.3e-5; m_w shared). Disproof: a corner off by more than that (the centred shares are 3.3 % off). Every wheel keeps at least 10 % of its static load and the tilt is under 6 degrees (W): disproof, a wheel under 10 % or a tilt of 6 degrees or more.
- W8: W's bounds at 60 Hz, 2 and 4 sub-steps every bound, 8 every bound but the sink, the tub's, the stop's and the off-line peak's only under TUB_MAY_TOUCH_FROM; disproof, any judged bound missed.
- Arenas (P7): peaks read with `mem::usage(&arena).peak`, under debug and release, before any size is changed.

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
- 2026-12-17 rest clearance (0.1925 m, under 0.20 m) and static_load done
