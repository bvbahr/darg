---
created: 2026-12-16
---

# B-3R53QSMWMZLH6HVY Recheck the mass-update replay's float assumptions on a Box3D bump

## Why
The binding's f32 replays of Box3D's mass update (the determinant and b3InvertT) assume Box3D's -ffp-contract=off (D-PQ5SAHZVM73KPKU7). A submodule bump that changes its build flags breaks them quietly.

## Done-when
- a Box3D bump checklist names the flag, or a test fails when it changes

## Notes
TODO
