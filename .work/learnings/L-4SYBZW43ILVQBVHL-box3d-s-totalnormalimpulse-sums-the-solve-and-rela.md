---
date: 2026-12-16
read_if:
  - reading contact impulses or forces from Box3D
refs:
  - physics/box3d.pmr
---

# L-4SYBZW43ILVQBVHL Box3D's totalNormalImpulse sums the solve and relax passes, and a speculative point can push

## Observation
A manifold point's totalNormalImpulse accumulates the solve and relax passes; Box3D halves it as its force estimate, which is not an exact double count. A speculative point can deliver impulses too, so a total above zero is a push, not proof of touching.

## Why it matters
A loaded-contact count or a contact force read from the binding must use the same predicate and say it is Box3D's estimate.
