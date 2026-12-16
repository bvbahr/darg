---
phase: execute
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - the load measure agrees with the whole car's momentum within the check's bound on a rolling car
  - friction has a matching measure
  - The merged pull request into pomar passed an astra review
---

# task/per-sub-step-impulse

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-QOJYAXTBI3VQBXD5 A per-sub-step normal-impulse measure that meets the momentum check

### Why
TODO: the need or problem, and who has it.

### Done-when
- the load measure agrees with the whole car's momentum within the check's bound on a rolling car
- friction has a matching measure

### Notes
Read the relaxed normal impulse after the relax pass, or another valid per-sub-step measure, before W5 asserts dynamic loads. The check to meet is `rest_fixture::load_matches_the_momentum`, now recorded only (26 % off on a rolling car). Friction is read the same way, as the last sub-step's `friction_impulse`, with no total, so W5's lateral figures need the same fix.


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
