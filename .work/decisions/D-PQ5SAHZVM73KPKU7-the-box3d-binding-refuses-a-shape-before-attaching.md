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
Each shape call bounds size and density first. With the shape def's `update_body_mass` on, which is the default, it then replays `b3UpdateBodyMassData` over the shapes as Box3D lists them with the new one at the head, each read from Box3D (`b3Body_GetShapes`, the shape's type and density), in the same order and precision, and refuses the shape before Box3D sees it unless every intermediate is finite and the tensor it installs is symmetric and exactly positive semi-definite, its f32 determinant not negative and its installed inverse positive semi-definite. A shape on a static or kinematic body skips the replay, and one of density 0 adds nothing to it. With `update_body_mass` off Box3D works nothing out, so only the shape's own numbers are judged, and `set_mass_data` is checked on its own (it never recomputes from shapes).

## Why
Bounding properties one at a time kept missing an intermediate Box3D forms (L-BGCBYZ5BKXKDSMUQ). Attaching and undoing leaves the body's centre and velocity changed, because Box3D does not restore them. Leaving shapes unchecked lets one bad content value break a run silently.

## Consequences
- A new shape-creating call goes through the same prediction.
- A Box3D bump that changes the mass update means re-reading it against the replay.
- The replay is Box3D's own recomputation, not the binding's running aggregate, so no total differs from Box3D's by rounding any longer: that accepted limit of the first version is gone. The assert after attaching stays as a guard.
- It reads every shape on the body, so n shape calls with the mass update on cost n^2/2 reads in all, as Box3D's own updates do, and it keeps the list on the stack: a body of 4096 shapes takes no more with the mass update on (`MAX_SHAPES_WITH_MASS_UPDATE`). A body built with the update off (the assembled 4x4's chassis, 742 shapes) pays none.
- The largest sphere and cylinder at maximum density fit only on a static body.
