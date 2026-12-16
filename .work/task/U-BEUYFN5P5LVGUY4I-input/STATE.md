---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - Trigger deadzone beside the stick's, rescaled to reach 1; a pad pulled out reads as all zeros
  - Keyboard steering at a rate to the lock and back, less lock with speed, from content/tuning.json; seconds and speed as arguments
  - content/controls.json binds handbrake, reset, restart, overlay, the chase camera's turn, zoom and recentre, and any reload key Q7 settles; each reset or restart press is kept until exactly one step takes it
  - bindings_test holds each rule with a mutation that fails it
  - Its PR into pomar merges after an astra review and green CI, with a learning on the five dimensions
---

# task/input

## Purpose
Keys and pad into a command a person can drive with (S4 PLAN, input).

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
