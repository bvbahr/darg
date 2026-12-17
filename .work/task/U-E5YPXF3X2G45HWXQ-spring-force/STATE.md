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
- the mismatch term accounts for the excess: at 15 m/s the term is -19.0, -52.0 and -130.0 % of the applied impulse at 1, 2, 4 Hz against spring over-reads of +19.0, +52.1, +130.3 %; the remainder the asserted ratio uses, (estimate - applied + term) over the applied impulse, is 0.01, 0.05 and 0.28 % at 1, 2, 4 Hz (the matched twin's own over-read, over the matched impulse, is 0.01, 0.03, 0.12 %: a different ratio), far inside the 2 % the assertion allows.
- the spin (post-relax, the wheel's angular speed times its radius over the road speed at the steps' ends; not the orientation's change, because positions integrate before the relax, solver.c:1282-1293, and the relax can change the angular velocity again): held wheels 0.00 % of the road's speed, rolling ones about 100 % (100.0 to 100.3), friction or none. It tells a held wheel from a free one, which is all the claim uses.
- the friction is not needed for the over-read on these rigs. The frictionless wheel that coasts at its launch spin over-reads like the one with friction (+18.9, +51.8, +129.5 % against +19.0, +52.1, +130.3 %) with the same mismatch and the same relax contact change (-0.51 m/s at 240x1); both held wheels, sliding with friction and frictionless, do not over-read and have no mismatch. This is about the sphere wheel on these rigs. It is not a correction of L-AVTHOATPZEICXE2S, whose observation concerns the friction impulses read at the contact; it is a separate matter.
- the replay law holds at three phases (steps 11, 17, 29 after the run-up) of every rig, 60x4, 240x1 and 240x8.

Review round 1 (Astra), what would disprove each new claim, written before the changes were measured:
- "the law's original recurrence, run offline on the measured states of a whole window, reproduces the window's measured impulse": disproved if the windows' sums differ by more than the error budget below, at any hertz of the sweep.
- "the mismatch term accounts for the estimate's excess": with d_j = original_j - matched_j, d_j = s^2 d_(j-1) - s^2 m (c_solve - c_relax) exactly, so the window's original less matched impulse is s^2 (m sum(c_solve - c_relax) + d_N) / (1 - s^2). Disproved if (estimate - applied) plus that term is more than 2 % of the applied impulse (DESIGN's SUM_SHARE), at any hertz at 15 m/s; and if the original less matched impulse differs from the term by more than the error budget.
- "the over-read follows the wheel's turn, not the friction of the locked wheel's sliding": a frictionless locked wheel (no turn, no friction), a locked one (no turn, friction), a frictionless turning one (turn, no friction) and a rolling one (both). Disproved if a wheel that does not turn over-reads, or (qualifying the claim, not disproving the law) if the frictionless turning wheel does not: then the turn is not enough, the friction at the anchor is needed with it. The post-relax spin is measured (the wheel's mean angular speed at the steps' ends times its radius over the road speed): the locked wheels must be below 2 % of it, the turning ones above 50 %.
- "the rounding allowance bounds the f32 error of the law's reading": each f32 operation is off by at most half an epsilon of its result, so by half an epsilon of the magnitudes it is made of; the budget below counts the operations. Disproved by any sub-step beyond it, and by a defect of 0.5 % in one constant NOT being caught (the mutations below; a 0.1 % defect is below the allowance's floor, and is recorded as not caught).
- "the replay's sub-steps are typical of the window": disproved if any of three phases (steps 11, 17 and 29 after the run-up) breaks the law or the locked/rolling separation.

Error budget of a sub-step's law against the momentum (round 2 corrects round 1's, which was 52 operations, 26 epsilons, and had 8 operations in a law pass, no Box3D arithmetic apart from a guess, and the already-cancelled speeds in `reach`; the "16 epsilons" of the first commit is gone). u = epsilon / 2, the largest relative error of one f32 operation; every operation is bounded by u times the sum of the magnitudes of everything in the sub-step (a result is no larger than the sum of the magnitudes it is made of, and a cancellation leaves the error at that size), so the figure's error is the operation count times u times that `reach`. Operations are scalar and on the vertical component: wheel_joint.c's b3SolveWheelJoint has the axis exact on the frames (the chassis does not turn, the anchor on the wheel is its centre, rB = 0, wA = 0), so the angular terms are exact zeros and cost nothing.
- the law's solve speed: relative speed 1, the spring's warm start 2 (division, sum), the contact's 2: 5.
- the law's relax speed: the travel is a difference of two heights through the axis (3 operations), twice, then 1 subtraction and 1 division by h: 8.
- the law's two passes: (1 - impulseScale) 1, its product with the impulse 1, massScale times m 1, bias times the travel 1, the sum with the speed 1, the product 1, the difference 1 = 7 each, 14.
- Box3D's route to the solve speed, which the law rebuilds from the stored end-of-sub-step speeds: gravity into both bodies 3 each (6), the joint's warm start 5 (the impulse along the axis 1, two bodies x mulAdd 2), the contact's on the wheel 3: 14.
- Box3D's two passes (wheel_joint.c:679-697 for the spring): bias 1, cdot 8 (3 subtractions and a dot of 5 on the relative velocity), the impulse (massScale x mass, cdot + bias, the product, impulseScale x impulse, the difference) 5, the accumulation 1: 15 each, 30. Its velocity updates of the bodies are separate, the next two lines.
- the chassis' vertical speed, as the momentum reads it: gravity 3, the warm start 3, each pass's update 3 (impulse along the axis 1, mulSub 2): 12.
- the momentum reading: the speeds' difference 1, times the mass 1, gravity times mass and length 2, the difference 1: 5.
- 5 + 8 + 14 + 14 + 30 + 12 + 5 = 88 operations, 44 epsilons of the reach (`OPERATIONS`). `SPEED_OPERATIONS` = 5 + 8 + 14 = 27 is the part that bears on two speeds' difference alone (the solve and relax speeds, for the held-wheel assertions).
- `reach` is built of the magnitudes, not of the cancelled speeds: the impulses, and the response (massScale m) times the two bodies' speeds, the warm starts' speeds, gravity's two increments, the heights over h (the travel's rate) and the bias times the heights.
- the previous sub-step's spring, which the warm start reads, carries its own reading error: its gain into the law is s^2 - s^2 = 0 for the spring (the pass takes s^2 m of the I / m the solve speed adds) and below 1 for the contact's, so 2 of its reach are added.
- a window's sum: with the local bound |e_j| <= a_j holding at every step (each sub-step's law against its measured impulse, with the measured states as inputs), the offline recurrence's error obeys delta_j = s^2 delta_(j-1) - e_j, so |delta_j| <= (sum over k <= j of s^(2(j-k)) a_k) and the window's sum is at most (sum a_k) / (1 - s^2). The local bounds are what `_law` asserts at the sampled steps; the window assertions rest on them holding at every step, which the window assertions themselves would show if they did not (a window outside its bound).

Mutations (each put in alone, the intended assertion failed, then removed):
- gave the matched control the solve speed (not the relax speed): _sweep fails on the closed-form identity at 1 Hz, 15 m/s: -1474.7 N s against -7e-5 (the identity's bound is the window's, and the failure is five orders above it).
- left the locked rig unlocked: _law fails on the locked mismatch (solve -0.675 m/s, relax 0.783 m/s), _sweep (locked at 15 m/s 19.0 % over) and _settings (60x1 locked 284 % over).
The allowance-dependent mutations, re-run at the 88-operation allowance (the 26-epsilon figures of earlier rounds are superseded):
- massScale scaled by 1.001 in the law's pass: NOT caught (error 0.021 N s against 0.033 allowed at 60x4, step 11, sub-step 1; the windows' bounds are wider still). The detection floor of the allowance is between 0.1 % and 0.5 %, as 44 epsilons of the reach is 3e-6 of it per impulse term and a 0.1 % defect in a 30 N s term is 3e-2.
- massScale scaled by 1.005: _law fails (law -19.810 against -19.706 N s, allows 0.0334) and _sweep fails on the original recurrence (7791.6 against 7752.8 N s, allows 11.2).
- the warm start left out of c_solve: _law fails (law -18.634 against -19.706 N s, allows 0.0334) and _sweep on the original recurrence (8996.5 against 7752.8 N s, allows 11.2).
- the original recurrence given the relax speed: _sweep fails on the original against the momentum at 15 m/s, 1 Hz (9227.0 against 7752.9 N s, allows 10.7).
- the mismatch sum's sign flipped in the term: _sweep fails on the original over its matched twin at 15 m/s, 1 Hz (-1474.2 N s against the term 1475.2 N s). The separation's sign alone, flipped, is NOT caught at the new allowance (its effect, 44 N s at 4 Hz, is inside the bound): the term is tested on its mismatch sum, not on that second-order part.
- the frictionless held wheel left unlocked: _law fails (locked frictionless: solve -0.670, relax 0.741 m/s) and _sweep fails on the spin (1.000 of the road's speed).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: corrects L-RMADK4UZQE2FMWVR. The hypothesis of a second spring application in relax is refuted: the relax pass sees exactly the travel's rate (Box3D integrates the positions with the speed the relax pass then reads), and a locked wheel has both applications and no over-read. The cause is the solve pass: on a turning wheel the previous sub-step's relax contact pass changed the wheel's speed (the contact anchor lifts, L-AVTHOATPZEICXE2S), so the next solve pass's spring, whose damper has weight s^2, reads a speed (relative speed + spring and contact warm starts) the travel does not show. The estimate's rate term cannot see it, the mean spring impulse falls short of k x h and the equilibrium travel is deeper (80.9 mm against the 62.1 mm sag at 60x4, 15 m/s). The law I = s^2 I0 - s^2 m (c_solve + b x0) - s m (c_relax + b x1) reproduces every sub-step to rounding. On these rigs the road's friction is not needed for it: a frictionless wheel that coasts at its launch spin over-reads the same, and a held wheel, with or without friction, does not (this does not correct L-AVTHOATPZEICXE2S's separate observation of friction-impulse readings). At the shipped 240x8 the rig reads +0.45 % as the car reads it, inside DESIGN's 2 %.
- [ ] learning: five dimensions: correctness (the estimate is right for a wheel that does not turn; what it lacks on a turning one is Box3D's own solve-order, not a double count); development friction (replaying a step by its first k sub-steps, L-XA6NABPWJOD6DP7I, plus the chassis point's momentum, reads each pass without touching Box3D); performance (the over-read falls with sub-steps, not with the step rate alone: as the car reads it 60x8 +11.2 %, 240x8 +0.45 %, the shipped setting); FFI and toolchain: nothing new; separating pomar from Box3D: the law lives in the test from Box3D's b3MakeSoft and the pass order, nothing in the sources changed.
- [ ] backlog: decide what the suspension estimate does for a rolling wheel: state the limit (valid under about 2 % at 8 sub-steps at 240 Hz, 15 m/s, 2 Hz body) or read the solve pass's speed (relative speed + warm starts), which the estimate cannot see from the travel.
- [ ] process: the "second application" hypothesis sat in a learning for a sweep without a control that kept it and removed the turn; a locked-wheel rig is a one-line control (spin motor held at 0) and should come with any claim about a spin-dependent effect.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 law test, spin and hertz sweep and settings table written in wheel_contact_test.pmr; hypothesis refuted, cause shown
- 2026-12-17 review round 1 (Astra): original recurrence checked against the momentum, the mismatch term's closed form, frictionless and measured-turn controls, an operation-counted error budget, car normalisation, shipped setting corrected to 240x8, three replay phases
- 2026-12-17 review round 2 (Astra): rounding budget re-derived by counting the law's and Box3D's scalar operations (88, from 52), reach built of magnitudes, post-relax spin named as such, friction finding scoped, remainder reported over the applied impulse
