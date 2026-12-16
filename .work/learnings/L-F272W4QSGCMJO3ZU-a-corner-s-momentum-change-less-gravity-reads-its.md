---
date: 2026-12-16
read_if:
  - measuring a wheel's contact force on a rig
  - reading Box3D manifold impulses as force
refs:
  - physics/wheel_contact_test.pmr#wheel_impulse
---

# L-F272W4QSGCMJO3ZU A corner's momentum change less gravity reads its contact force exactly

## Observation
On the wheel contact rig the last sub-step's normal and friction impulses read zero in most steps, and Box3D's own estimate from the total normal impulse reads 10 to 27 % over the weight on flat ground. The corner's change of momentum less gravity's impulse reads the weight exactly.

## Why it matters
Until a per-sub-step measure exists (B-QOJYAXTBI3VQBXD5), a force figure on a rig comes from momentum, not from manifold impulses.
