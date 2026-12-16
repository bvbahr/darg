---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - 'The orbit view draws Assembly.parts: 72 placed parts (71 fittings and the seated spare), no fluid sites, each from its model''s primitives at its place and turn (mirrored and half-turned parts drawn with the right winding); the orbit bounds use the same transforms'
  - main builds the Assembly through a fallible production loader shared with assets/classic_fixture (no test panics or offline skips in it, vehicles.json read once), keeps the scene's vehicle selection or refuses an unsupported id, and its memory is measured and bounded with its own test; lifetimes hold across main's arenas
  - stage uploads and sizes by unique model and counts draws and kept transforms by placed primitives, keeping vehicle-local transforms reusable for game-drive's per-body poses
  - 'Tests: 72 instances, no fluid site, the seated spare where the assembly''s chassis mass puts it, a mirrored part''s transform; main_test''s orbit framebuffer test migrated; tools/smoke passes'
  - The placements-only drawing path (VehicleLook's sites) is retired, and B-BJUSX2YU7N7JEEFB is closed by this task
  - The PR into pomar is merged after an astra review, with a learning on the five dimensions
---

# task/showroom-from-assembly

## Purpose
The orbit view draws exactly the parts darg simulates (the assembly's fittings and seated spare, no fluid sites), as the C3 line does, ahead of game-drive

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
