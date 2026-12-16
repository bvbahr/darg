---
status: accepted
date: 2026-12-16
read_if:
  - you add a shape-creating call to the Box3D binding
  - you wonder why a shape was refused
refs:
  - physics/box3d.pmr#body_takes_mass
  - physics/box3d.pmr#MAX_DENSITY
---

# D-PQ5SAHZVM73KPKU7 The Box3D binding refuses a shape before attaching it, by replaying Box3D's own mass arithmetic

## Context
The simulation reaches Box3D only through the binding (D-UNQS4ACRPKGABQ33). A shape whose size, density or hull makes the body's mass, inertia, centre or velocity non-finite poisons the whole world without an error, and Box3D does not refuse it. The threat model is accidental reach and pomar bumps, not hostile input.

## Decision
Each shape call bounds size and density first. It then predicts the body's mass data the way Box3D will compute it, in the same order and precision, and refuses the shape before Box3D sees it unless every intermediate is finite. A shape on a static or kinematic body, and a massless one, skips the prediction.

## Why
Bounding properties one at a time kept missing an intermediate Box3D forms (L-BGCBYZ5BKXKDSMUQ). Attaching and undoing leaves the body's centre and velocity changed, because Box3D does not restore them. Leaving shapes unchecked lets one bad content value break a run silently.

## Consequences
- A new shape-creating call goes through the same prediction.
- A Box3D bump that changes the mass update means re-reading it against the replay.
- A total within rounding of the f32 limit can differ from Box3D's own sum order. The assert after attaching catches that loudly, and that is accepted.
- The largest sphere and cylinder at maximum density fit only on a static body.
