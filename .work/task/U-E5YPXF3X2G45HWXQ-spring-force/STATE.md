---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a test reads the spring's per-step contribution against the momentum on a rolling car across the joint's hertz and the wheel's spin, and the over-read's cause is either shown or the hypothesis of a second spring application in relax is refuted
  - L-RMADK4UZQE2FMWVR is corrected or extended with the finding
---

# task/spring-force

## Purpose
Find what applies a rolling car's wheel-joint spring force beyond the momentum, so a rolling wheel's suspension load can be read or its limits stated

## Scope
In: tests in physics/wheel_contact_test.pmr that read each sub-step's spring impulse against the chassis' momentum, across joint hertz, speed, spin and step settings
Out: any change to Box3D or to the suspension estimate in src/sim/wheel.pmr (what to do with the estimate is the lead's)

## Context & constraints
The chassis point mass is acted on vertically by gravity and the joint only, so the spring's impulse per sub-step is M g h - M dv. Box3D sources are read, never changed.

### Origin
Promoted from backlog: B-DWPES4RXZPP3XLWA Settle what applies the wheel joint's spring force on a rolling car

### Why
The estimate (k x + c rate + wheel weight) reads +28 % over the car's momentum at 15 m/s; the lead needs to know whether the estimate is wrong, or Box3D's spring is applied twice.

### Done-when
- the law of the two passes reproduces every sub-step's measured spring impulse
- the over-read is shown to go with the wheel's turn, not with the second application

### Notes
Vary the joint's hertz and the wheel's spin with the one sub-step control kept as a diagnostic, and read the per-step travel against the relaxed impulse. Tests the hypothesis of a second spring application in relax.


## Next
Lead reviews and merges; then decides what the estimate does on a rolling wheel (a rate term that reads the solve pass's speed is not available to the estimate).

## Evidence
Tests (physics/wheel_contact_test.pmr, `mise run box3d-test`): test_wheel_contact_spring_force_law, _sweep, _settings. box3d-test 103 passed, 0 failed; test 979 passed, 0 failed; check ok.

What would disprove each claim (set before the figures were read):
- "Box3D's spring on a sub-step is the two-pass law I = s^2 I0 - s^2 m (c_solve + b x0) - s m (c_relax + b x1)" (s = 1 - impulseScale, m the reduced mass, b the biasRate; c_solve = relative speed + I0/m + lambda0/m_wheel, c_relax = the travel's change / h): disproved by any sub-step whose measured impulse (from the chassis momentum) differs by more than rounding. Bound: 16 f32 epsilons of the sum of the magnitudes of every term (the travel's rounding at the bodies' heights, over h, included), not a figure taken from a run.
- "the relax pass sees the travel's rate exactly": disproved by a locked-wheel sub-step whose c_solve and c_relax differ beyond the rounding of the speeds they are made of. Locked also disproves "the relax contact pass changes the wheel's speed" if it did.
- "the second application is not the source": disproved if the locked wheel (both applications kept) over-reads beyond DESIGN's 2 % (rest_fixture's SUM_SHARE), or the rolling over-read stays when the solve speed is set to the relax speed.
- "the over-read comes with the turn": disproved if a rolling wheel at 5 m/s (where its relax contact pass changes nothing) over-reads, or a rolling one at 15 m/s does not.

Results: every sub-step of 60x4, 240x1, 240x8, rolling and locked, matches the law (residual < 4e-4 N s on 2 to 33 N s, inside the bound). Locked: c_solve = c_relax = 0 and the relax contact pass changes nothing, every sub-step. Rolling at 15 m/s: c_solve and c_relax differ by up to 1.6 m/s, the relax contact pass changes the wheel's speed by up to 0.74 m/s (a turning wheel lifts the contact anchor, L-AVTHOATPZEICXE2S). Over-read of the estimate at 240x1, 15 m/s: 1 Hz +19.0 %, 2 Hz +52.1 %, 4 Hz +130 %; locked and 5 m/s: 0.00 %. With the solve speed set to the relax speed (both applications kept) the over-read is 0.01, 0.03, 0.12 % and the window's difference from the estimate equals its closed form to rounding. On the 2 Hz, 15 m/s rig, normalised as the car reads it ((spring estimate + wheel weight) over the whole weight, which is L-RMADK4UZQE2FMWVR's figure; the spring-only share is a little larger, e.g. 52.1 % against 48.8 % at 240x1): +266.2 (60x1), +28.3 (60x4), +11.2 (60x8), +34.5 (120x2), +48.8 (240x1), +2.2 (240x4), +0.45 % (240x8); the learning has +266, +28, +11, +34, +49, +2.2 (60x1 to 240x4) and no figure for 240x8. The game ships at 240x8 (content/tuning.json step_hz 240, content/world_settings.json sub_steps 8), where the rig reads +0.45 %, inside the 2 % budget; 60x8 is a setting of the sweep, not the shipped one.

Round 1 results (the tests as committed; sweep over 1, 2, 4 Hz x 5, 15 m/s x four rigs at 240x1):
- the law's recurrence run offline on the measured states reproduces the window's momentum impulse to well inside the bound in every rig (printed 0.00 % over): the original recurrence, not only its matched twin, is tied to the measurement.
- the mismatch term accounts for the excess: at 15 m/s the term is -19.0, -52.0 and -130.0 % of the applied impulse at 1, 2, 4 Hz against spring over-reads of +19.0, +52.1, +130.3 %; the remainder (the matched twin's, 0.01, 0.03, 0.12 %) is far inside the 2 % the assertion allows.
- the turn: held wheels turn at 0.00 % of the road's speed, rolling ones at 100 % (100.0 to 100.3), friction or none.
- the friction does not carry it. The frictionless wheel that turns at its launch spin over-reads like the one with friction (+18.9, +51.8, +129.5 % against +19.0, +52.1, +130.3 %) with the same mismatch and the same relax contact change (-0.51 m/s at 240x1); both held wheels, with friction (it slides) and without, do not over-read and have no mismatch. So the over-read is the turn's, not the sliding friction's of the held control, and not the road's friction at all: what lifts the anchor is the wheel's turn (L-AVTHOATPZEICXE2S's lever), which is what the controls show; that is a statement about these rigs and the sphere wheel, not about every tyre.
- the replay law holds at three phases (steps 11, 17, 29 after the run-up) of every rig, 60x4, 240x1 and 240x8.

Review round 1 (Astra), what would disprove each new claim, written before the changes were measured:
- "the law's original recurrence, run offline on the measured states of a whole window, reproduces the window's measured impulse": disproved if the windows' sums differ by more than the error budget below, at any hertz of the sweep.
- "the mismatch term accounts for the estimate's excess": with d_j = original_j - matched_j, d_j = s^2 d_(j-1) - s^2 m (c_solve - c_relax) exactly, so the window's original less matched impulse is s^2 (m sum(c_solve - c_relax) + d_N) / (1 - s^2). Disproved if (estimate - applied) plus that term is more than 2 % of the applied impulse (DESIGN's SUM_SHARE), at any hertz at 15 m/s; and if the original less matched impulse differs from the term by more than the error budget.
- "the over-read follows the wheel's turn, not the friction of the locked wheel's sliding": a frictionless locked wheel (no turn, no friction), a locked one (no turn, friction), a frictionless turning one (turn, no friction) and a rolling one (both). Disproved if a wheel that does not turn over-reads, or (qualifying the claim, not disproving the law) if the frictionless turning wheel does not: then the turn is not enough, the friction at the anchor is needed with it. The turn is measured (the wheel's mean angular speed times its radius over the road speed): the locked wheels must be below 2 % of it, the turning ones above 50 %.
- "the rounding allowance bounds the f32 error of the law's reading": each f32 operation is off by at most half an epsilon of its result, so by half an epsilon of the magnitudes it is made of; the budget below counts the operations. Disproved by any sub-step beyond it, and by a defect of 0.1 % in one constant NOT being caught (the mutations below).
- "the replay's sub-steps are typical of the window": disproved if any of three phases (steps 11, 17 and 29 after the run-up) breaks the law or the locked/rolling separation.

Error budget of a sub-step's law against the momentum (u = epsilon / 2, the largest relative error of one f32 operation):
- the solve speed: relative speed (1 subtraction), the spring's warm start (1 division, 1 sum), the contact's (1 division, 1 sum): 5 operations, with the cancellation between the terms bounded by the magnitudes of the terms rather than of their sum.
- the relax speed: the travel is the difference of the two bodies' heights (3 operations at their magnitudes), twice, then 1 subtraction and 1 division by h: 8 operations, the travel's error being amplified by 1/h, which is why the heights enter `reach`.
- each of two passes: (1 - impulseScale) times the impulse, massScale times m, bias times the travel, the sum, the product, the difference: 8 operations; 16 in all.
- Box3D's own passes accumulate the same sums in f32: 16 operations, and the chassis' momentum reading (a difference of velocities times the mass, plus gravity): 5.
- 5 + 8 + 16 + 16 + 5 = 50, taken as 52 operations at u each, i.e. 26 epsilons of the reach.
- the previous sub-step's spring, which the warm start reads, carries its own reading error; its gain into the law is s^2 - s^2 = 0 for the spring and below 1 for the rest, so 2 of its reach are added; the recurrence over a window contracts that error by s^2 a step, so a window's sums are off by at most the sum of the steps' bounds over (1 - s^2).

Mutations (each put in alone, the intended assertion failed, then removed):
- left the spring's warm start out of c_solve: _law fails at 60 Hz, 4 sub-steps, rolls, step 11, sub-step 1: law -18.634 N s, momentum -19.706 N s, rounding allows 0.0198; _sweep fails on the original recurrence (8996.5 against 7752.8 N s over the window, rounding allows 6.6).
- gave the matched control the solve speed (not the relax speed): _sweep fails on the closed-form identity at 1 Hz, 15 m/s: -1474.7 N s against -7e-5 (before the round-1 changes; the identity is unchanged).
- left the locked rig unlocked: _law fails on the locked mismatch (solve -0.675 m/s, relax 0.783 m/s), _sweep (locked at 15 m/s 19.0 % over) and _settings (60x1 locked 284 % over).
- round 1: scaled massScale by 1.001 in the law's pass: _law fails (law -19.727 against -19.706 N s, rounding allows 0.0198) and _sweep fails on the original recurrence (7760.6 against 7752.8 N s, rounding allows 6.59): the allowance, 26 epsilons of the reach, is tighter than 0.1 % of an impulse's terms.
- round 1: the original recurrence given the relax speed (the mismatch taken out of the "original"): _sweep fails on the original against the momentum at 15 m/s, 1 Hz (9227.0 against 7752.9 N s, rounding allows 6.3).
- round 1: the mismatch term's separation sign flipped: _sweep fails at 15 m/s, 4 Hz: the original over its matched twin -10080.3 N s against the term -10124.1 N s (at 1 and 2 Hz the separation is inside the bound, so the term alone is not sensitive to it there).
- round 1: the frictionless held wheel left unlocked: _law fails (locked frictionless: solve -0.670, relax 0.741 m/s) and _sweep fails on the turn (it turns at 1.000 of the road's speed).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: corrects L-RMADK4UZQE2FMWVR. The hypothesis of a second spring application in relax is refuted: the relax pass sees exactly the travel's rate (Box3D integrates the positions with the speed the relax pass then reads), and a locked wheel has both applications and no over-read. The cause is the solve pass: on a turning wheel the previous sub-step's relax contact pass changed the wheel's speed (the contact anchor lifts, L-AVTHOATPZEICXE2S), so the next solve pass's spring, whose damper has weight s^2, reads a speed (relative speed + spring and contact warm starts) the travel does not show. The estimate's rate term cannot see it, the mean spring impulse falls short of k x h and the equilibrium travel is deeper (80.9 mm against the 62.1 mm sag at 60x4, 15 m/s). The law I = s^2 I0 - s^2 m (c_solve + b x0) - s m (c_relax + b x1) reproduces every sub-step to rounding. The turn, not the road's friction, is what carries it: a frictionless wheel that turns over-reads the same, and a held wheel, with or without friction, does not. At the shipped 240x8 the rig reads +0.45 % as the car reads it, inside DESIGN's 2 %.
- [ ] learning: five dimensions: correctness (the estimate is right for a wheel that does not turn; what it lacks on a turning one is Box3D's own solve-order, not a double count); development friction (replaying a step by its first k sub-steps, L-XA6NABPWJOD6DP7I, plus the chassis point's momentum, reads each pass without touching Box3D); performance (the over-read falls with sub-steps, not with the step rate alone: as the car reads it 60x8 +11.2 %, 240x8 +0.45 %, the shipped setting); FFI and toolchain: nothing new; separating pomar from Box3D: the law lives in the test from Box3D's b3MakeSoft and the pass order, nothing in the sources changed.
- [ ] backlog: decide what the suspension estimate does for a rolling wheel: state the limit (valid under about 2 % at 8 sub-steps at 240 Hz, 15 m/s, 2 Hz body) or read the solve pass's speed (relative speed + warm starts), which the estimate cannot see from the travel.
- [ ] process: the "second application" hypothesis sat in a learning for a sweep without a control that kept it and removed the turn; a locked-wheel rig is a one-line control (spin motor held at 0) and should come with any claim about a spin-dependent effect.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 law test, spin and hertz sweep and settings table written in wheel_contact_test.pmr; hypothesis refuted, cause shown
- 2026-12-17 review round 1 (Astra): original recurrence checked against the momentum, the mismatch term's closed form, frictionless and measured-turn controls, an operation-counted error budget, car normalisation, shipped setting corrected to 240x8, three replay phases
