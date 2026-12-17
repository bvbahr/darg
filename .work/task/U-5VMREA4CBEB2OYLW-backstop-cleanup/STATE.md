---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a check leaves no per-checkout backstop folder behind once it ends (pass or fail), or the folders are bounded without anyone removing them by hand
  - two checks running at once in different worktrees still do not share or clobber a folder
---

# task/backstop-cleanup

## Purpose
mise run check stops leaving a build folder behind for every checkout it ran in

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-DATZJ62AIO6KCF4V check-imports leaves a backstop build folder for every checkout it ever ran in

### Why
check-imports builds its backstop in a folder keyed by the checkout's path, and nothing removes it: every worktree a drive makes leaves one behind. On 2026-12-17 the build root held 285 of them, 19 GB, about 67 MB each; the lead removed the 203 older than three hours by hand.

### Done-when
- a check leaves no per-checkout backstop folder behind once it ends (pass or fail), or the folders are bounded without anyone removing them by hand
- two checks running at once in different worktrees still do not share or clobber a folder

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
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
