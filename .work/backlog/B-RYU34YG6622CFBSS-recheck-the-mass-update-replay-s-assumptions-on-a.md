---
created: 2026-12-16
---

# B-RYU34YG6622CFBSS Recheck the mass-update replay's assumptions on a Box3D bump, and lift the 4096-shape stack limit if a body needs it

## Why
The binding's f32 replays of Box3D's mass update (the determinant and b3InvertT) assume Box3D's -ffp-contract=off, and the shape list is held on the stack, so a body past 4096 shapes takes no more with the mass update on (D-PQ5SAHZVM73KPKU7). A submodule bump of build flags, or a body needing more shapes, breaks these quietly.

## Done-when
- a Box3D bump checklist names both, or a test fails on the flag change
- a caller needing more than 4096 shapes with the update on passes an allocator, or builds with it off

## Notes
TODO
