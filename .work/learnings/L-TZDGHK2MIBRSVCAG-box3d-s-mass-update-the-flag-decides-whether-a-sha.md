---
date: 2026-12-16
read_if:
  - you set a body's mass data or attach a shape to a body that has an override
  - you change the binding's mass replay
refs:
  - physics/box3d.pmr#body_takes_mass
  - src/sim/mass_hand_off_test.pmr
---

# L-TZDGHK2MIBRSVCAG Box3D's mass update: the flag decides whether a shape added after an override replaces it, and a call that adds nothing still recomputes

## Observation
- With every shape added with the update off, the order of shapes and mass data does not matter, since setting mass data clears the dirty mark; a shape added after the override with the update on recomputes from all shapes and drops it (shape.c at the pin), and the 4x4's chassis shows both controls through the binding.
- A call that attaches a shape of no mass still recomputes with the update on, and a mesh does too, so every attach path needs the replay.
- Box3D's only assert on an inertia is a non-negative determinant, so an indefinite tensor such as diag(-1,-1,1) is installed and zeroes a contact's effective mass (contact_solver.c).
- A prediction kept as the previous result plus the new shape drifts from what Box3D computes from all shapes; read the list Box3D holds and replay its recomputation. A cheap regression for a replay branch is two shapes that overflow together only when the listed one counts with its real mass.

## Why it matters
These are why the binding's checks sit where they do (D-PQ5SAHZVM73KPKU7) and why the hand-off builds with the update off. Complements L-BGCBYZ5BKXKDSMUQ.
