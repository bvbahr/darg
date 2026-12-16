---
date: 2026-12-16
read_if:
  - you write or review a reader of GLB, JSON or other foreign files
refs:
  - src/model/glb.c3
  - src/sim/vehicle/assembly.c3
  - src/sim/vehicle/vehicle.c3
---

# L-ZI5HFOGA2JNAODNN Review of S2's readers found five distinct faults of foreign-file readers

## Observation
Review found these faults in the GLB reader and the assembly's lookups, each with its own failure mode:
- A crash: a reader that tests an optional member and then reads its text must treat an absent member as absent, not as empty. An unnamed node crashed it.
- Silent acceptance: an alignment is held on each offset that adds into a position as well as on their sum, since a view's offset can hide an accessor's.
- Wrong refusal of valid input: an f32 tolerance on a mesh's agreement after its placement depends on the placement's scale, so it rejects valid meshes far from the origin (`src/model/glb.c3`).
- Silent misreading: a lookup by id refuses a key given twice in every element it scans, since the second may be the one asked for.
- A lost diagnostic: a refusal message has a fixed buffer, so a diagnostic built from input of unbounded length, such as a support cycle, loses what it names unless it is cut deliberately (`src/sim/vehicle/vehicle.c3`).

## Why it matters
Each needed its own test, so a reader of foreign files is not covered by refusing malformed input alone: absent members, offsets, scale, duplicates and long diagnostics each need a case.
