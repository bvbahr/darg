---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a test compares the estimate's side-to-side load transfer in steady cornering with M a_y h / t on the real 4x4 and states the tolerance and why
---

# task/cornering-shares

## Purpose
The suspension estimate's per-wheel shares hold in steady cornering against M a_y h / t

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-4BKEAF7RXPWUWORZ Validate the suspension estimate's shares in cornering against M a_y h / t

### Why
TODO: the need or problem, and who has it.

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
The estimate's shares are checked only at rest and directionally in braking. Compare cornering with M a_y h / t (side transfer) before anything relies on them there.


## Next
Finalize: the lead reviews the branch, records the Harvest and integrates.

## Evidence
- `assets/classic_cornering_test.pmr` `test_the_4x4s_estimates_move_the_side_load_by_m_a_h_over_t_in_a_steady_corner`: the real 4x4 at the shipped 240 Hz in 8 sub-steps, a right turn held from 10 m/s, coasting, read over its fourth second (halves' lateral accelerations 1.7 % apart). M = 1687 kg, h = 0.641 m, t = 1.486 m.
  - steer 0.2, a_y 3.82 m/s^2: M a h / t 2782.8 N, the estimates' side transfer 2637.1 N (-5.2 %); front axle 1331.7 N, rear 1305.4 N, so the front carries 0.5050 of it against 0.5053 of the springs' roll stiffness.
  - steer 0.3, a_y 5.52 m/s^2: M a h / t 4015.7 N, the estimates 3811.7 N (-5.1 %); front 1923.2 N, rear 1888.5 N (front 0.5045).
  - Tolerance: the omitted terms summed, about +-11.6 % at steer 0.2 and +-10.5 % at 0.3 (the centre's offset 5.3 % and 2.5 %, its height 0.8 %, the wheels' gyro 1.8 %, the roll rate's change 0.02 %, the tilted spring at most 3.7 % and 5.2 %). Each is worked from the run, not fitted to the miss.
  - The centre's offset is a contribution to the miss, not its explanation: the whole car's centre lies 13.2 mm (steer 0.2) and 9.1 mm (steer 0.3) to the inner side of the hubs' middle (signed, outward positive), which takes g c / (a h) = -5.3 and -2.5 points off the formula's figure against misses of -5.2 and -5.1 %; at steer 0.3 half of the miss is not explained.
  - The window is checked readable at every step (the ground's force is available), and the roll settled: its angle's range over the window is 4.2 % and 3.5 % of its mean, bound 10 %.
  - The tilted spring is a first-order allowance (every wheel's lateral force acting inward), not an unconditional bound. After round 1: `mise run check`, `fmt` clean, `mise run test` 954 passed, 0 failed.
  - Mutation: the spring term of `suspension_estimate` at 0.85 of its stiffness fails all six bounds (2239.5 N against [2458.8, 3106.8]); at 1.2 of it the total fails the upper bound (3167.2 N against 3106.8 N at steer 0.2).
  - `mise run check` and `mise run fmt` clean; `mise run test`: 954 passed, 0 failed.
- astra review: round 1 ready after 5 fixes (66ea260); round 2 all resolved, ready after one backlog wording fix (made by the lead)
- merged as #85 in batch #85+#86; the integration PR #90 ran full CI green on pomar e5f81e3 plus both heads (run 49966237973); merged pomar equals the tested tree outside .work

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning → L-6S7MUTY6ML7IRGVC: the suspension estimate's side transfer in a steady corner on the 4x4 reads 5 % under M a h / t, with the axles' split equal to the springs' roll stiffness' (0.505); the formula itself overstates by the weight's moment about the centre's 9 to 14 mm inward offset, g c / (a h), so only the sum of that and the stated terms is a tolerance (correctness; refs src/assets/classic_cornering_test.pmr)
- [x] backlog → B-CDUUZSGC3RKP5JJM: the estimate's side transfer at one sub-step reads 14 to 17 % under M a h / t, against 5 % at the shipped 8: its rolling bias depends on the sub-step count, so a use of the shares outside the shipped count needs its own check (refs src/sim/wheel.pmr#suspension_estimate)
- [x] backlog → B-M4APZ7B74QQIENOB: the tolerance is the sum of unsigned terms, ten percent either way; a signed correction (centre offset, height) would hold the estimate to about 2.5 % of the corrected formula and sharpen the judge

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 side transfer judged in a steady corner on the 4x4 against M a h / t within the omitted terms
- 2026-12-17 phase execute → finalize
- 2026-12-17 round 1 of the review: the centre's offset recorded signed and called a contribution, the window's readability and roll settling judged, the tilt allowance and the side-transfer doc qualified
