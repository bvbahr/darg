---
status: accepted
date: 2026-12-16
read_if:
  - you build a dynamic body from assembled mass data
  - you test sim code from outside src/sim
refs:
  - src/sim/rigid_body.pmr#create
  - src/sim/rigid_body.pmr#mean_density
---

# D-FAJAWAWVEZWO5DKZ The chassis body is built by production code in src/sim, with a density that makes the boxes weigh the rigid's mass

## Context
S4 will build the 4x4's bodies; S2 had to prove that Box3D reads back the golden for the 742-box chassis. The import boundary (D-UNQS4ACRPKGABQ33) lets only src/sim reach the binding.

## Decision
The hand-off from assembled mass data to a Box3D body is production code in src/sim (`create`), not test scaffolding, so S4 builds the body the same way the test proved. The body's mass is the assembly's override, not Box3D's sum over shapes. Tests outside sim reach it through a fixture module in sim. Each shape carries a density at which the boxes would weigh the rigid's mass (`mean_density`).

## Why
The binding bounds a shape's density and checks the mass it would add, so a density near the real one passes; and if a Box3D update ran by mistake, the body would land near the right mass instead of far off (L-TZDGHK2MIBRSVCAG).

## Consequences
- S4 calls create rather than rewriting the hand-off.
