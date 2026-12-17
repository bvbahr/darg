---
phase: finalize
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
- Build first: `mise-tasks/smoke` carries `depends=["build"]`; its log starts with the `[build]` task. A depends was chosen over a refusal because "older than the sources" has no complete rule (compiler, submodules, content and bindings all feed the binaries) while the build knows. A cold build took 14 s; CI's separate build step is folded into the smoke step, so its time does not double.
- Whole group killed: `mise-tasks/smoke-test` (a `check` step) starts xvfb-run with a program that hangs, times out, and scans /proc for the run's process group id (no pattern search): nothing is left. Its control kills the leader alone and finds Xvfb and the child still running. With `end_group` changed to signal the leader only, the test fails with "a timed-out run left processes running: Xvfb, sh, sleep".
- Frames apart: each run writes to `DARG_OUT/smoke/run-*` (mkdtemp), removed on a pass and kept on a failure; two `mise-tasks/smoke` runs at once both passed, and `smoke-test` holds that two directories differ.
- Complete status: `read_status` accepts only text ending in a newline over digits; `smoke-test` holds `3`, `4`, empty, `\n`, `x\n` and `3\n4\n` as none.
- After review: the group is ended after a normal exit too (xvfb-run can exit 5 before it stops Xvfb), which `smoke-test` shows with a leader that exits and leaves a server behind (removing the call makes it fail); the test ends the groups it starts in a `finally`, waits for the scan, gives the wrapper a TMPDIR of its own and SIGTERMs before SIGKILL; the status is read as bytes and matched as ASCII digits and LF (`3\r` is none).
- After the second review: the leader stays unreaped (the pipes are read with a selector, `waitid` with WNOWAIT waits for its exit, the group is ended, then `process.wait()` reaps), so its zombie keeps the group id from being reused; the test's cleanup refuses its own runner's group and a group that is not the leader's, and falls back to the leader's pid with a bounded wait.
- After the third review: the leader's exit is checked on every turn of the pipe reading, so a child that holds the pipes cannot use up the timeout, and a deadline reached before the leader exits is always a timeout (`smoke-test` holds both); `/proc` is parsed as bytes and the SIGKILL and the reap sit in `finally` blocks; the test's guards are explicit raises.
- Gates: `mise run check` (fresh) exit 0; `mise run build && mise run smoke` three times, every exit 0; `dp check` exit 0. Rerun after each round of review fixes: check, two build-and-smoke rounds and `dp check`, all exit 0.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning (L-MPDY5MXOW3J46LTP): a timeout that kills only the leader of `subprocess.run` leaves the pipe held by Xvfb, so `communicate()` after the kill blocks forever; end the group first and bound the drain
- [x] backlog (B-Y3QDP64SGEHGGGIQ): why xvfb-run's cleanup fails on CI's runner (L-5H3APEEZHMUS7JLS) is still unknown; the status file only works around it
- [x] backlog (B-UHJVS3IE3TMSYUFB): `pump()` checks the deadline before `leader_exited()`, so a leader that exits just past the deadline while the runner is descheduled counts as finished, not timed out; the program did finish and its own status still decides, so the lead ruled it low (review round 4, Astra rated it medium)

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 smoke builds first, ends its whole process group on a timeout, keeps each run's frames apart and reads only a complete status; `smoke-test` shows each
- 2026-12-17 review fixes: the group ends after a normal exit as well, the test cleans up after itself, and a status is read as bytes
- 2026-12-17 second review fixes: the leader is reaped only after its group is ended, and the test's cleanup checks whose group it signals
- 2026-12-17 third review fixes: the leader's exit is watched while the pipes are read, /proc is read as bytes, the test's guards are raises
- 2026-12-17 phase execute → finalize
