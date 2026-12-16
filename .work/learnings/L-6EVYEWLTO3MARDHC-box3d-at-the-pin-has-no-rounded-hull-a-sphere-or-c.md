---
date: 2026-12-16
read_if:
  - choosing a wheel contact shape
  - bumping the Box3D submodule
refs:
  - physics/box3d.pmr
---

# L-6EVYEWLTO3MARDHC Box3D at the pin has no rounded hull: a sphere or capsule is the only smooth wheel contact

## Observation
A Box3D hull at the pin carries no radius and b3ShapeDef has none; the shape types are capsule, compound, height field, hull, mesh and sphere, so nothing rounds a cylinder hull.

## Why it matters
A smooth wheel contact on Box3D is a sphere or a capsule, not a rounded cylinder; a later Box3D may add one, so this is checked again at a submodule bump.
