---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the binding exposes the body's contact capacity, and the classic overlap test asserts no contact object between a wheel and the chassis
---

# task/contact-capacity

## Purpose
Let a collision-filter test assert that no contact object exists between two bodies, not only no touching one

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-C7Z3UEZNOZGXDOKP Bind b3Body_GetContactCapacity so a filter test can assert no contact object exists

### Why
A collision-filter test can only assert that no touching contact formed (b3Body_GetContactData, L-ABCGM2IOBQZSJTUD), not that the filter kept the pair out of the broad phase entirely.

### Done-when
- the binding exposes the body's contact capacity, and the classic overlap test asserts no contact object between a wheel and the chassis

### Notes
From task wheel-overlap (U-RKCDNFYKVR64TCAR).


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
