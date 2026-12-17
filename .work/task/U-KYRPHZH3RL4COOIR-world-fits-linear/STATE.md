---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a course the loader reads, with as many pavable slabs as the format allows, is refused or accepted by world_fits at a cost bounded linearly (or near it) in its elements, by a refusal at bounded cost or a scalable estimate
  - a test over legal courses with many slabs holds the time or the work to that bound, and fails when the scan is quadratic again
---

# task/world-fits-linear

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-A6H54NXFT2Z7OUNJ world_fits stalls on a course with many slabs: paving_bytes is quadratic in its pavable slabs

### Why
paving_bytes visits every element for each pavable slab (Beside.of), so world_fits takes time quadratic in a course's slabs before it can refuse, on a start and on a reload alike: 16000 spaced slabs took about 20 s, 48000 over 3 minutes, on a course the loader reads (found in U-EKWG2J5MXETWYURO).

### Done-when
- a course the loader reads, with as many pavable slabs as the format allows, is refused or accepted by world_fits at a cost bounded linearly (or near it) in its elements, by a refusal at bounded cost or a scalable estimate
- a test over legal courses with many slabs holds the time or the work to that bound, and fails when the scan is quadratic again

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
