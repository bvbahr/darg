---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - camera_rig's chase state follows a BodyPose, eases round, turns by drag and stick in their own senses, zooms within limits, recentres heading and distance
  - content/chase_camera.json with loader and refusals; scene.json's camera offset and stage#chase_camera gone
  - Tests per DESIGN §3
  - Its PR into pomar merges after input's, an astra review and green CI, with a learning on the five dimensions
---

# task/chase-camera

## Purpose
The camera that follows the car, replacing S1's fixed offset (S4 PLAN, chase-camera).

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
