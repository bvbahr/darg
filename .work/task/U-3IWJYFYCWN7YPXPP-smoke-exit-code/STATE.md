---
phase: finalize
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
- criterion 1: `mise-tasks/smoke` runs each program under `sh -c` inside xvfb-run, which writes the program's status to a file, and reads that file. A copy of xvfb-run whose cleanup always fails (`rm -r` replaced by `false`) exits 5 on a raw showroom refusal (the CI symptom); `mise run smoke` with that copy first on PATH logged 7 "problem while cleaning up temporary directory" errors and passed. With that copy also turning the no-part showroom into one that shows its vehicle, smoke failed with "showroom with no part exited 0, not 3", so a refusal is still told from a success.
- criterion 2: `mise run smoke` three times in a row on the real xvfb-run, all exit 0; `mise run check` and `dp check` pass.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning (L-5H3APEEZHMUS7JLS): xvfb-run (Debian 13) replaces the wrapped program's exit status with 5 when it cannot remove its temp dir, so a status read from xvfb-run is not the program's; the smoke records it in a file from inside the wrapper (mise-tasks/smoke, `STATUS_WRAPPER`). Chosen over running Xvfb directly, which would re-own display numbering, auth and cleanup that xvfb-run already does.
- [x] backlog (B-VFTMXSG2DH4LD5C2): the smoke's `timeout=120` kills xvfb-run only, which may leave Xvfb running; and the cause of the failed cleanup on CI's runner is unknown.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 smoke reads the program's exit status from a file written inside the xvfb-run wrapper; proven against a failing cleanup and a refusal turned success
- 2026-12-17 2026-12-17 merged into c3 (#99) after one Astra round (ready, three lows); smoke passes on c3 after a build
- 2026-12-17 phase execute → finalize
