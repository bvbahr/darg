---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - F1 and -overlay toggle the panel; its lines (DESIGN §3 Overlay) come from a pure function tested in overlay_test
  - Text placement and clipping tested as the draw list's; a framebuffer check under smoke shows the panel's pixels where its lines are and none when hidden
  - The font is content under its own licence line (REUSE); the last reload's result shows on the panel
---

# task/overlay

## Purpose
What the owner sees while driving and tuning: a panel toggled by F1 or -overlay that reads the sim and changes nothing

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
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
