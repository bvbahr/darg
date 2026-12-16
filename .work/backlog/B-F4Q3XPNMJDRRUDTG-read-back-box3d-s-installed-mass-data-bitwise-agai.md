---
created: 2026-12-16
---

# B-F4Q3XPNMJDRRUDTG Read back Box3D's installed mass data bitwise against the replay's prediction for every attach path

## Why
The replay returns only yes or no, so a test cannot check its prediction against what Box3D installs for hull, sphere, capsule and mesh attaches with the update on; a wrong prediction that happens to accept is unseen (L-TZDGHK2MIBRSVCAG).

## Done-when
- a test-only read-back compares mass, centre and inertia to the prediction for each shape kind, without widening the binding's public API

## Notes
TODO
