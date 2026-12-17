---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the attribution check's lever bound is derived the same way, or uses the trail's bound, and the 1 mm constant is gone
  - a mutation of the measured anchor fails it
---

# task/lever-allowance

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-XUPRSQJ23BCJQVIF Derive the slip attribution's 1 mm lever allowance, or replace it with the anchor trail's bound

### Why
LEVER_SOURCE (1 mm) in physics/wheel_contact_test.pmr, used by the slip attribution's check (rig-slip, U-SOLMUJWCZS46F464), was never derived. AGENTS.md asks for every bound to be derived. The traction check derives its own from Box3D's anchor recycle distance and the sink's drift over it (ANCHOR_ROUNDING, Trail, drift_of).

### Done-when
- the attribution check's lever bound is derived the same way, or uses the trail's bound, and the 1 mm constant is gone
- a mutation of the measured anchor fails it

### Notes
From anchor-traction (U-OXZ3Z4TPPZOLRQUF), astra round 3.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Done, awaiting the lead's review: the bound is derived (see Evidence) and `LEVER_SOURCE` is gone.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
Claim: in every attributed roll, the window's mean lever (the anchors' depth below the hub) differs from the radius less half the window's mean sink by no more than half the largest gap `gap_of` finds, per step, between the step's end sink and the sink at any trail pose within RECYCLE_DISTANCE of the step's start hub (where Box3D's recycled anchors may date from), plus ANCHOR_ROUNDING. The error of a mean is at most the largest per-step error, so the window's largest gap bounds it.

What would disprove it, written before measuring: (1) a run whose mean lever differs from the sink's by more than that bound (the anchors then date from further than the recycle distance, or the lever is not half the sink at the anchor's pose); (2) a bound so loose it passes a shifted anchor of a size the geometry rules out, shown by the mutation below; (3) the trail not reaching back RECYCLE_DISTANCE (the existing assert).

Result: disproved by (1). I recorded the sink trail through each attributed roll (step end sink against the trail poses within RECYCLE_DISTANCE of the step's start hub, largest over the window), and checked `abs(mean lever - (R - mean sink / 2)) <= 0.5 * gap + ANCHOR_ROUNDING` in `check_attribution`. Of the 38 distinct rows of the driven-slip tests (sphere and capsule, 60/120/240 Hz, 5/15/30 m/s, varied settings), several exceed it, with the gap near nil, so no sink change over the anchors' possible age explains them: 240 Hz x 4 at 5 m/s, diff +121 um, gap 0, allowed 0.12 um; 60 Hz x 4 at 30 m/s, diff -144 um, gap 0.06 um; 240 Hz x 4 at 30 m/s, diff -12.7 um, allowed 0.31 um; 240 Hz x 8 at 5 m/s, +11.4 um, allowed 1.9 um; 60 Hz x 4 at 5 m/s, -15 um, allowed 0.6 um; 120 Hz x 4 at 30 m/s, -53 um, allowed 2.4 um. All are within the old 1 mm (the largest diff is 0.14 mm). So the lever is not the radius less half the sink at a pose within the recycle distance of the step's start, to rounding; the traction check's bound does not carry over to a rolling window (its lever check reads gathering steps only). Not widened; stopped. The attempt (trail in `roll`, `gap_of`, `Measured.anchor_gap`) is saved as the diff /home/agent1/.cache/claude-tmp/claude-1001/s/615796461385/scratchpad/lever-allowance-attempt.diff and its per-row diagnostic as lever-allowance-diag.txt; the source is back at HEAD.

### Second pass: the cause

Source read (physics/box3d/src), per candidate:
- Contact point not midway: `b3CollideHullAndSphere` (convex_manifold.c:522-618) puts the point at `b3Lerp(cA, cB, 0.5)`, cA the centre's projection on the hull and cB the sphere's deepest point, for a shallow and a deep contact alike: midway, exactly, at the pose of the collide. The capsule's face contact (`b3BuildHullFaceAndCapsuleContact`) is the same construction per point. Open only to f32 rounding.
- Anchor older than the step: `b3CollideTask` (physics_world.c:650-735) keeps the anchors while the hub's relative pose has moved less than the recycle distance (`B3_CONTACT_RECYCLE_DISTANCE`, constants.h:90) from the pose the manifold was last built at, and the turn is under about 10 degrees; recycle only rewrites `separation`. This is what `gap_of` bounds. Open, and in the bound.
- Anchor turned with the wheel: the recycle rotates `anchorA`/`anchorB` by `dqA`/`dqB` into locals (physics_world.c:695-717) to update the separation; the stored `mp->anchorA`/`anchorB` that `read_contacts` reads are never rewritten (contact.c:576-577 sets them at the build). Closed by the source.
- Ground as a box and its size: the rig's ground is already one box hull (wheel_contact_test.pmr, `GROUND_HALF_LENGTH` 350 m). The hull's far vertices and the wheel at z of -330 m cost the contact's z a few 1e-5 m, not its height (the lever is the anchor's y).

What I found first (a diagnostic, before writing the disproof below): with the trail attempt, the per-step lever read after each step agrees with the radius less half the start-of-step sink to within 0.16 um over all 4806 steps of the 240 Hz x 8, 5 m/s window, yet the window's mean lever differs from the radius less half the mean sink by 11 um. So the departure is in forming the means, not in a step: `add_balance` sums the lever and the sink in f32 over thousands of steps. The addends are nearly equal, so each addition rounds the same way and the error does not average out: the mean can be off by up to 2^-24 times the sum, which is 2^-24 x 4806 x 0.374 = 1.1e-4 m at that row.

Disproof, written before the run that tests it: if the departure is the f32 accumulation, accumulating the lever and the sink in f64 (nothing else changed) makes the window's mean lever agree with the radius less half the mean sink to within `0.5 * anchor_gap + ANCHOR_ROUNDING` in every row of the five driven-slip tests, the rows that failed included. If any row still departs by more than that, the accumulation is not (all of) the cause.

Result of that run (f64 sums, bound `0.5 * anchor_gap + ANCHOR_ROUNDING`): 27 of 28 distinct rows now agree to 0.4 um or better (every one of the f32-sum departures of the first pass, up to 144 um, is gone, the 121 um and 53 um ones included). One row remains: the capsule at 60 Hz x 4 sub-steps, 5 m/s: -10.8 um against 0.63 um allowed. The accumulation is a cause but not the only one.

The remaining row, by the per-step diagnostic (1208 steps, no accumulation in it): every step's lever is 10.7 um below the radius less half the start-of-step sink, so it is in the step. The capsule's two contact points lie at the ends of its axis, `b3BuildHullFaceAndCapsuleContact` (convex_manifold.c:764-816) puts each at `segment point - 0.5 (separation to the face + radius) n`, midway as the sphere's is, but at the height of its own axis end. The wheel's axle is tilted 6.8e-4 rad from the horizontal in this rig (the points are at axial -0.0935 and +0.0940 m), so an end at axial offset x has height `hub.y + x * axle.y`, and its lever is `R - sink/2 - x * axle.y / 2`. The load-weighted mean of the two is `R - sink/2 - axle.y * (mean axial offset) / 2`. With the measured axle.y = -6.8e-4 and mean axial offset -0.0313 m that is -1.063e-5 m, and the per-step lever less that and less the sink's half is within 3e-7 m of the radius less half the start sink on all 1208 steps (the gap here is 1e-6 m). A sphere has axial offset 0 and no such term.

Disproof, written before the run that tests it: if this is the whole of it, a model with the tilt term, `lever = R - sink/2 - axle.y * axial / 2` (window means, the product taken per step), agrees with the measured mean lever within `0.5 * anchor_gap + ANCHOR_ROUNDING` in every row of the five tests, the sphere rows (axial 0) unchanged. If a row departs by more, the model lacks a cause. The control for the term: with it left out the capsule row at 60 Hz x 4, 5 m/s fails by 10.8 um against 0.63 um (the run above), and the sphere rows do not need it (they pass without it).

Result of the tilt-term run (all rows, the check made non-failing to list every row, because a panic stops the test at its first): 35 of 40 row-lines within the bound, five over, all the capsule's with the sink's gap near nil: 60 Hz x 4 at 30 m/s -9.5 um (allowed 0.15 um), 120 Hz x 4 at 15 m/s -0.69 um (0.12), 120 Hz x 4 at 30 m/s -2.6 um (2.4), 240 Hz x 4 at 5 m/s -2.3 um (0.12), 240 Hz x 4 at 30 m/s -0.42 um (0.31). All the same sign. The tilt of the axle is read at the step's end, and the anchors were made at its start or earlier, and the tilt moves too: the wheel rocks about its heading by about 1e-4 rad per step, which is 1e-5 m over the half width of 0.094 m.

Disproof, written before the run that tests it: if the remaining departures are the axle's tilt changing between the anchors' pose and the step's end, then taking the lift as the sink plus the tilt times the axial offset, and its gap over the trail's poses within the recycle distance (the tilt kept in the trail as the sink is), brings all five within `0.5 * gap + ANCHOR_ROUNDING`. If a row still departs, another term is missing. The control: the same rows without the tilt in the gap fail, as above.

Result of that run: the same five rows over, the gap barely moved (5e-8 to 4.7e-6): the tilt's change over the anchors' age is not it, and the disproof stands for that hypothesis. The per-step print of the worst (capsule, 60 Hz x 4, 30 m/s, 215 steps) shows the axle's tilt is steady at -7.37e-3 rad and the lever is steadily 9.5e-6 m under the model.

The cause, from the capsule's construction: the point is `segment end - m n` (convex_manifold.c:795), m = (d + r)/2, the sphere's midpoint depth, which is the lever itself, R - sink/2. Its offset along the axle is the end's x less m n.a = x - m a.y (a the axle, n vertical up, n.a = a.y), not x: `read_contacts`' axial offset is that projection. The first-order model took it for x. With x = axial + m a.y the point's lever is `R - sink/2 - a.y x / 2 = R - sink/2 - a.y (axial + (R - sink/2) a.y) / 2`. The second-order part, `(R - sink/2) a.y^2 / 2`, at a.y = 7.37e-3 and R - sink/2 = 0.3495 is 9.49e-6 m: the observed 9.507e-6. For a sphere the point is on the vertical through the hub, axial = -m a.y, x = 0: the formula gives 0.

Disproof, written before the run that tests it: with the lift `sink + a.y (axial + (R - sink/2) a.y)` (the model above, the same in the trail's gap), every row of the five tests, the capsule's five over rows included, lies within `0.5 * gap + ANCHOR_ROUNDING`. If one does not, a third term is missing.

Result of that run, and the bound: all 40 row-lines of the five tests lie within `0.5 * anchor_gap + ANCHOR_ROUNDING`, the worst at 0.24 of it (the capsule, 120 Hz x 4, 15 m/s, -0.03 um against 0.12 um), the first pass's 0.14 mm and the five second-order capsule rows (up to 9.5 um) among them. The cause, then, of the 1 mm departure, in three parts, none of them Box3D's: (1) the test's f32 sums of the lever and the sink over thousands of steps (up to 0.14 mm), (2) the capsule's axle tilt and the capsule points' height along it (the first-order term), and (3) its second-order part, `(R - sink/2) a.y^2 / 2`, up to 9.5 um at a tilt of 7.4e-3 rad.

The bound, derived: the lever of an anchor made at a pose is `R - lift/2`, the lift being the sink plus `rise_of` (the midpoint construction in convex_manifold.c:568 and :795, `R - sink/2` for a level axle); the anchors were made at a pose within `B3_CONTACT_RECYCLE_DISTANCE` of the step's start (physics_world.c:650-735); so a step's lever and the lift at its end differ by at most half the largest difference of the lift over the trail's poses within that distance (`gap_of`), and the window's mean of them by no more than the largest per-step one; plus ANCHOR_ROUNDING (1.2e-7 m, as the traction check's). The bound is per row between 0.12 um and 0.21 mm (60 Hz x 16 sub-steps, 15 m/s, where the sink moves over the longer step); at 240 Hz at 5 m/s it is 1.9 um. `LEVER_SOURCE` is gone, and is looser than the new bound on every row: the new bound is tighter than 1 mm everywhere, by 5 to 8000 times.

Mutations (the anchor's lever read, `reading.down`, shifted in `add_balance`; the build was fine in each, the assertion `the contact's anchors put the lever ... allowed ...` failed):
- +0.3 mm: four of the five tests fail at their first row (the fifth, the cylinder hull, is not judged), e.g. 240 Hz x 8, 5 m/s: 0.37467158 against 0.3743716 allowed 1.92e-6. Above the largest bound of any row (0.21 mm), which the old 1 mm passed.
- +3 um: three of the four judged tests fail (shipped sphere, rates sphere, rates capsule; the first row 0.3743746 against 0.3743716 allowed 1.92e-6); the settings sphere passes, its rows' bounds (7.9e-6 and more at its first rows) being above 3 um. A shift is seen only where it exceeds the row's bound, as it should.
- Reverted: `mise run box3d-test` 118 passed, 0 failed; `mise run test` 1009 passed, 0 failed; `mise run check` and `mise run fmt` clean.
Further controls run: the f64 control above (removing the accumulation removes the 0.14 mm departures: 27 of 28 distinct rows to 0.4 um or better with only that change); the tilt control (without the rise the capsule row at 60 Hz x 4, 5 m/s fails by 10.8 um against 0.63 um); the sub-step control and the sphere are covered by the rows at 1 sub-step (60 and 240 Hz, 15 and 30 m/s), which agreed to 1.6 um in the first pass and to 0.1 um with f64, the sphere rows (no tilt) throughout. The locked-wheel and flat-ground-box controls were not run: the cause is isolated by the per-step data (an unchanged rig, steps agreeing to 0.16 um) and the mechanism's size, so a control for a candidate the source and the per-step data already exclude would tell nothing.

### Review round (astra): the exact geometry, the rounding budget, the sink-only paths

Superseded above: the `rise_of` model (second-order in the tilt, `read_contacts`' axial offset projected on the end-of-step axle and reused at every trail pose) is replaced, and `ANCHOR_ROUNDING` is not the attribution's budget any more. Counts, to reconcile the text above: the first pass judged 38 distinct row-lines (a panic stopped the tests at their first failing row, so not all were reached), the second pass 28 distinct rows of the five tests, the final run 40 row-lines of which the distinct ones are counted again below. The 1 mm was the former allowance (never derived); the 0.14 mm was the largest departure observed under it (f32 sums), a different thing.

Exact geometry (capsule; ground normal n = +y exactly, flat ground; the capsule's centres are +-W/2 along its local y, the wheel's origin is the hub; M = R - sink/2, t = axle.y, x_i = +-W/2 the end's offset along the axle, d_i the end's height over the ground):
- the end is at height d_i = H + x_i t (H the hub's height, so sink = R - H);
- Box3D's point is the end less the midpoint depth along the normal (convex_manifold.c:790-796): depth h_i = (d_i + R)/2 = M + x_i t / 2;
- its offset from the hub is x_i a - h_i n, so its lever (the depth below the hub) is h_i - x_i t = M - x_i t / 2, exactly: `lever_i = R - (sink + x_i t)/2`, no second-order term (the review's `axial = x (1 - t^2/2) - M t` is the projection of that point on the axle, which this model does not use);
- the loaded mean is `R - (sink + x t)/2` with x the impulse-weighted mean of the x_i: each loaded point's end is told by the sign of its offset along the axle (|x_i| = W/2 = 0.094 m against a shift of h t < 3e-3 m), no projection of an old anchor on a new axle.
The pose enters only through `sink` and `t` at the anchors' creation pose; x_i are constants of the shape, only the weights are the step's. A sphere has one point on the vertical through its centre, x = 0, so its lift is the sink alone at every pose: the sphere's and the traction's gaps are sink only, by x = 0 (an exact 0 times the tilt), not by a model that happens to be small.

Rounding budget of the attribution's lever (u = 2^-24, an operation's error at most u times its result; magnitudes from the rig: the ground's origin is at y = -1, the hub 0.37, so ground-frame heights are up to 1.375 m):
Box3D, y components: the end in the ground frame (the transform's final add 1.375 u, its rotation's products and sums at 0.1 m, 4 x 0.1 u): 1.775 u; the distance to the face: Sterbenz, exact; the depth (d + R)/2: 0.75 u; the point = end - depth n: 1.0 u; the ground's rotation is the identity, its matrix product exact; `xfA.p - xfB.p`: 1.375 u; anchorB = anchorA + that, lever 0.375 u; the local centre is 0 (the wheel's origin is its centre of mass): 0. Together 5.275 u.
`read_contacts`: impulse times offset, the sum over two points, the reciprocal of the weight and the product: four relative roundings of a value of 0.375: 1.5 u.
The model and the window: f64 means of f32 values (no loss); the sink `R - hub.y` exact (Sterbenz); `sink + x t` 0.05 u; `R - half` 0.375 u; the f32 of the mean lever 0.375 u, of the mean lift 0.05 u: 0.9 u.
Sum 7.675 u, so 8 u = 4.8e-7 m: `LEVER_ROUNDING`, the traction check's `ANCHOR_ROUNDING` (eight half-ulps at 0.25 to 0.5 m, 1.2e-7 m) left as #113 has it. The traction check's own budget has the same omission (the ground-frame ops); not changed here, its bound being the unit of that task: backlog.

Disproof, written before the run that tests it: with this model and the bound `0.5 * anchor_gap + LEVER_ROUNDING` (anchor_gap the largest over the window of the lift's difference between the step's end and each trail pose within the recycle distance, the lift taken with that step's weights), every row of the five tests passes, the capsule rows with no second-order term and no residual to explain, the sphere rows with a lift that is the sink. If any row departs by more, there is a cause I have not derived: stop. A departure of 9.5 um at 60 Hz x 4, 30 m/s (the old second-order row) or anything above the budget's 4.8e-7 m outside the gap would disprove the exact geometry.

Result of the review round's run: all rows of the five tests pass the exact-geometry model at `0.5 * anchor_gap + LEVER_ROUNDING` (40 row-lines, 36 distinct): the worst departure relative to its bound is 0.062 (120 Hz x 4, 15 m/s: -0.03 um against 0.48 um allowed), the smallest bound is 0.48 um, the largest 0.21 mm (60 Hz x 16); no row outside the budget, the old second-order row (60 Hz x 4, 30 m/s) now at -0.12 um against 12 um. So the exact model leaves no residual: nothing to stop on, nothing fitted. The lever's departure from the model in the budget-dominated rows is at most 0.12 um, the budget 0.48 um (4 x as large, as a sum of worst cases should be).

Sink-only paths: `Reading.ends` is 0 for the sphere (`Corner.reach` 0), so the sphere's lift is the sink at every trail pose; the traction's `drift_of` passes ends 0. Same value as #113: a temporary check in `arrive` computed #113's loop (`old_drift_of`, sink only) beside the new `drift_of` in every replay of the traction test's 12 cases (60 arrivals) and asserted them equal: equal in all of them (0.0 x 36, 4.25e-5 x 8, 6.38e-5 x 4, 4.50e-4 x 8, 0.01444 x 4), traction passed; the check is removed. The traction's `ANCHOR_ROUNDING` is #113's, unchanged.

Mutations against the revised bound (the build fine, the intended assertion failing each time; each reverted and the file compared with the clean one):
- attribution, `reading.down` + 0.3 mm in `add_balance`: four of the four judged tests fail at their first row (e.g. 240 Hz x 8, 5 m/s: 0.37467158 against the model's 0.3743716, allowed 2.28e-6).
- attribution, + 3 um: three of the four fail (shipped sphere 0.3743746 against 0.3743716, allowed 2.28e-6; rates sphere, rates capsule); the settings sphere passes, its bounds (8.2e-6 and up at its rows) being above 3 um.
- traction (sink-only path), the anchor's lever + 0.3 mm in `check_traction`: `test_wheel_contact_traction` fails at its first gathering row (0.37463242 against 0.3743643, allowed 3.2e-5).
- traction, `drift_of` scaled by 0.1 (the drift's term cut): fails at the same row, 0.37433243 against 0.3743643, allowed 3.3e-6: the sink drift is load-bearing and the bound is tight there (departure 3.2e-5, half the drift 3.2e-5).
Full: `mise run box3d-test` 118 passed, 0 failed; `mise run test` 1009 passed, 0 failed; `mise run check` exit 0; `mise run fmt` clean. `Balance.slip` was dead (written, never read: the table's slip column is `spin_road`) and is removed.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning (correctness, test rig): a window mean summed in f32 over thousands of near-equal steps drifts by up to 2^-24 times the sum (1e-4 m for a 0.37 m lever over 4800 steps), rounding the same way each time (the 0.14 mm largest departure observed against the former, never derived 1 mm allowance); the other Balance sums (implied, thrust, manifold, torque) are still f32. refs: physics/wheel_contact_test.pmr#add_balance
- [ ] learning (correctness, Box3D): a capsule wheel's contact point is its axis end less the midpoint depth along the vertical (convex_manifold.c, hull-face-and-capsule), so its lever is exactly `R - (sink + x tilt) / 2`, x the end's offset along the axle (+-W/2): the rig's capsule axle tilts 0.7 to 7.4 mrad, up to 9.5 um in the lever; no second-order term when the ends, not the projected anchors, are used. Box3D's recycle keeps the anchors while the relative pose moves under 10 linear slops (physics_world.c:650-735). refs: physics/wheel_contact_test.pmr#lift_of
- [ ] backlog: `Balance.implied` and `Balance.thrust`, the two with idle-share assertions (the torque and the manifold's push are only printed), are f32 sums over the window too: a cancellation-aware audit of them, no regression shown.
- [ ] backlog: the traction check's `ANCHOR_ROUNDING` (8 half-ulps at 0.25 to 0.5 m, #113's) omits the ground-frame operations (origin at y = -1, heights to 1.375 m) that `LEVER_ROUNDING` counts; derive it the same way (the traction task's bound, left unchanged here).
- [ ] process: a panic stops a test at its first row; to see every row against a bound, list the rows non-failing first (an error to a println) and only then make the assert.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
