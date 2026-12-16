---
phase: initialize
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - A test commits in a real repository with the submodule and shows the hook's copy carries the sources at the gitlink revision, and that a wrong revision there is refused.
---

# task/hook-submodule-test

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-7GZICWBD46TS6556 A hook test that the pre-commit snapshot carries the Box3D submodule at its gitlink revision

### Why
`mise-tasks/pins-test` covers the pin check's own refusals but nothing covers the pre-commit hook handing the check the pinned Box3D sources, so a hook that stopped doing so would go unseen until a commit failed for the wrong reason. Cues: `.githooks/pre-commit`, `mise-tasks/pins-test`; pomar's tools/test-hooks holds the same on its line.

### Done-when
- A test commits in a real repository with the submodule and shows the hook's copy carries the sources at the gitlink revision, and that a wrong revision there is refused.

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
