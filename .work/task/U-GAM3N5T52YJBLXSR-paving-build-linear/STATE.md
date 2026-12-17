---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - regions_of, laid_tops, lined and agree in sim/paving take time linear (or near it) in a course's slabs, so a course that world_fits accepts at the most slabs the format allows is built without a stall, at start and on a reload
  - a test over legal courses with many slabs holds the work of building to that bound and fails when it is quadratic again
  - every bound added or changed has its disproof written before it is measured and a mutation that fails it, in Evidence
---

# task/paving-build-linear

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-SZM7FZ2AROASSWLD Paving's build scans (regions_of, laid_tops, lined, agree) are quadratic in a course's slabs

### Why
world_fits now decides a course in bounded work, but building the course it accepts is still quadratic: regions_of tries every pair of elements, with Plan.of in its inner loop. A course of 16000 spaced slabs is accepted and then stalls at build, at start and on a reload. regions_of can ask box_index, as world_fits does.

### Done-when
- regions_of, laid_tops, lined and agree in sim/paving take time linear (or near it) in a course's slabs, so a course that world_fits accepts at the most slabs the format allows is built without a stall, at start and on a reload
- a test over legal courses with many slabs holds the work of building to that bound and fails when it is quadratic again

### Notes
From world-fits-linear (U-KYRPHZH3RL4COOIR); see D-NZOV4UG4E3VEQAXK.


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
