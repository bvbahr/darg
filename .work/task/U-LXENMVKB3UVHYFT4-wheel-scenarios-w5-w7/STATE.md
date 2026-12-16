---
phase: execute
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - W5.1 to W5.3, W6 runs 1 to 3 and W7 with its variant run on the box car as headless pomar tests with DESIGN's bounds, recorded on the Goose spec, every bound derived from the spec or first principles
  - W5.3 and W7 take the whole car's normal impulses from the momentum resultant (car::resultant), unavailable when the chassis is touched
  - A failure DESIGN does not explain is a known failure the test pins, never a widened bound, with its figures in Evidence
  - The PR into pomar merges after an astra review
---

# task/wheel-scenarios-w5-w7

## Purpose
TODO: why this unit exists, in one or two sentences.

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
- 2026-12-16 branched from origin/pomar-impulse (PR #32 still open; resultant not yet on pomar), cherry-picked the unit's start; bound b3Shape_SetFriction and GetFriction for W7's variant
