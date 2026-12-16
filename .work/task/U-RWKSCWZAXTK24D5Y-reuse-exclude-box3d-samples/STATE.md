---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - the owner confirms the ISC annotation of physics/box3d/samples/earcut.h in REUSE.toml, or names another licence
  - Box3D's samples (physics/box3d/samples) are outside REUSE coverage by a mechanism REUSE itself honours, with the reason beside it, and the earcut.h annotation question is gone
  - tools/reuse lint (with submodules) passes, and a sample file with no notice no longer fails it
  - The pull request into pomar is merged after an astra review
---

# task/reuse-exclude-box3d-samples

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-MA2OYSXOJPUQK2A3 Owner call: confirm earcut.h's licence (annotated ISC, Mapbox, from upstream; the file carries no notice)

### Why
TODO: the need or problem, and who has it.

### Done-when
- the owner confirms the ISC annotation of physics/box3d/samples/earcut.h in REUSE.toml, or names another licence

### Notes
- The owner chose (drive-calls/pomar-m1-wave-a, 2026-12-16): exclude Box3D's samples from REUSE coverage instead of annotating earcut.h; the samples are not in what darg builds.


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
