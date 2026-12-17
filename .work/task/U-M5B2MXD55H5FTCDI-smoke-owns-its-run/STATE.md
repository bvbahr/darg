---
phase: execute
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - lead + sonnet worker
created: 2026-12-17
success_criteria:
  - smoke depends on the build, or refuses binaries older than their sources.
  - A timeout kills the whole process group, and a test shows nothing is left running.
  - Each run writes its frames to a directory of its own.
  - The status file is accepted only when it ends in a newline, so a partial write cannot be read as a status.
---

# task/smoke-owns-its-run

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-VFTMXSG2DH4LD5C2 Make the smoke task own its run: build first, kill Xvfb's whole tree on timeout, and keep parallel runs' frames apart

### Why
- **Stale binaries.** `mise run smoke` runs whatever sits in `DARG_OUT/bin`. A local run after a merge, without `mise run build`, tests stale binaries and fails on content they predate, for example "look: ground is missing" and "usage: render-check". That happened at the merge of #99, while CI, which builds first, passed.
- **Timeout leaves processes behind.** `timeout=120` kills only xvfb-run, so Xvfb and the program can outlive the run.
- **Parallel runs collide.** Two runs at once share screenshot paths, so one can overwrite the other's frames.
- **Unexplained CI cleanup failures.** Why xvfb-run's cleanup fails on CI's runner is still unknown (L-5H3APEEZHMUS7JLS).

### Done-when
- smoke depends on the build, or refuses binaries older than their sources.
- A timeout kills the whole process group, and a test shows nothing is left running.
- Each run writes its frames to a directory of its own.
- The status file is accepted only when it ends in a newline, so a partial write cannot be read as a status.

### Notes
The review of #99 (U-3IWJYFYCWN7YPXPP) found the last three, each rated low.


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
