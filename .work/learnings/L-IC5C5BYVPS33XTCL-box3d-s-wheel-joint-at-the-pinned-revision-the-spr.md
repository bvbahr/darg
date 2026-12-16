---
date: 2026-12-16
read_if:
  - you build the wheel seam on Box3D wheel joints
  - you set wheel motors or wake bodies in Box3D
refs:
  - physics/binding_test.pmr#predicted_sag
  - physics/binding_test.pmr#test_a_sleeping_car_needs_waking_to_drive
---

# L-IC5C5BYVPS33XTCL Box3D's wheel joint at the pinned revision: the spring is the soft constraint on the reduced mass, the axes are as designed, and a sleeping car ignores motor setters

## Observation
- Travel measured 0.0570 m against 0.0570 m predicted from the reduced mass (the two inverse masses and the anchor's lever arm) and `m_eff (2 pi f)^2`; the spin motor reaches its target to 0.001 rad/s.
- The wheel slides along frame A's x and spins about frame B's z; a positive spin speed drives the car along +z when B's z is world +x.
- A settled car with sleep on is asleep, setting the motors does not wake it, and waking it makes them drive it.

## Why it matters
Correctness evidence for the Goose line's W design, Box3D's side only: its derivation holds at this revision, and the wheel seam must wake the car itself.
