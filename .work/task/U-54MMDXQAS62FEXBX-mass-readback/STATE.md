---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a test-only read-back compares mass, centre and inertia to the prediction for each shape kind, without widening the binding's public API
---

# task/mass-readback

## Purpose
Each attach path's installed mass data is checked against the replay's prediction

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-F4Q3XPNMJDRRUDTG Read back Box3D's installed mass data bitwise against the replay's prediction for every attach path

### Why
The replay returns only yes or no, so a test cannot check its prediction against what Box3D installs for hull, sphere, capsule and mesh attaches with the update on; a wrong prediction that happens to accept is unseen (L-TZDGHK2MIBRSVCAG).

### Done-when
- a test-only read-back compares mass, centre and inertia to the prediction for each shape kind, without widening the binding's public API

### Notes
TODO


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
