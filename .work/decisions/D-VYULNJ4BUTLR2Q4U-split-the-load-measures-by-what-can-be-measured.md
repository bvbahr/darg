---
status: accepted
date: 2026-12-16
read_if:
  - asserting dynamic wheel loads in W5
  - adding a per-wheel force or friction reading
refs:
  - src/sim/car.pmr#resultant
  - src/sim/wheel.pmr#suspension_estimate
---

# D-VYULNJ4BUTLR2Q4U Split the load measures by what can be measured

## Context
Box3D keeps no valid per-step contact force at the shipped sub-step count, and the wheel joint's own force call is wrong. A per-wheel load scaled to the resultant, or a friction shared out by Box3D's estimate, is no measure.

## Decision
The car's resultant comes from its momentum less gravity's impulse, split along the road's normal that the fixture supplies, and is unavailable when the chassis is touched or without a unit road normal. Each wheel's load is an estimate from its suspension with a `load_valid` flag, not scaled to the resultant. Per-wheel friction is unavailable. Quantitative braking is judged on the one-sub-step contact reference.

## Why
Only what can be derived or checked against the momentum is reported; the estimate's rolling bias cannot be derived from the spec, so claiming its newtons or shares would make a bound out of a measured figure.

## Consequences
W5 asserts the whole car's resultant, not per-wheel newtons. Per-wheel friction and a per-wheel load on a rolling car wait on the backlog items for Box3D's per-contact impulses.
