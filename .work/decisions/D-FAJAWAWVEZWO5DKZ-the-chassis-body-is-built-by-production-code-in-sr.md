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
The hand-off is production code, create in src/sim/rigid_body, not test scaffolding: a dynamic body, a hull shape per box with the shape def's update-body-mass off, then the mass data set last. Tests outside sim reach it through a fixture module in sim. Each shape's density is the rigid's mass over the sum of box volumes.

## Why
The binding bounds a shape's density and checks the mass it would add, so a density near the real one passes; and if a Box3D update ran by mistake, the body would land near the right mass instead of far off. With every shape added with the update off, the order of shapes and mass data does not matter.

## Consequences
- S4 calls create rather than rewriting the hand-off.
