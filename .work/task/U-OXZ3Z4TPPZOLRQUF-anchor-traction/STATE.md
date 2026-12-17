---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the tangent impulse per sub-step is read with step_first (L-XA6NABPWJOD6DP7I) and set against the drive's thrust, and the slip learning says whether the lift is part of it
---

# task/anchor-traction

## Purpose
Say whether the anchor's lift, which zeroes a turning wheel's late sub-steps' normal impulse and with it their friction, costs a driven corner its traction or is part of its steady slip.

## Scope
In: the tangent impulse of every sub-step of the driven corner, read with the first-k replay, against the drive's push; the controls; the learning's correction as Harvest lines.
Out: the suspension estimate on a rolling wheel (B-BAZXHK3MFCVYBWE5), braking, any change to src/.

## Context & constraints
Tests under physics/ only. The replay is numerical (L-XA6NABPWJOD6DP7I), so the read is first closed against the corner's momentum.

### Origin
Promoted from backlog: B-RQXNALUINBUGZYJY Measure whether the anchor lift costs a rolling car its traction

### Why
Box3D clamps the friction impulse by the same pass's normal impulse (contact_solver.c, friction times totalNormalImpulse). A sub-step whose relax pass reads a zero normal impulse therefore carries no friction either. At 15 m/s on 60 Hz x 4 that is the last two of four sub-steps (L-AVTHOATPZEICXE2S). It may bear on the driven rig's slip (L-DLDEIM7MAO5ODURB) and on braking.

### Done-when
- the tangent impulse per sub-step is read with step_first (L-XA6NABPWJOD6DP7I) and set against the drive's thrust, and the slip learning says whether the lift is part of it

### Notes
From task last-impulse (U-PJKMRK3MJOXJMXHK). Untested candidate from the same task: the hub's sink grows with the roll in a step. A free sphere turning about the vertical sinks 0.08 mm at 60 Hz x 4 and 15 m/s, against 6.4 mm for a rolling one at the step's end (1.2 mm at 240 Hz x 8). The rig's corner sinks 3.3 mm at 240 Hz x 8, against 1.1 mm with the spin held at zero.


## Next
The lead reviews the branch and records the Harvest lines at finalize.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Written before measuring. The law (contact_solver.c b3SolveContacts_Convex): friction runs only in the relax pass, clamped by mu times that pass's summed normal impulse. So a sub-step whose relax normal impulse is 0 applies no friction: its tangent impulse is 0 exactly, and the next sub-step warm starts from 0. The lift costs traction only if that shortens the push the drive gets. Disproof: take the driven corner at its torque cap (spin target 40 m/s as DESIGN has it) and read, for each of the first k sub-steps, the normal impulse, the tangent impulse and the corner's momentum along the road. Against the control (same rig at 1 m/s, where no sub-step lifts: L-AVTHOATPZEICXE2S) the share r of the geometry's ideal push (motor torque over the lever L = R less half the sink, over M + I/L^2) that the step delivers must agree to LOAD_SHARE (the agreed 1 % force budget). If the 15 m/s share falls short of the 1 m/s one by more, the lift costs traction. The slip is not the lift's if, at the steady spin target, the demand sits far below the clamp mu N of the unlifted sub-steps (the clamp never binds) and the slip the lever predicts (L-DLDEIM7MAO5ODURB) already agrees to 0.005. The locked wheel (spin held at 0) is the control for the mechanism: it does not turn, so no sub-step lifts, and sliding it must carry mu N in every sub-step.
- Result, 60x4 and 240x8 at 15 m/s (test_wheel_contact_traction, mise run box3d-test -- --run wheel_contact_traction -v prints the table). The read closes: every sub-step's manifold friction equals the corner's momentum change over it, and its normal impulse less the weight's the vertical change, to the momentum's rounding. At the drive's cap the lift costs no push: gathering at 15 m/s a step pushes the corner 21.79 N s at 60x4 (lifted sub-steps 3 and 4, which carry 0 normal and 0 friction; sub-steps 1 and 2 carry 10.95 and 10.84) and 5.30 N s at 240x8 (7 and 8 lifted), against 21.15 and 5.29 at 1 m/s where none lifts. Both agree with the geometry's ideal tau/(M L + I/L) (L = R less half the sink) within LOAD_SHARE, the 1 % force budget; the 15 m/s share is 1.0015 by hand at 60x4. The lift moves the load, not the step's total: sub-steps 1 and 2 carry 44.48 and 24.39 N s normal at 60x4 (sum 68.87 against the weight's 68.96). What it changes is headroom: the utilisation friction over mu N peaks at 0.57 (60x4) and 0.72 (240x8) in the loaded sub-steps against 0.40 at 1 m/s. At the steady spin target (spin 40.000 rad/s through every sub-step, lifted ones included) friction is idle (0.007 N s at most at 60x4, 0.000 at 240x8, under IDLE_SHARE's bound), so the clamp has nothing to cut. Locked control (spin held at 0, held at 15 m/s): no sub-step lifts, every one carries mu N (-13.360 = 0.775 x 17.239 N s at 60x4), so the zeroing is the turn's. Wheelspin snapshot (3 x drive torque, one step, no windowed control): every loaded sub-step saturates at mu N exactly, lifted ones carry 0, so the step's push is mu times the sum of the loaded sub-steps' normal impulses; that sum is 0.78 (60x4) and 0.62 (240x8) of the weight at 1 m/s, 1.0 at 15 m/s: a snapshot, not a mean, and left open. Hub sink (read free from the same rows, not asserted): at 60x4 and 15 m/s steady it dips from 23.4 mm at the step's start to 18.8 mm and returns to 23.4 mm at its end, deepest in the lifted sub-steps; 0.09 mm swing at 240x8; the locked wheel holds 1.094 mm in every sub-step. So the sink swings within a step, it does not grow from step to step; the swing needs the turn.
- Mutations (each fails the intended assertion, not the build; the file restored after). Lever dropped from the ideal push (lever = R): 'gathering at 15.0 m/s, 60 Hz, 4 sub-steps: the step pushed the corner 21.791504 N s, the drive's geometry gives 21.112114 N s' (3.2 % off, the 1 % bound: a lifted share of a half would be 50 %). Closure's sign flipped: 'gathering at 1.0 m/s ... sub-step 1: the manifold's friction 5.2869134 N s is not the corner's push 5.2869263 N s'. Grip lowered to 0.9 of the product: 'locked at 15.0 m/s ... sub-step 1: friction -13.360235 N s exceeds 0.69749993 times the normal impulse 17.239014 N s'. Bounds derived: the clamp is mu x relax normal impulse to a handful of roundings (8 x 2^-24); a momentum read to 16 roundings of its larger end (a sum of two products, velocities updated by about a dozen impulses); the idle bound is L-DLDEIM7MAO5ODURB's IDLE_SHARE; the push bound LOAD_SHARE, the agreed 1 % force budget. The disproof said r15 and r1 agree within LOAD_SHARE; the test asserts each against the geometry's ideal within LOAD_SHARE instead, which bounds their difference by 2 %; measured 0.15 %. mise run check, test (1005 passed) and box3d-test (117 passed) pass.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: Friction runs in the relax pass only and is clamped by mu times that pass's normal impulse, so a lifted sub-step carries no friction and the next warm starts from none; the lift moves the step's load into the loaded sub-steps (their normal impulses sum to the weight's) rather than losing it. At the drive's 3 m/s2 that costs the corner no push (within 1 % of the geometry's, 21.79 N s per step at 60x4, 15 m/s); it only raises the loaded sub-steps' utilisation of mu N, 0.57 and 0.72 against 0.40 unlifted. The sub-step's normal impulse and friction are each the corner's momentum change over it, so a replay reads them exactly. refs: physics/wheel_contact_test.pmr#test_wheel_contact_traction, physics/wheel_contact_test.pmr#check_traction
- [ ] learning (correction to L-DLDEIM7MAO5ODURB): the anchor's lift is not part of the driven wheel's steady slip. At the steady spin target the spin holds at 40.000 rad/s through every sub-step, lifted ones included, and friction is idle (at most 0.007 N s per sub-step at 60x4), so the clamp has nothing to cut; the slip stays the lever's (the radius less half the sink). Add to its Why-it-matters: reading speed from spin is not made worse by the lift. A wheel that does not turn (locked) carries mu N in every sub-step, so the zeroing comes from the turn. refs: physics/wheel_contact_test.pmr#test_wheel_contact_traction
- [ ] learning (addition to L-AVTHOATPZEICXE2S, one sentence): within a step the hub's sink swings, deepest in the lifted sub-steps (4.6 mm at 60x4 and 15 m/s steady, 0.09 mm at 240x8, none on a locked wheel), and returns by the step's end, so it does not grow from step to step. This answers the untested candidate of last-impulse. For B-BAZXHK3MFCVYBWE5: a load read from the relaxed normal impulses of the sub-steps sums to the weight (68.87 against 68.96 N s at 60x4), where total_normal_impulse does not; the wheel's travel read at a step's end sees that swing.
- [ ] backlog: Measure the traction at the limit over a window, driving and braking: one step of a wheelspin snapshot (3 x drive torque) shows the push is mu times the loaded sub-steps' normal impulse, with that sum 0.62 to 1.0 of the weight, but a time mean needs a window and a control where the spin does not lift (one sub-step per step at 240 Hz, whose last-impulse rows carry the load). Braking is the same law with the wheel slowed by torque: not read here.
- [ ] learning (dimension, correctness / separating pomar from Box3D): a test can read a solver pass's law from its public step alone: closure of each sub-step's impulses against the corner's momentum (to 16 roundings) proves the replay reads what the solver applied, before any claim rests on it. The first-k replay needed no binding change.
- [ ] process: a step-replay rig rebuilds and re-arrives the corner for every k (k times a 5 s gather); fine at 1 s for 12 cases, but a world snapshot in the binding would remove it. Not needed yet.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 replayed the driven corner's sub-steps (test_wheel_contact_traction): the lift costs no push at the drive's torque, friction is idle at the steady slip, the locked wheel carries mu N throughout
