---
phase: initialize
parent: U-YBIF2NZT4IYC7AO6
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - The tyre's friction is the mean of skelly's wheel_205r16 peaks (0.775), derived from skelly's content, not typed
  - content/course/surfaces.json authors each material as a factor of dry asphalt (1.0), keeping the effective grips the course meant for wet, gravel, ice, dirt and rubble
  - D-D6H3QNYNRVQ63EBN is superseded by a decision on this line
  - Every friction-based prediction the scenarios compare against is recomputed, no gate's threshold changes, and the suite passes
---

# task/tyre-grip-as-surface-factors

## Purpose
Bring the Goose line onto the tyre rule the owner took for pomar and C3 (C3 sheet c3-m1-calls, tyre-friction, 2026-12-16: 'file a task in Goose's dev-proc to make it so there too'): the tyre carries its own grip and a surface's number is a factor of dry asphalt's, so each means what it says and a second vehicle reuses every surface. The C3 line's D-G56RCNKVLOCELJNC and pomar's milestone PLAN (tyre rule, factor table) hold the figures.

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
