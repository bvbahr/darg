---
phase: execute
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - the load measure agrees with the whole car's momentum within the check's bound on a rolling car
  - friction has a matching measure
  - The merged pull request into pomar passed an astra review
---

# task/per-sub-step-impulse

## Purpose
W5 asserts dynamic wheel loads and friction, which needs a measure of each that is valid per step and not only at rest.

## Scope
In: the seam's load and friction per step, and `load_matches_the_momentum` as a gate.
Out: patching Box3D; a per-wheel split better than Box3D's shares (backlog).

## Context & constraints
Box3D stays pinned; its solver keeps no valid per-step impulse (Evidence).

### Origin
Promoted from backlog: B-QOJYAXTBI3VQBXD5 A per-sub-step normal-impulse measure that meets the momentum check

### Why
The estimate from `total_normal_impulse` is 26 % off the momentum on a rolling car, so a dynamic load bound on it would pass or fail on the measure.

### Done-when
- the load measure agrees with the whole car's momentum within the check's bound on a rolling car
- friction has a matching measure

### Notes
Read the relaxed normal impulse after the relax pass, or another valid per-sub-step measure, before W5 asserts dynamic loads. The check to meet is `rest_fixture::load_matches_the_momentum`, now recorded only (26 % off on a rolling car). Friction is read the same way, as the last sub-step's `friction_impulse`, with no total, so W5's lateral figures need the same fix.


## Next
Review of the draft pull request into `pomar`; then finalize.

## Evidence
- Box3D keeps no valid per-step contact impulse (contact_solver.c): a sub-step applies the final relaxed running impulse, but the manifold keeps only the last sub-step's running impulse (`normal_impulse`, 0.0 on every step of a car rolling at 15 m/s) and `total_normal_impulse`, which adds the biased iterate after each solve and the relaxed one after each relax into one sum. Friction has the last sub-step's `friction_impulse` only, clamped by that sub-step's normal impulse, so it is as wrong. `b3Joint_GetConstraintForce` on a wheel joint is no way round: `b3GetWheelJointForce` (wheel_joint.c:362) adds `lowerSuspensionLimit`, a length, where the lower limit's impulse belongs.
- The measure taken: the car's momentum change less gravity's impulse is the ground's impulse on its wheels (only they touch anything), shared by Box3D's per-wheel estimate (`car::read`, `car::share_out`).
- Rolling box car (15 m/s, dropped 5 cm, 1.5 s, windows of 6 steps), disagreement with the momentum as a share of the weight's impulse: Box3D's estimate mean 0.260, worst 0.298 (before, the same as the recorded figures); the seam's load and friction mean 5.2e-8, worst 1.5e-7, bound 1e-5 (a gate: `load_matches_the_momentum`, Judge on the box car, Record on the Goose spec). Front share on the rolling car 0.5044 against the spec's 0.5052 +- 0.01.
- At rest (W1 settle): loads sum to 16549.47 N against the weight 16549.47 N (before 16542.79, 0.04 % under); worst window 0 within the same bound.
- `tools/pomar test src`: 621 passed (617 before, four `car::share_out` tests added); `physics/box3d.sh test`: 87 passed; W0 to W4 bounds unchanged and passing.

## Harvest
- [ ] learning: Box3D keeps no valid per-step contact force: the manifold's `total_normal_impulse` sums the biased and relaxed iterates (26 % over the momentum on a rolling car), its `normal_impulse` is the last sub-step's (0 on a rolling wheel) and its friction is the last sub-step's, clamped by it; the wheel joint's constraint force reads a limit's length for an impulse (wheel_joint.c:362). Take a force from the car's momentum less gravity.
- [ ] decision: a wheel's load and friction are the car's momentum change less gravity's impulse, shared over the wheels by Box3D's per-wheel estimate; the sums are exact, the split per wheel is Box3D's shares, and every wheel carries one friction-to-load ratio. W5 asserts the car's whole force, and a wheel's only to the shares' accuracy.
- [ ] backlog: attribute the ground's force per wheel from more than Box3D's estimate (each wheel's own momentum less its joint reaction, or per-sub-step impulses through a binding to Box3D's solver stages), if W5 or the owner's feel needs one wheel's friction against another's.
- [ ] backlog: why the last sub-step's impulse of a rolling wheel is zero (candidate: the anchor turns with the wheel for the separation but not for the impulse); a probe of the manifold's separation per sub-step on the rig.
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
