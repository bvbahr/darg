---
created: 2026-12-16
---

# B-DOUF736JFKFB5PXG Typed partial tuning overrides (D-XNEH4PPE6B2WOPZU) are not built; the tuning loader's Reader is where they attach

## Why
TODO: the need or problem, and who has it.

## Done-when
- A partial override of content/tuning.json is laid over the base and checked whole, naming a clashing key.

## Notes
S1 reads the file whole with every key known, which an override needs, but no mechanism exists. Build it with the drivable vehicle, on the `Reader` in src/sim/tuning.c3.
