---
phase: finalize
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
In: the life of the import check's backstop folder (tools/check-imports.py, mise-tasks/check-imports, its test task).
Out: what the backstop builds, and the other checks' build folders.

## Context & constraints
The folder is staged afresh every run, so it is no cache. Concurrent checks must not share a folder, and a folder must go on a pass, a refusal, an error and a SIGINT or SIGTERM.

### Origin
Promoted from backlog: B-DATZJ62AIO6KCF4V check-imports leaves a backstop build folder for every checkout it ever ran in

### Why
check-imports builds its backstop in a folder keyed by the checkout's path, and nothing removes it: every worktree a drive makes leaves one behind. On 2026-12-17 the build root held 285 of them, 19 GB, about 67 MB each; the lead removed the 203 older than three hours by hand.

### Done-when
- a check leaves no per-checkout backstop folder behind once it ends (pass or fail), or the folders are bounded without anyone removing them by hand
- two checks running at once in different worktrees still do not share or clobber a folder


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Not a cache: stage_program removes the folder first, and a second mise run check-imports in the same checkout took 38.67 s against 37.58 s for the first. check-imports now builds in a folder tools/check-imports.py makes with mkdtemp under --build and removes in a finally (SIGTERM raises as Ctrl-C does); test-check-imports builds its fixtures under one folder and fails unless it is empty at the end. Interrupted by SIGTERM mid-build, the folder was gone.
- astra review: round 1 ready after fixes (signal masking, a per-suite parent, failed rmtree reported, backlog wording), made in 957e8c4; round 2 ready after fixes (keep and restore the inherited mask with SIG_SETMASK before the handlers; the learning names every way a folder can be stranded), made in 08853b2 and checked by the lead
- merged as #88 (00b9d23): local gate check ok, test 1005 passed 0 failed; CI run 49983100512 green in 15m41s

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] backlog → B-EF33ZKM2EDQXWSMW: test-hooks failed once ("a commit from before mise: checked [], wanted [before-mise]") and check once with no output, each passing on a rerun
- [x] dropped (bounded by the number of hard kills, and the folder's name says what it is): a SIGKILL still strands one backstop-* folder per kill
- [x] learning → L-PWUOIP5KZMHSCWD6: check-imports' backstop folder was rebuilt from nothing every run (stage_program wipes it), so keying it by checkout path bought no reuse and leaked one per worktree; a temp folder owned by the tool that fills it is removed where it is made
- [x] dropped (the harness's own rule, already in every session's instructions): a pkill by pattern is refused by the harness; kill by the pid of the background start

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 removed the per-checkout backstop folder: per-run folder, removed at the end
- 2026-12-17 phase execute → finalize
- 2026-12-17 round-1 fixes: signals held over the folder's making and removal, failed removal reported, per-suite test parent
- 2026-12-17 round-2 fixes: the caller's signal mask restored with SIG_SETMASK before the handlers, the learning's guarantee narrowed
