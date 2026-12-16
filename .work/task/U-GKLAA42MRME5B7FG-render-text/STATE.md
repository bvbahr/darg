---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A licensed bitmap font as content, its licence in REUSE; render tests place and clip text; a test_gl_ check draws a line of it
  - Its PR into pomar merges after an astra review and green CI, with a learning on the five dimensions
---

# task/render-text

## Purpose
A screen-space layer of rectangles and glyphs in the render contract (S4 PLAN, render-text).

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
- 2026-12-16 font chosen: Spleen 8x16 2.3.0 (BSD-2-Clause, Frederic Cambus), set as content/font.json with its loader
