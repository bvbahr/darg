---
date: 2026-12-16
read_if:
  - you write or review a reader of GLB, JSON or other foreign files
refs:
  - src/model/glb.c3
  - src/sim/vehicle/assembly.c3
---

# L-ZI5HFOGA2JNAODNN Review of S2's readers found five distinct faults of foreign-file readers

## Observation
Review found these faults in the GLB reader and the assembly's lookups, each with its own failure mode:
- A crash: a reader that tests an optional member and then reads its text must treat an absent member as absent, not as empty. An unnamed node crashed it.
- Silent acceptance: an alignment is held on each offset that adds into a position as well as on their sum, since a view's offset can hide an accessor's.
- Wrong refusal of valid input: a mesh is judged twice, its shading as written where the numbers are exact, and after its placement only for what a translation can break (finite corners, an area, a winding). An f32 tolerance on agreement after a translation depends on the scale and rejects valid meshes.
- Silent misreading: a lookup by id refuses a key given twice in every element it scans, since the second may be the one asked for.
- A lost diagnostic: a refusal message has a fixed buffer, so a diagnostic built from input of unbounded length (a support cycle) is cut before it is formatted, keeping the fitting and the key it names.

## Why it matters
Each needed its own test, so a reader of foreign files is not covered by refusing malformed input alone: absent members, offsets, scale, duplicates and long diagnostics each need a case.
