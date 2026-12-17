---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a probe on the rig records each sub-step's separation and normal impulse for a rolling wheel's contact points, at one and at four sub-steps
  - the cause of the zero last-sub-step impulse is shown by a test that fails when the cause is removed, or the candidate cause is ruled out with the figures that rule it out
  - L-AVTHOATPZEICXE2S is confirmed or corrected to match
---

# task/last-impulse

## Purpose
Show why a rolling wheel's contact point reads a zero normal impulse in the last sub-step, on the driven rig

## Scope
In: a probe in physics/wheel_contact_test.pmr that reads the sphere wheel's contact point after each sub-step of a step, on the rig's held corner (4 sub-steps at 60 Hz, 1 sub-step at 240 Hz, the shipped 8 at 240 Hz) and on a free sphere; the tests that hold the cause; the correction to L-AVTHOATPZEICXE2S as a Harvest line.
Out: any change to Box3D's sources or the binding (the probe reads only what the binding has); the driven rig; what the sim should read instead of the manifold's impulse (D-VYULNJ4BUTLR2Q4U already chose).

## Context & constraints
Box3D prepares a step's contacts once (anchors rA, rB fixed at the step's start) and the solver reads each sub-step's separation from the bodies' accumulated move with the anchor turned by the body's accumulated rotation (contact_solver.c, b3SolveContacts_Convex). The binding already hands out `separation`, `normal_impulse`, `total_normal_impulse` and the anchors; a sub-step's state is read by running the step with only its first k sub-steps at the whole step's sub-step length (Box3D stores nothing between sub-steps), so no binding change was needed.

### Origin
Promoted from backlog: B-GYIACCRNDLHBVBPU Why the last sub-step impulse of a rolling wheel is zero

### Why
Tests and the sim read a wheel's load some other way because the manifold's last-sub-step impulse reads zero on a rolling wheel (L-AVTHOATPZEICXE2S, L-RYTTODLW7RUPMK4I); the cause was a candidate only, so the record could mislead a reader who builds on it.

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
Candidate, untested: the anchor turns with the wheel for the separation but not for the impulse. A probe of the manifold's separation per sub-step on the rig would settle it.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
Order of work, said plainly (a deviation from the rule that disproofs come before measuring): one exploratory run, a probe that printed the figures, came first, to see whether the candidate could be read at all, and the figures it gave were in view when the claims below were written. The equations, the float scale and the existing 1 % budget give the bounds, not the figures, but the claims were not predeclared blind. The review's later fixes (the replay's sensitivity, the every-row load check, the signed-gap and one-sub-step mutations, the absolute lift control, the manifold count check) were predeclared below before they were run.

What would disprove each claim, and where each bound comes from:

- Law (`check_law`, rig and free sphere, every sub-step): in the relax pass (no bias) the solver's impulse change is -m (vn + s/h) when s > 0 (speculative) and -m vn when s <= 0, clamped at an accumulated 0, and the contact is the last constraint the pass solves on a wheel against static ground (static contacts get the later graph colours, constraint_graph.c:115-145, after the dynamic-dynamic joints, 216-240). So a loaded point (accumulated impulse above 0, not clamped) leaves the wheel's speed at the anchor into the ground at exactly max(s, 0)/h, and an unloaded point (clamped) at no more than that. Disproved by: any loaded point whose approach speed differs from max(s,0)/h by more than the speed a separation error of SEPARATION_RESOLUTION makes over h, or any unloaded point approaching faster than allowed. SEPARATION_RESOLUTION = 2 micrometres is from float resolution (ulp 3e-8 at the 0.4 m hub height, 1e-7 of the 0.4 m lever for the turn's quaternion); the factor of 20 over it is a safety factor chosen by judgement, not an error bound shown by measurement. The separation s is worked out from the manifold's start separation, the hub's move and the anchor turned by the wheel's turn since the step began, which is how the solver reads it; if the candidate were wrong (the anchor did not turn for the separation) the check on a loaded point would miss by the lift (millimetres, 0.3 m/s and more at h = 1/240).
- Headline (rig, >= 15 m/s, more than one sub-step): the last sub-step's impulse is exactly 0 while the wheel is on the ground (true separation < 0) and the solver reads the point above it (> 0). Disproved by a loaded last sub-step, a solver separation at or under 0 (the signed-gap assertion, which is separate evidence that the wheel is grounded while the solver reads it above the ground), or a wheel off the ground. A positive separation does not by itself force a zero impulse (the clamp depends on the approach speed and the accumulated impulse: sub-step 2 at 60 Hz x 4 reads +1.3 mm and is loaded), so the claim is only that a zero follows in the cases measured, and the cause is stated as the lift putting the point where the relax pass can take its impulse off.
- Load (rig, every sub-step of the one-sub-step settings at any speed, and every sub-step of every setting at 1 m/s; one helper, `check_load`): the point's impulse after the sub-step is the weight impulse (chassis point's and wheel's weight times h) within 1 %. Derivation: with one sub-step the final accumulated impulse is the whole step's contact impulse, which at steady state is the weight's; at 1 m/s the lift is below the sink so each sub-step carries the weight. The 1 % is the budget the flat-ground mean force is already held to (check_scene). Disproved by any checked row outside 1 %. Only these rows are claimed; no speed threshold is claimed, since four sampled speeds do not give one.
- Cause removed (free sphere, same speed, same turn per step, spin about the axle against about the vertical): a sphere turning on the spot turns its anchor on its own axis, so the separation the solver reads does not lift and the last sub-step carries the sphere's weight impulse within 1 %; the rolled sphere's reads zero. The lift control is the absolute lift of the turned sphere against the rolled one's, within 1 % of it: the 1 % is not a force budget but the size of the effect the control is allowed to leave, and means the vertical turn explains at most a hundredth of the lift the rolled sphere shows (geometry gives none, as the anchor is on the axis; the residue is the axis's tilt). Disproved by a nonzero rolled impulse, a turned impulse off the weight impulse by 1 % or more, or an absolute lift difference above 1 % of the rolled one's (so a large negative lift fails too), or a turned separation the solver reads above the ground.
- Determinism (`trace`): every run begins the step from the same manifold, so the start separation agrees to the bit. Disproved by any difference.
- Replay's rounding sensitivity (`test_wheel_contact_last_impulse_replay`): Box3D computes the sub-step length as the step's time over its sub-steps but its inverse as the sub-step count times the step's inverse (physics_world.c:1102-1124), so a prefix run of k sub-steps differs from the whole step's first k sub-steps by float rounding of about 1e-7 relative (the review found 240 against 239.999985 for k = 3 at 60 Hz x 4). The replay is a numerical reconstruction, not an exact one. The claim: a relative change of 1e-6 in the prefix's time step (ten times that rounding) moves no read's impulse by more than 1 % of the weight impulse, flips no zero to a load or the reverse, and moves no solver separation by more than SEPARATION_RESOLUTION; the bound for the impulse is the load budget, the one for the separation the law's. Where the rows are close to the clamp this could fail: it is disproved by any such change, and the derived solve-pass impulses are quoted only to that precision. Checked at 1 and 15 m/s, at 60 Hz x 4 and 240 Hz x 8.
- Probe's lookup: the manifold count of the contact is checked before the manifold is read (an empty contact fails with its own message instead of the binding's range check).

Probe and tests (physics/wheel_contact_test.pmr; `mise run box3d-test -- --run last_impulse -v` prints the tables): `test_wheel_contact_last_impulse_rig` reads the held sphere corner after every sub-step at 1, 5, 15 and 30 m/s for 60 Hz x 4, 240 Hz x 1 and 240 Hz x 8 sub-steps; `test_wheel_contact_last_impulse_free_sphere` rolls and turns a free sphere at 15 m/s. Both pass, and the law holds on every sub-step read (52 on the rig, 4 on the free sphere).

What the rig's rows say (15 m/s, impulse is the point's after the sub-step, N s; separations in mm):
- 60 Hz x 4: impulse 43.0, 25.9, 0, 0; the solver reads -16.4, +1.3, +25.9, +57.7 while the wheel's true separation stays -21.8, -19.9, -21.2, -24.8 (the hub is back at its start height at the step's end). The lift (solver less true) is 5.3, 21.2, 47.2, 82.4 mm for turns of 0.17 to 0.69 rad. The wheel approaches the ground at 0.31 m/s in sub-step 2 (exactly 1.3 mm over h, a loaded point cut to the allowed speed) and at 0.93 and 0.84 m/s in sub-steps 3 and 4 with nothing holding it (the solver allows 6.2 and 13.8 m/s).
- 240 Hz x 8: impulse 5.9, 2.4, 2.3, 2.3, 2.2, 2.2, 0, 0; the solver reads -3.2 ... -0.3 then +0.8 and +1.9 while the true separation is -3.3 to -3.2 throughout.
- 240 Hz x 1 (the L-RYTTODLW7RUPMK4I setting): the solver reads +3.2 mm after the one sub-step and the relax cut the solve pass's 30.9 N s to 17.24 N s, which is the weight impulse (4137.6 N / 240): the wheel then approaches at exactly the 0.774 m/s the separation allows, so the point is loaded and reads the whole step's load. With more sub-steps no sub-step reads the whole step's.
- 1 m/s: the lift is under 0.4 mm at every sub-step, the solver reads the wheel on the ground and every sub-step's impulse is the weight impulse within 1 % (17.28 of 17.24 N s at 240 Hz x 1, 2.166 of 2.155 at 240 Hz x 8).
- 5 m/s: the last sub-step is zero at 60 Hz x 4 and loaded at 240 Hz x 8 (lift 0.58 mm against 1.26 mm of sink). Two settings at one speed do not make a threshold law, and none is claimed.
- Free sphere, same speed and the same turn per step (0.666 rad at 60 Hz x 4, 0.167 rad at 240 Hz x 8): rolled, the last sub-step's impulse is 0 and the solver reads +71.2 mm (+4.0 mm) over a true -6.4 mm (-1.2 mm), a lift of 77.6 mm (5.2 mm); turned about the vertical, the impulse is 1.087 N s (0.136 N s), the sphere's weight impulse, and the lift is 0.03 mm (0.00 mm).

Mutations (each run, the intended assertion fails, not the build; every one taken out afterwards, and the suite passes without them):
- The solver's separation worked out without the anchor's turn (`moved` = the hub's move only): `check_law` fails at 5 m/s, 60 Hz x 4, sub-step 3 ("the loaded point's bodies approach at 0.2237 m/s, the separation -0.0043 m allows 0.0 m/s", tolerance 0.00048 m/s) and on the free sphere. The model without the turn misses the solver's own behaviour by 0.22 m/s against a bound of 0.00048 m/s (a factor of about 470), so the turn is needed to explain the loaded points.
- The wheel's spin set to zero each step (the cause taken out of the rig): the headline assertion fails at 15 m/s, 60 Hz x 4 ("the last sub-step's impulse is 9.23269 N s").
- The weight impulse taken from the chassis point's mass alone (a 6 % error): the load assertion fails at 1 m/s, 60 Hz x 4 (17.28 against 16.15 N s, bound 0.16 N s). With the 1 m/s rows left out of the check, the same mutation fails the one-sub-step rows alone, at 1 m/s, 240 Hz x 1, sub-step 1 (17.283 against 16.152 N s).
- The headline's signed-gap clause reversed (`last.solver < 0.0`): it fails alone at 15 m/s, 60 Hz x 4 ("the wheel is -0.0248 m from the ground and the solver reads 0.0577 m"); the impulse clause before it passed.
- The replay's nudge raised from 1e-6 to 5 % (the sensitivity test's own power): it fails at 1 m/s, 60 Hz x 4, sub-step 1 (impulse 17.35 to 17.93 N s, bound 0.17).
- The free sphere turned about the axle like the rolled one: the turned impulse assertion fails (0 against 1.087 N s); with that assertion loosened to 10 times, the lift assertion fails (77.6 mm against a bound of 0.78 mm).
- A run whose warm-up differs by one step with the sub-step count: `trace`'s start-separation equality fails.
- Not mutated: the turned sphere's signed-gap and absolute-lift assertions as separate defects (the cause-removed mutation, spinning it about the axle, fails the impulse assertion before them), and the manifold-count check (no fixture has another count).
- Replay sensitivity, as measured: with the nudge of 1e-6 relative in the prefix's time step (the review's rounding was 6e-8), no impulse moved by more than 1 % of the weight impulse, no zero changed, and no separation moved by more than 2 micrometres, at 1 and 15 m/s, 60 Hz x 4 and 240 Hz x 8. So the derived solve-pass impulses hold to that precision, and no sharper.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: (correction of L-AVTHOATPZEICXE2S, Observation) A manifold point's `normal_impulse` is the last sub-step's, and on a wheel that turns fast enough it reads zero because of the anchor: Box3D fixes a point's anchors at the step's start and applies impulses at them, but reads each sub-step's separation with the anchor turned by the body's accumulated turn, so a turning wheel lifts the point as the solver reads it (lever times one less the cosine of the turn, 5 to 82 mm at 15 m/s) while the wheel has not left the ground. Once the solver reads it above the ground the point is speculative: the relax pass can let the wheel approach at the separation over h and take off the impulse, down to zero when that is all it held, and the following sub-steps start from zero in the cases measured (a positive separation alone does not force a zero: sub-step 2 at 60 Hz x 4 reads +1.3 mm and is loaded). At 1 m/s every sub-step of the three settings carries the weight impulse; no speed threshold is claimed. refs: physics/wheel_contact_test.pmr#test_wheel_contact_last_impulse_rig, physics/wheel_contact_test.pmr#test_wheel_contact_last_impulse_free_sphere. Keep the rest of the record: the total over the step and the friction impulse remarks stand (not re-measured here).
- [ ] learning: (addition to L-RYTTODLW7RUPMK4I) At one sub-step the point is read as speculative too (+3.2 mm at 15 m/s, 240 Hz), but the one sub-step's relax cut leaves the wheel approaching at exactly the allowed speed and the accumulated impulse at the weight impulse, so the load reads; with several sub-steps the sub-step's own impulse is not the step's. refs: physics/wheel_contact_test.pmr#test_wheel_contact_last_impulse_rig.
- [ ] learning: A sub-step's state can be reconstructed through the binding as it is, numerically and not exactly: run the world's step with only its first k sub-steps at the whole step's sub-step length (`step_first`), from a deterministic replay, and read the manifold and the bodies; Box3D stores nothing between sub-steps and needs no new binding call. The prefix differs from the whole step by float rounding (Box3D's inverse sub-step length is the count times the step's inverse) and omits the whole-step angular caps, restitution and continuous collision, so it holds where those are inert (here: fast rotation allowed, zero restitution) and with its sensitivity checked (`test_wheel_contact_last_impulse_replay`). FFI/separation dimension: pomar reads Box3D's solver by its public step, not by its sources. refs: physics/wheel_contact_test.pmr#step_first.
- [ ] learning: (candidate for the L-DLDEIM7MAO5ODURB record, untested as the slip's cause) The hub's sink grows with the roll in a step through the same lift: a free sphere turning about the vertical sinks 0.08 mm at 60 Hz x 4, 15 m/s, a rolling one 6.4 mm at the step's end (1.2 mm at 240 Hz x 8), and the rig's corner 3.3 mm at 240 Hz x 8 against 1.1 mm with the spin held at zero. refs: physics/wheel_contact_test.pmr#test_wheel_contact_last_impulse_free_sphere.
- [ ] backlog: Does the lift cost the car its traction? Box3D clamps the friction impulse by the same pass's normal impulse (contact_solver.c, `friction * totalNormalImpulse`), so a sub-step whose relax pass reads a zero normal impulse carries no friction either; at 15 m/s on 60 Hz x 4 that is the last two of four sub-steps. Measure the tangent impulse per sub-step with `step_first` and the drive's thrust against it; it may bear on the driven rig's slip (L-DLDEIM7MAO5ODURB) and on braking.
- [ ] backlog: Contact recycling (contact_recycle_distance 0.05 m, world setting) keeps older anchors and rotates only the separation; not read here (the rig at 15 m/s moves 0.06 m a step at 240 Hz, over the recycle distance), so whether it adds a lift at slower speeds is open.
- [ ] process: `where` and `none` are pomar keywords and an interpolated String needs a buffer (`fmt(mut allocator, ...)`) except inside assert and println: a failure label is passed as a struct of its parts (`Where`), not built as a String.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
