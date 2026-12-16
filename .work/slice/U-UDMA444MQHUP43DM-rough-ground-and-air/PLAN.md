# Plan

Every step is a Sonnet coder's, keeps `mise x -- mise run test` and `mise run check` green, and is committed on its own with STATE.md current. Every gate is at `scenario::the_games()` and its name says so. The probe that measured DESIGN.md's numbers is gone; the scenarios worth keeping are the ones the steps below rebuild as gates: kerb strike, posed drop, kicker, tripped slide, full-lock circle, tilted-ground hold.

## Steps
- [ ] 1. **Test helpers.**
  - scenario: add a hull feature for kickers and humps (a ramp to a lip, a trapezoid bump) and a pose of the whole car, which turns every body about the chassis and lifts the lowest point to a height, at rest.
  - theory: the mixed friction, the climb limit, the rear-axle handbrake hold limit both ways, the braking distance on a grade, the critical sliding velocity and balance angle over an edge of a given height, the SSF, a projectile's airtime off a ramp, and the redline rim speed of a gear.
  - Done when: a test checks each theory function against the figures in DESIGN.md (μ 0.504, hold 0.286 and 0.221, CSV 9.46 and 13.74 m/s, SSF 1.147, J1 airtime 1.127 s at 20.9 m/s), and the pose leaves the car's lowest point at the asked height, at rest.
- [ ] 2. **R1 slopes** (new src/tests/slope_tests.goose): R1.1 to R1.7 as DESIGN.md tabulates, bounds from step 1's theory. Hold runs 6 s and climb runs 10 s, the shortest that show the result.
  - Done when: the gates pass with the measured values in DESIGN.md (within run noise), and STATE's Evidence records them.
- [ ] 3. **R2 kerbs and R3 bumps** (new src/tests/rough_tests.goose): R2.1 to R2.4, R3.1 and R3.2.
  - Done when: all pass at the game's step, with the values recorded.
- [ ] 4. **R9 finding** (in rough_tests): the two strikes at 240 × 8 and at 480 × 8, asserting the failure and its control as DESIGN.md states. The conditions go in the test's header comment.
  - Done when: it passes, and changing R9.1's step to 480 × 8 in both runs makes it fail (checked by hand, not committed). Also harvest the learning.
- [ ] 5. **R4 posed landings** (new src/tests/air_tests.goose): the wheel-first poses at 2.0 m, level and rolled 30° at 6.6 m, and on its side and on its roof at 2.0 m.
  - Done when: all of R4 passes, and B-EA6ZAZUCLD7INNAF's note is met.
- [ ] 6. **R8 gearbox hold** (car.goose, wheel.goose): the gear holds while no driven wheel is grounded; reverse by throttle sign still wins. R8.1 to R8.3 go in air_tests on J1 at 29.7 m/s.
  - Done when: R8 passes; the gear trace in the air is flat; every W test still passes; B-DTCOKS3Q6YYFOX7M's done-when is met. Measure J2's sink at full throttle again and record it.
- [ ] 7. **R5 jumps** (air_tests): R5.1 and R5.2 on J1 at 23.6 and 29.7 m/s and J2 at 27.8 m/s, full throttle, after R8.
  - Done when: they pass. If J2's sink is still over 0.05, write R5.2's J2 sink as a finding (W8's form) and record it in STATE.
- [ ] 8. **R6 rollover and R7 recovery** (new src/tests/rollover_tests.goose; R7 in sim_tests next to resets_to_its_start): R6.1 to R6.4; then R7 resets an overturned car in the sim.
  - Done when: they pass with the CSV and SSF bands. R7 runs on the test course, not content.
- [ ] 9. **After S5a merges:** rebase on main; measure the tuning-dependent gates again (R1.1, R1.7, R5.1, R6.3, R6.4, R8.2) and J1's lip speed from s5b_jump_j1_standing.
  - Done when: they pass or are re-derived from the rig, not widened by hand. Evidence records before and after. J1's start or note is changed per the owner's answer, and B-FT6UP4XCLR5DH2AK is dropped.
- [ ] 10. **Close.** Check the suite time against DESIGN.md's estimate; harvest; the backlog items S5b took in hand are dropped or kept (B-6HQ4DFTH67RYX6NT stays).
  - Done when: `dp check` is clean, STATE's success criteria each point at their gate, and the PR is open.

## Children
None: S5b is a slice of steps, without child units.

## Verification
- Slopes, bumps and kerbs: R1, R2, R3 at the game's step.
- Jumps and landings, level, tilted, three wheels and one side: R4 and R5.
- Rollover where physics says, and recovery: R6 against SSF and CSV; R7 for the reset (self-righting per the owner's answer).
- Wheel-joint failure reproduced, with conditions: R9, and DESIGN.md's record for the superseding decision.
- Gearbox holds in the air and J1's lip speed reconciled: R8, and step 9's measurement and content change.
