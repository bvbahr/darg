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
- Measure: shipped course (132 elements, 3 targets) asks 96 KB of world_bytes and uses 20.6 KB; with the rig 0.13 MB of WORLD_MOST 16 MB. Planned ceiling (1920 slabs in 8 touching regions, 100 targets of 8 waypoints) asks 5.2 MB, uses 0.83 MB: margin 3.2x asked, 20x used. Box3D keeps its own memory, the arena holds only bodies, paths and paved meshes. Isolated slabs cost 1 KB each asked, 88 B used.
- Test src/drive/world_cap_test.pmr: test_the_largest_planned_course_asks_a_third_of_a_generations_world_at_most (mutation: WORLD_MOST 8 MB fails it with 'needs 5204320 bytes of 8388608') and test_a_course_over_what_a_generation_keeps_is_refused_before_it_is_built (700 targets of 64 waypoints, 11.8 MB at 400 and 28 KB each, refused by session::world_fits, which Built.build now calls; the TooBig branch had no test).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: a reload generation keeps its fixed 16 MB world cap, shown enough for milestone 1 (3x margin on asked bytes); a world arena sized per course would be kept for good, as arenas cannot be destroyed. refs: src/drive/session.pmr#WORLD_MOST, src/drive/world_cap_test.pmr
- [ ] learning (performance, correctness): the arena holds only pomar-side bytes, Box3D its own; world_bytes is a bound 6x over use (5.2 MB asked, 0.83 MB used), and the course format alone does not bound it: 2000 targets of 64 waypoints per part ask 28 KB each, so the cap refuses such a course, and the paving bound grows with a slab's neighbours. read if: you size a world arena or raise a course limit
- [ ] backlog: course_files::LOAD_BYTES (4 MB, measured not bounded) is the same kind of fixed cap for the course's load; what a course that loads past it does is untested here

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 phase execute → finalize
