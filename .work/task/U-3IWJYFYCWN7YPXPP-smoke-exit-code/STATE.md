---
phase: execute
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - lead + sonnet worker
created: 2026-12-17
success_criteria:
  - the smoke task reads the program's own exit code even when xvfb-run fails to clean up after it, or runs without xvfb-run's temp-dir wrapper
  - CI's smoke step passes on repeated runs with no reruns
---

# task/smoke-exit-code

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-77ZONAYNJGQSF5QB Smoke: xvfb-run's cleanup error masks the showroom's exit code

### Why
TODO: the need or problem, and who has it.

### Done-when
- the smoke task reads the program's own exit code even when xvfb-run fails to clean up after it, or runs without xvfb-run's temp-dir wrapper
- CI's smoke step passes on repeated runs with no reruns

### Notes
The first CI run of both PR 70 and PR 71 failed in the headless smoke step with "showroom with no part exited 5, not 3". In each case the line came right after "xvfb-run: error: problem while cleaning up temporary directory". The showroom has no exit 5 (EXIT_REFUSED is 3), so xvfb-run's own cleanup failure replaced the program's exit code. A rerun of PR 70 passed.

This matters because a smoke check that fails at random teaches people to rerun CI rather than read it, and so it hides a real refusal.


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
