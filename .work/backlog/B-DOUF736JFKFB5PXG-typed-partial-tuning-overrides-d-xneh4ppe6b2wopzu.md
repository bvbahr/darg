---
created: 2026-12-16
---

# B-DOUF736JFKFB5PXG Typed partial tuning overrides (D-XNEH4PPE6B2WOPZU) are not built; the tuning loader's Reader is where they attach

## Why
A designer or mod should override part of the tuning without editing the base file, so a later change to the base is not frozen into a copy (the typed-moddability pillar).

## Done-when
- A partial override of content/tuning.json is laid over the base and checked whole. An unknown or duplicate key is refused by its dotted name; replacing a value the base already holds is the intended use and is allowed.

## Notes
S1 reads the file whole with every key known, which an override needs, but no mechanism exists. Build it with the drivable vehicle, on `src/sim/content.c3#Reader` and `src/sim/tuning.c3#parse`.
