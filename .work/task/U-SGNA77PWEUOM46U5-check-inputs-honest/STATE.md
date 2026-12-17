---
phase: execute
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - lead + sonnet worker
created: 2026-12-17
success_criteria:
  - Something other than CI flags a check step that reads an undeclared path, for example a test that runs each step in a tree holding only its declared inputs.
  - The driver removes `DARG_CHECK_SNAPSHOT` from the steps' environment.
  - '`mise-tasks/check-test`''s docstring names all its sections, the hook''s integration test included.'
---

# task/check-inputs-honest

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-A2WFXVKGMKGHVC44 Keep the check tests' declared inputs honest, and stop steps inheriting the snapshot flag

### Why
A step is skipped by the inputs `toolchain/checks.json` declares for it (D-I5EIYVYX2Q25OC55). When a test of the checks comes to read a path nobody declared for it, the hook can skip that test wrongly, and only CI says so. Separately, every step inherits `DARG_CHECK_SNAPSHOT`, so a step that one day runs a nested check in another tree would cache there.

### Done-when
- Something other than CI flags a check step that reads an undeclared path, for example a test that runs each step in a tree holding only its declared inputs.
- The driver removes `DARG_CHECK_SNAPSHOT` from the steps' environment.
- `mise-tasks/check-test`'s docstring names all its sections, the hook's integration test included.

### Notes
Both review findings were low in round 3 of the faster-precommit task (U-ZEKIULMD2EQ2QL3Y).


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
