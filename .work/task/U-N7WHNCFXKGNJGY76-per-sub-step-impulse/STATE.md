---
phase: execute
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - the whole car's resultant (load and friction) is read from its momentum, available only while the wheels alone touch anything, and agrees with the momentum within the check's bound on a rolling car
  - each wheel's load is read from its suspension and validated against the static shares, Mah/L's braking transfer and the resultant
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
- each wheel's load is read from its suspension and validated against the static shares, Mah/L's braking transfer and the resultant
- per-wheel friction is not measured (backlog): Box3D keeps no valid per-contact friction

### Notes
`rest_fixture::load_matches_the_momentum` is the gate, on the box car (Goose: record only).


## Next
Review of the draft pull request into `pomar`; then finalize.

## Evidence
- Box3D keeps no valid per-step contact impulse (contact_solver.c): a sub-step applies the final relaxed running impulse, but the manifold keeps only the last sub-step's running impulse (`normal_impulse`, 0.0 on every step of a car rolling at 15 m/s) and `total_normal_impulse`, which adds the biased iterate after each solve and the relaxed one after each relax into one sum. Friction has the last sub-step's `friction_impulse` only, clamped by that sub-step's normal impulse, so it is as wrong. `b3Joint_GetConstraintForce` on a wheel joint is no way round: `b3GetWheelJointForce` (wheel_joint.c:362) adds `lowerSuspensionLimit`, a length, where the lower limit's impulse belongs.
- Review (astra) of the first draft: a per-wheel friction and load shared out of the momentum by Box3D's estimate is no measure (a locked rear against rolling fronts would show one ratio; four equal shares would pass the closure). The measures now: the car's resultant from its momentum less gravity's impulse (`car::resultant`), unavailable while the chassis is touched or gravity is zero; each wheel's load from its suspension (`wheel::suspension_load`: k x + c rate + the wheel's weight, from the spec's hertz, damping ratio and reduced mass, flagged `load_valid` off the stops); no per-wheel friction.
- The resultant against the momentum (an accounting identity, as a share of the weight's impulse, rolling box car 15 m/s, dropped 5 cm, windows of 6 steps): worst 1.5e-7 (bound 1e-5); at rest 7.4e-8, and its load 16549.47 N against the weight 16549.47 N.
- At rest, each wheel's suspension load against its corner's sprung and tyre weight (`STATIC_LOAD_SHARE` 0.5 %): front 4179.4 and 4179.3 N against 4180.1, rear 4093.9 and 4093.8 against 4094.6 (within 0.02 %); the four sum to 16546.4 N against 16549.5 (0.02 % under); front share 0.5052 against the spec's 0.5052. Travel 0.0621 m against the sag.
- Rolling, the suspensions over-read: summed over the resultant's load, +28.3 % (worst 28.3 %) at 15 m/s, +14 % at 5 m/s, travel 0.081 m against 0.062 at rest, so the shares hold and the newtons do not (the contact's push-out acts in the biased solve stage and relax takes it back, as the Box3D estimate is 26 % over, the same cause); recorded, not gated. `car::share_load` gives the resultant's load shared by these. Front share on the rolling car 0.5062 against the spec's 0.5052 +- 0.01.
- Braking (W3.2, the box car at full pedal from 15 m/s, mean over 0.3 s to 2.5 s): the front axle's share of the loads 0.6435 against the Mah/L transfer's 0.6454 (`front_load_braking` at the measured deceleration), bound 0.03 of the weight; the transfer is 0.140 of the weight, so equal axles (0.505, off by 0.14) and swapped axles (0.365, off by 0.28) fail it; the test checks the bound is under half the transfer.
- The old `normalize` hazard of the first draft's shared normal (opposing contact normals) is gone with it; the analogue is `car::resultant_of` and `share_load` returning unavailable with a touched chassis, zero gravity, an unavailable resultant or no suspension reading, each tested.
- `tools/pomar test src`: 627 passed (617 before); `physics/box3d.sh test`: 87 passed; W0 to W4 bounds unchanged and passing.

## Harvest
- [ ] learning: Box3D keeps no valid per-step contact force: the manifold's `total_normal_impulse` sums the biased and relaxed iterates (26 % over the momentum on a rolling car), its `normal_impulse` is the last sub-step's (0 on a rolling wheel) and its friction is the last sub-step's, clamped by it; Take a force from the car's momentum less gravity.
- [ ] learning: `b3GetWheelJointForce` (wheel_joint.c:359-372) is wrong: it adds `lowerSuspensionLimit`, a length, where `lowerSuspensionImpulse` belongs, adds the upper limit's impulse where it subtracts it, and takes its components in a stale order (the warm start at :545-552 is the reference); `b3Joint_GetConstraintForce` on a wheel joint is no source of a suspension's force.
- [ ] learning: a rolling car sits deeper on its springs than the force it carries (travel 0.081 m against 0.062 at rest at 15 m/s; k x reads 28 % over the momentum, 14 % at 5 m/s): the contact's push-out is in the solver's biased stage and relax takes it back. A suspension's reading holds as shares between wheels (validated at rest and against Mah/L under braking), and in newtons only at rest.
- [ ] decision: the measures are split by what can be measured: the car's resultant from its momentum less gravity (flagged unavailable when the chassis is touched, so W8's tub contact reads as unavailable); each wheel's load from its suspension, shared out to the resultant's newtons by `car::share_load` where a rolling car's newtons are wanted; per-wheel friction unavailable.
- [ ] backlog: per-contact relaxed impulses (what Box3D would need to keep per sub-step, and then per-wheel friction and a load in newtons without the suspension) need a Box3D change.
- [ ] backlog: a per-wheel friction measure (W3.3 distinguishes a locked rear from rolling fronts only by spin today).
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
