---
phase: finalize
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - the whole car's resultant (load and friction) is read from its momentum, available only while the wheels alone touch anything, and agrees with the momentum within the check's bound on a rolling car
  - each wheel's load is an estimate from its suspension, its shares checked at rest, and only directionally in braking, with its newtons known to over-read on a rolling car; the quantitative braking check is the one-sub-step contact reference against Mah/L, within the derived budget
  - The merged pull request into pomar passed an astra review
---

# task/per-sub-step-impulse

## Purpose
W5 asserts dynamic wheel loads and friction, which needs a measure of each that is valid per step and not only at rest.

## Scope
In: the car's resultant per step, each wheel's load from its suspension, and `load_matches_the_momentum` as a gate.
Out: patching Box3D; a per-wheel friction (backlog).

## Context & constraints
Box3D stays pinned; its solver keeps no valid per-step impulse (Evidence).

### Origin
Promoted from backlog: B-QOJYAXTBI3VQBXD5 A per-sub-step normal-impulse measure that meets the momentum check

### Why
The estimate from `total_normal_impulse` is 26 % off the momentum on a rolling car, so a dynamic load bound on it would pass or fail on the measure.

### Done-when
- the whole car's resultant is read from its momentum, with a validity flag, and agrees with the momentum within the check's bound on a rolling car
- each wheel's load is an estimate from its suspension, its shares checked at rest, and only directionally in braking, with its newtons known to over-read on a rolling car; the quantitative braking check is the one-sub-step contact reference against Mah/L, within the derived budget
- per-wheel friction is not measured (backlog): Box3D keeps no valid per-contact friction

### Notes
`rest_fixture::load_matches_the_momentum` is the gate, on the box car (Goose: record only).


## Next
Review of the draft pull request into `pomar`; then finalize.

## Evidence
- Box3D keeps no valid per-step contact impulse (contact_solver.c): a sub-step applies the final relaxed running impulse, but the manifold keeps only the last sub-step's running impulse (`normal_impulse`, 0.0 on every step of a car rolling at 15 m/s) and `total_normal_impulse`, which adds the biased iterate after each solve and the relaxed one after each relax into one sum. Friction has the last sub-step's `friction_impulse` only, clamped by that sub-step's normal impulse, so it is as wrong. `b3Joint_GetConstraintForce` on a wheel joint is no way round: `b3GetWheelJointForce` (wheel_joint.c:362) adds `lowerSuspensionLimit`, a length, where the lower limit's impulse belongs.
- Reviews (astra) of the drafts: a per-wheel friction and load shared out of the momentum by Box3D's estimate is no measure, and neither is a load scaled to the resultant (`share_load`, removed: nothing needs per-wheel newtons, W5 asserts the whole car). The measures now: the car's resultant from its momentum less gravity's impulse (`car::resultant`), split along the road's normal that the fixture supplies (level ground, y, whichever way a slope tilts gravity), unavailable while the chassis is touched or without a unit road normal; each wheel's load an estimate (`wheel::suspension_estimate`: k x + c rate + the wheel's weight, from the spec's hertz, damping ratio and reduced mass, `load_valid` false within a millimetre of a stop); no per-wheel friction.
- The resultant against the momentum (an accounting identity, as a share of the weight's impulse, rolling box car 15 m/s, dropped 5 cm, windows of 6 steps): worst 1.5e-7 (bound 1e-5, from f32 rounding of the momentum); at rest 7.4e-8, and its load 16549.47 N against the weight 16549.47 N.
- On the 15 degree slope, handbraked, the resultant over the last second: the load's residual from M g cos 15 is 5.9e-8 and the friction's from M g sin 15 is -1.5e-7, both as shares of M g (absolute residuals over the weight, so the sin 15 term is not divided into), within +-1e-5, the bound being the car's speeds at the window's two ends over g T (M dv / T over the weight) plus the rounding bound.
- At rest, an estimate per wheel over its corner's sprung and tyre weight less one: -1.7e-4 to -2.0e-4 for the four, recorded as provisional. The derived part of the error budget (k dx + c d(dx/dt) + m_w da over the weight): arithmetic of the travel's reading 2.7e-6; the spring's steady state under the soft solver is exact (accumulated impulse m h w^2 x, so k x); the settling left after 5 s and the relax stage are not bounded from the spec, so no per-wheel gate is claimed. The gates stay DESIGN's: loads sum to the weight within 2 % (16546.4 N against 16549.5), front share 0.5052 against 0.5052 +- 1 %, travel within 20 % of the sag (0.0621 m).
- Braking, suspension estimate (W3.2, shipped sub-steps, steps in (0.3, 2.5] s): every step valid and positive; the front share rises over the static share by 0.1382. That is the whole gate (a directional diagnostic: above static). No band of it is claimed, because the estimate's rolling bias is not derivable from the spec and need not cancel in a share.
- Braking, contact reference (W3.2 and W3.3 at 240 Hz and one sub-step, where `normal_impulse / h` is the step's whole relaxed impulse; `scenario_fixture::reference_load` refuses any other count; it does not generalise to the shipped sub-step count). Front share of the contact load less Mah/L (with the deceleration along the horizontal of the whole car's momentum), against the sum of the omitted terms, each as a share of the weight and each with its reason (spin: each wheel body's absolute angular velocity about world x, not the joint's speed relative to the chassis which reads zero on a locked wheel that pitches, |d w| times I_w over T L; pitch: chassis inertia times |d pitch rate| over T L; relative: the bodies' angular momentum about the car's centre changing; vertical: |d p_y| over T W; lever: h / L from each step's own centre height and projected wheelbase against the nominal, weighted by that step's absolute longitudinal impulse over T W, so no sign of the deceleration is assumed; shift: the centre's largest distance from the nominal share along the instantaneous projected wheelbase; rounding). W3.2 (a = 5.377 m/s2, transfer 0.13834): difference 0.00244 within +-0.00678 (spin 0.00256, pitch 3.1e-5, relative 1.1e-4, vertical 6.0e-4, lever 0.00167, shift 0.00181, rounding 4e-8). W3.3 handbrake (a = 3.109, transfer 0.07998): difference 0.00192 within +-0.00490 (spin 0.00074, lever 0.00128, shift 0.00221). W3.3's rear lock is also gated on the one-sub-step trace over the reference window: 576 wheel readings (at least 518), surface 0.00083 of the road's speed (bound 0.05). The directional gate is strict: front share over static by 0.1382 (> 0). The omitted terms are worst-case sums, and the difference is a third to two fifths of them.
- The one sub-step control (probe, not kept): step 240 Hz with one sub-step at the shipped sub-step duration, so the manifold's `normal_impulse` over the sub-step covers the whole step. At 15 m/s each wheel's contact impulse over h is its static load (wheel 0 4181.1 N, wheel 2 4095.4 N, sum 16549.58 against the resultant 16549.58), while the suspension estimate reads 6218 and 6088 N (sum 24613, +49 %), travel 0.094 m, chassis 34 mm low, wheel velocity -0.77 m/s, vertical momentum drift 0.097 N s in 0.5 s (a sustained 0.283 M g would be 2300 N s). Speed 10 m/s: contact 4179.9 and 4094.0, estimate 4783 and 4692 (+14 %), travel 0.0717; 5 m/s: contact 4180.2 and 4094.6, estimate 4180.1 and 4094.6 (travel 0.0621, wheel velocity 6e-5); 0 m/s: equal within 0.1 %. The solver's relaxed impulse is right (it is the momentum's), the car does not accelerate, and k x over-reads with speed. Sweeping the step and sub-steps at 15 m/s (the spring's sum over the resultant, travel of wheel 0, wheel velocity): 60 Hz 4 sub-steps +28 % (0.0810 m, -0.84), 60 Hz 1 +266 % (0.238, -2.9), 60 Hz 8 +11 % (0.0695, -0.62), 120 Hz 2 +34 % (0.0853, -1.0), 240 Hz 1 +49 % (0.0944, -0.77), 240 Hz 4 +2.2 % (0.0636, -0.22). The over-read falls with the number of sub-steps and with the step rate, and does not depend on the sub-step duration alone (60 Hz 4 and 240 Hz 1 share it at 28 % and 49 %). It is not settled what applies the spring's force; hypotheses only: relaxation applies the spring again on the instantaneous velocity with the accumulated impulse after positions are integrated (solver.c:1283-1308, wheel_joint.c:675-694), a steady per-step cycle of the wheel's vertical velocity that the end-of-step velocity (-0.8 m/s) shows.
- The old `normalize` hazard (opposing contact normals) went with the shared normal; the analogues, `car::resultant_of` unavailable on a touched chassis or without a unit road normal, each tested, with a tilted road.
- `tools/pomar test src`: 624 passed (617 before); `physics/box3d.sh test`: 87 passed; W0 to W4 bounds unchanged and passing.

## Harvest
- [x] learning (L-AVTHOATPZEICXE2S, existing): Box3D keeps no valid per-step contact force: the manifold's `total_normal_impulse` sums the biased and relaxed iterates (26 % over the momentum on a rolling car), its `normal_impulse` is the last sub-step's (0 on a rolling wheel) and its friction is the last sub-step's, clamped by it; Take a force from the car's momentum less gravity.
- [x] learning (L-YRNVVLHQ2WIMWLGR): `b3GetWheelJointForce` (wheel_joint.c:359-372) is wrong: it adds `lowerSuspensionLimit`, a length, where `lowerSuspensionImpulse` belongs, adds the upper limit's impulse where it subtracts it, and takes its components in a stale order (the warm start at :545-552 is the reference); `b3Joint_GetConstraintForce` on a wheel joint is no source of a suspension's force.
- [x] learning (L-RMADK4UZQE2FMWVR): on a rolling car k x of the wheel joint is no force: at 15 m/s the springs read 28 % over the momentum (49 % with one sub-step, 2 % at 240 Hz with four) while the car's vertical momentum is steady and, with one sub-step, each wheel's relaxed contact impulse over h equals its static load; at 5 m/s and below they agree. Cause not established (hypothesis: the spring's second, relaxed application on the instantaneous velocity after positions integrate). Take a rolling wheel's load from nothing yet; the estimate's shares are checked only at rest and in steady straight braking.
- [x] decision (D-VYULNJ4BUTLR2Q4U): the measures are split by what can be measured: the car's resultant from its momentum less gravity, along the road's normal that the fixture supplies (unavailable when the chassis is touched, so W8's tub contact reads as unavailable, or without a unit road normal); each wheel's load an estimate from its suspension with `load_valid`, and no scaling of it to the resultant; per-wheel friction unavailable.
- [x] learning (L-RYTTODLW7RUPMK4I): where the world runs one sub-step, each wheel's contact `normal_impulse / h` is its load and the front share matches Mah/L within the stated terms in braking (W3.2 0.00244 of 0.00678, W3.3 0.00192 of 0.00490); it is a fixture reference only and does not generalise to the shipped sub-step count, where the manifold keeps the last sub-step's impulse (0 on a rolling wheel).
- [x] backlog (B-4BKEAF7RXPWUWORZ): validate the estimate's shares in cornering against M a_y h / t (side transfer) before anything relies on them there.
- [x] backlog (B-DWPES4RXZPP3XLWA): settle what applies the spring's force on a rolling car: with the one sub-step control kept as a diagnostic, vary the joint's hertz and the wheel's spin and read the per-step travel against the relaxed impulse.
- [x] backlog (B-I6VXXP66RXPTPQEV): per-contact relaxed impulses (what Box3D would need to keep per sub-step, and then per-wheel friction and a load in newtons without the suspension) need a Box3D change.
- [x] backlog (B-CHRC5TQQRS3PBMIH): a per-wheel friction measure (W3.3 distinguishes a locked rear from rolling fronts only by spin today).
- [x] backlog (B-GYIACCRNDLHBVBPU): why the last sub-step's impulse of a rolling wheel is zero (candidate: the anchor turns with the wheel for the separation but not for the impulse); a probe of the manifold's separation per sub-step on the rig.
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 measure from momentum, shared by Box3D's estimate; the check is a gate
- 2026-12-16 phase execute → finalize
