---
created: 2026-12-16
---

# B-M2ZORRAUOBJSWMKJ Rear brake balance: does skelly's model lock the lighter rear too

## Why
Skelly's 850 N m rear brake locks the 4x4's lighter rear wheel, the rear left, in a full stop from 15 m/s, at 60 Hz and at the game's step: its grip in the dive is 811 N m (theory::rear_grip_torque). W3.2 asserts that as measured. Whether skelly's own raycast model locks it too decides whether darg's brake balance is skelly's or a darg artefact.

## Done-when
- Skelly's model is run on the same stop and darg's brake balance matches it, or the difference is explained

## Notes
