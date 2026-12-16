---
phase: execute
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - W5.1 to W5.3, W6 runs 1 to 3 and W7 with its variant run on the box car as headless pomar tests with DESIGN's bounds, recorded on the Goose spec, every bound derived from the spec or first principles
  - W5.3 and W7 take the whole car's normal impulses from the momentum resultant (car::resultant), unavailable when the chassis is touched
  - A failure DESIGN does not explain is a known failure the test pins, never a widened bound, with its figures in Evidence
  - The PR into pomar merges after an astra review
---

# task/wheel-scenarios-w5-w7

## Purpose
The wheel-joint fixture's DESIGN asks of the box car what steering, bumps and a grip change do; W5 to W7 are the scenarios that show whether the joint wheels corner and ride as the milestone needs, and where they do not, as figures the owner can judge.

## Scope
In: W5.1 to W5.3, W6 runs 1 to 3 and W7 with its `b3Shape_SetFriction` variant, as headless tests on the shipped box car; the binding of `b3Shape_SetFriction` and `b3Shape_GetFriction`.
Out: W6.0 (the filter, its own fixture), W8 onward, any change to the wheel model.

## Context & constraints
Every bound is DESIGN's, never widened; a miss DESIGN does not explain is pinned (`scenario_fixture::known_to_miss`) and its figures are in Evidence. The whole car's ground force is `car::resultant`: where DESIGN says the sum over the four wheels of the normal impulses, the resultant's normal component is that sum, since a wheel's own normal impulse is not measured on a rolling car (L-RYTTODLW7RUPMK4I). W7's patch is not DESIGN's slab: DESIGN's is entered at 1.3 s, before the `before` window begins at 1.5 s, and 12 m of the car's way is 2 s in which the car has slowed under the patch's limit. The patch is laid where a run on plain ground has the front axle at 1.75 s, 12 m across and 8 m deep, with four slabs of ground around it that overlap nothing.


## Next
All scenarios are written and green (three known failures pinned). Push, open the draft PR into pomar, astra review; the owner judges W5.3's speed loss and the three pinned figures.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- W5.1 box car: inner wheel 33.03 deg at 0.5 s against 33.0 (bound 1 deg), chassis displacement 1.5 mm (bound 2 cm); outer 25.22 against 25.22
- W5.2 box car 5 m/s steer 0.5: mean |yaw rate|/v 0.1055 /m over [1.5,4] s against the bicycle's 0.1065 (-0.9 %, bound 8 %); yaw negative, roll outward 1.16 deg; control parallel steering -2.3 % (Ackermann -0.9 %), no ranking asserted
- W5.3 box car 12 m/s steer 0.5, whole-car ground force from car::resultant (its normal part is the sum of the wheels' normal impulses, since per-wheel normal impulses are directional only on a rolling car): no window of 6 steps uses more than 0.886 of mu N (bound 1.05), peak lateral 5.94 of mu g 7.60 m/s2, outward roll 3.55 deg against the springs' 3.42 (bound +-40 %), tilt 3.9 deg (< 20). Finding: speed lost 2.2 m/s by 1.5 s, 7.3 by 3 s, 8.3 by 4.5 s; slip 19.7 deg at 1.5 s, 19.4 at 3 s, 7.8 at 4.5 s; yaw rate half the bicycle's by 0.52 s
- W5.3 KNOWN FAILURE pinned: the sideways impulse over the first 1.5 s is 0.614 of mu times the normal impulses, bound [0.8, 1.05] (DESIGN gives no reason for it to fail). The lateral force builds over the run (0.29 of mu N in the first 0.1 s, 0.60 by 0.5 s, 0.78 by 1.4 s) as the front slip angle grows; later 1.5 s windows read 0.75 (1.5-3 s) and 0.44 (3-4.5 s, the car down to 3.7 m/s). Friction used per window stays under 0.89
- W6.1 box car 3 m/s over 0.10 m ridge: hub peak rise 0.1022 to 0.1034 m (bound 0.085-0.115); travel past static 0.031 to 0.048 (bound <= 0.115); left/right peaks differ 1e-5 and 2e-5 m (5 mm); rear vs front 0.0166 m (0.03); tub clearance 0.161 m (>= 0.10); pitch 2.85 deg (< 4); no chassis-wheel contact; speed 3.0 to 1.67, lost 1.33 m/s, 44 % (bound only no gain); 2 s after the rear left the ridge: height 4.3 mm off static, travel rate 8e-5 m/s, 2 crossings (<= 3)
- W6.2 box car 0.20 m ridge at 15 m/s: stroke's end 0.2621 m, peak travel overshoots it by 0.0151 m (bound -5 mm to +30 mm); all states finite; peak hub off its line 0.198 m recorded, 3e-5 m after 2 s past the ridge (< 5 mm); the car is launched (hub up to 0.726 m over static) and loses 8.13 of 15 m/s
- W6.3 box car 2 m/s diagonal 0.06 m steps, after review 1 (the first version's 3 m steps were longer than the wheelbase, so the front-right wheel met the rear step first, at 2.06 s, before the 3 s reference, and read load_estimate, directional only on a rolling car, where an ungrounded wheel reads a valid zero): steps are now a third of the wheelbase long (0.85 m), 12 m up the road, on the same shape ids, and occupancy is read from each wheel's contacts with them: reference clear of both steps, the front-right wheel off the rear step 0.72 s before the front-left reaches its own, neither it nor the rear-left on a step while the diagonal pair is, both diagonal wheels on at once; both runs. Loads are the contact loads of a world of one sub-step (the four sum to 0.9999 of the car's weight at rest): the least share any wheel keeps is 0.136 (rear-left, at 5.57 s; bound >= 0.10, PASS, so the earlier known failure is withdrawn: it was the contaminated geometry); the other two wheels keep 0.688 once rocked to rest, the springs' 0.517 (recorded); tilt 1.83 deg (< 6); at the shipped step the crossing is the same and one sample has a wheel (front-left) on nothing, at 6.30 s, a contact loss that is recorded and judged by nothing
- W6.3 0.15 m recorded: the clean crossing holds (settles 0.80 s) but the car stops at the steps: speed at the end 0.19 m/s, 9.5 m along, hubs rose 0.039 and 0.036 m, tilt 4.05 deg, least share 0.21 (rear-left, 6.08 s), no wheel off the ground at the shipped step
- W7 patch (front axle at its edge at 1.75 s on plain ground, 12 m x 8 m of friction 0.4, ground slabs around it), after review 1 (the before window ends at the sample before the first patch contact, all four wheels bear on the ground around the patch throughout it and it holds at least six steps, every measured window is readable, the maximum scans every window at a step of one sample): before window 0.133 s (8 steps), lateral 0.991 of the bicycle's 3.53 m/s2 (bound 0.7-1.05); on window 0.80 s with all four wheels on the patch only; no 6-step window above 0.789 of the 3.04 limit (bound 1.2); yaw peak 1.04 of the steady 0.604 rad/s (< 1.5); roll 1.99 deg (< 12); side-slip at the end of recovery 2.6 deg (< 5); angular velocity 0.63 rad/s (< 3). KNOWN FAILURE pinned: the on-window mean is 0.782 of the limit, bound [0.8, 1.2]; the earlier entries (1.5 s: 0.801, 1.8 s: 0.780) and W5.3's 0.78 of mu g say the same: the joint-wheel car's whole-car lateral reach is about 0.78-0.80 of mu N whatever the geometry; the review confirmed the denominator
- W5.3 after the one-sample scan: 265 windows, the most grip any used 0.886 (unchanged), peak lateral 5.94 of 7.60 m/s2
- W5 to W7 on the Goose spec, Mode.Record, in goose_parity_test (three tests): W5.1 inner 35.00 deg, W5.2 curvature 0.109 against the bicycle's 0.113, W5.3 reach 0.614 (known failure recorded), W6.1 hub rise 0.1035, W6.2 overshoot 15.5 mm, W6.3 least share 0.173 with the same clean geometry, W7 on-window 0.788 of the limit, variant 0.855; none of them judged
- W7 variant (ground friction 1.0 to 0.4 at 2.0 s with b3Shape_SetFriction): reads back 0.4; the step after the switch used 0.767 of the new grip, the six after 0.787 (bound 1.05); lateral 0.2 to 1.0 s after the switch 0.849 of the new limit (bound 0.8-1.2, passes); roll 1.96 deg

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: a joint-wheel car at 12 m/s, steer 0.5 reaches only 0.61 of mu N sideways in the first 1.5 s, 0.75 in the next (whole-car momentum), so it understeers into its slide and DESIGN's [0.8, 1.05] over the first 1.5 s is not met
- [ ] learning: a coasting box car at 3 m/s loses 44 % of its speed over a 0.10 m ridge and at 15 m/s 54 % over 0.20 m (launched 0.7 m): sphere wheels meet the ridge's vertical face as a blow, which S5b's kerbs will feel
- [ ] learning: two diagonal steps on a car's two sides cannot be laid longer than its wheelbase less a tyre: the rear step is on the front-right wheel's line too, which meets it a wheelbase earlier; and a rolling wheel's load is read from the one-sub-step contact, never from the spring's estimate
- [ ] learning: W7's geometry as DESIGN gives it cannot show a slide: the slab is entered at 1.3 s, before the before window, and the car, which loses 0.4 m/s a second in a corner, is under the patch's limit by 2 s; the patch must be laid by where the car is, as the fixture does
- [ ] learning: the box car's whole-car lateral reach is 0.78-0.80 of mu g in W5.3 and W7 alike (never above 0.886 of mu N in any 6-step window), so DESIGN's [0.8, 1.2] and [0.8, 1.05] sit on the edge; whether S3's tyres need a cornering model is the owner's call

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 branched from origin/pomar-impulse (PR #32 still open; resultant not yet on pomar), cherry-picked the unit's start; bound b3Shape_SetFriction and GetFriction for W7's variant
- 2026-12-16 W5.1 to W5.3 as headless tests (turn_fixture, lateral_fixture, theory_fixture additions, known_to_miss in scenario_fixture); W5.3 reach bound pinned as a known failure
- 2026-12-16 W6 runs 1 to 3 as headless tests (bump_fixture); W6.3's throughout load bound pinned as known failure
- 2026-12-16 wheel::bears_on and bears_only_on, scenario_fixture::any_wheel_on and every_wheel_only_on shared by the brake, bump and grip fixtures
- 2026-12-16 review 1 of #36 answered: W6.3 on clean steps and one-sub-step loads (its known failure withdrawn), W7 before window and readability, one-sample scans, Goose records for W5 to W7, W6.2 finite on every dynamic component; rebased on pomar after W8 to W12
- 2026-12-16 W7 as headless tests (grip_change_fixture): the patch and the b3Shape_SetFriction variant; the patch's on-window mean pinned as a known failure
