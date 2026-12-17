---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the attribution check's lever bound is derived the same way, or uses the trail's bound, and the 1 mm constant is gone
  - a mutation of the measured anchor fails it
---

# task/lever-allowance

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-XUPRSQJ23BCJQVIF Derive the slip attribution's 1 mm lever allowance, or replace it with the anchor trail's bound

### Why
LEVER_SOURCE (1 mm) in physics/wheel_contact_test.pmr, used by the slip attribution's check (rig-slip, U-SOLMUJWCZS46F464), was never derived. AGENTS.md asks for every bound to be derived. The traction check derives its own from Box3D's anchor recycle distance and the sink's drift over it (ANCHOR_ROUNDING, Trail, drift_of).

### Done-when
- the attribution check's lever bound is derived the same way, or uses the trail's bound, and the 1 mm constant is gone
- a mutation of the measured anchor fails it

### Notes
From anchor-traction (U-OXZ3Z4TPPZOLRQUF), astra round 3.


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
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
