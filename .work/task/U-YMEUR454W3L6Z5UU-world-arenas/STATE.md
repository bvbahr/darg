---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a generation's world takes what the course needs, or the 16 MB cap is shown to be enough
---

# task/world-arenas

## Purpose
A reload's world takes what its course needs, or the fixed cap is shown enough

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-55B2NQVDXTQLYWYR Growable world arenas for a reload

### Why
Arenas cannot be destroyed, so each generation is a fixed arena (documents, course and 16 MB for the world); a course over that is refused with restart.

### Done-when
- a generation's world takes what the course needs, or the 16 MB cap is shown to be enough

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Measure: shipped course (132 elements, 3 targets) asks 96 KB of world_bytes and uses 20.6 KB; with the rig 0.13 MB of WORLD_MOST 16 MB. A synthetic stress course, not a planned one (1920 slabs in 8 touching regions of a uniform grid, 100 targets of 8 waypoints) asks 5.2 MB with the rig and uses 0.83 MB without it: margin 3.2x asked, 20x used. No course size is planned (PLAN.md S5c: props and a second 4x4), so "enough" holds for today's needs only. Box3D keeps its own memory, the arena holds only bodies, paths and paved meshes. Isolated slabs cost 1 KB each asked, 88 B used.
- Test src/drive/world_cap_test.pmr: test_the_stress_course_asks_a_third_of_a_generations_world_at_most (mutation: WORLD_MOST 8 MB fails it with 'needs 5204320 bytes of 8388608') and test_a_course_over_what_a_generation_keeps_is_refused_before_it_is_built (700 targets of 64 waypoints, 28 KB each, refused by session::world_fits, which Built.build now calls; the TooBig branch had no test). Both fixtures are assembled from one generated part, which the loader's 65,536-byte document limit would refuse as a file: they show the guard on an assembled course, not a reload of loadable content reaching TooBig.
- astra review: round 1 ready after 5 fixes (5067ee2); round 2 all resolved, ready after record wording and a nit (f56cbb4 by the lead, 71652cb); checked by the lead
- CI green on 1a7a501; merged (#81) as 26522f3

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision → D-OUFCTJOUZQIQNL2Z: a reload generation keeps its fixed 16 MB world cap, shown enough for today's needs (the shipped course, and a synthetic stress course at a 3x margin on asked bytes), not for a planned size, as none is planned; a world arena sized per course would be kept for good, as arenas cannot be destroyed. Revisit when S5c's props or milestone 2 change the workload. refs: src/drive/session.pmr#WORLD_MOST, src/drive/world_cap_test.pmr
- [x] learning → L-OSN3SEHLNTW26FSB (performance, correctness): the arena holds only pomar-side bytes, Box3D its own; world_bytes is a bound 6x over use (5.2 MB asked, 0.83 MB used), and the course format's element limits alone do not bound it: 2000 targets of 64 waypoints ask 28 KB each, and the paving bound grows with a slab's neighbours. Whether loadable content (parts under the 65,536-byte document limit) reaches TooBig on a reload is untested: the fixtures bypass that limit. read if: you size a world arena or raise a course limit
- [x] backlog → B-OL3AAF6HXNKQNZLY: course_files::LOAD_BYTES (4 MB, measured not bounded) is the same kind of fixed cap for the course's load; what a course that loads past it does is untested here

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 phase execute → finalize
