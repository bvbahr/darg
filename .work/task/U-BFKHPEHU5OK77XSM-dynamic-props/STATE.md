---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A course's props array authors loose dynamic bodies (shape, pose, mass or density, material) and loads them typed, refusing malformed props by name
  - Props are created as dynamic bodies in the course world and drawn at their simulated pose
  - A headless test shows a prop at rest, a prop knocked by a moving body, and props reset to their authored pose
  - The shipped course carries a few props where S5c will need them
---

# task/dynamic-props

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-EQGV36I4QUHZ25ED Dynamic props in the course format

### Why
S5c's contact with moving props needs them authored with the course: a `props` array and a dynamic body kind, which S3's static format leaves out.

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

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
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
