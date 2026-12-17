---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the cause of each failure is found and fixed, shown to be outside the checks, or, where it could not be reproduced, the failing check is made to report its cause, with the evidence
  - the timing-sensitive tests run apart from the suite (or are bounded so load cannot fail them), as the owner directed on 2026-12-17
---

# task/gate-flakes

## Purpose
The gates must give the same answer however busy the host is: a verdict that load can flip teaches runners to rerun until green.

## Scope
In: the causes of the two reported failures; every test of the gates whose verdict is a wall-clock time, a deadline or a thread schedule; the task, CI and docs that run them.
Out: the content of the checks themselves (what they check), `mise run headless` and `smoke`'s display-number race (not reproduced).

## Context & constraints
pomar kills a test that runs longer than 10 s by default (`pomar test --timeout`); darg's tasks used that default. Three worktrees build at once on this host.

### Origin
Promoted from backlog: B-EF33ZKM2EDQXWSMW Find why test-hooks and check each failed once and passed on a rerun

### Why
`mise run test-hooks` failed once in backstop-cleanup's gates with "a commit from before mise: checked [], wanted [before-mise]", right after a `tools/fetch` download and an install, and passed on the rerun; `mise run check` failed once with no output just after it, and passed on every rerun. A gate that fails at random teaches its runners to rerun until green, which hides the failure it exists to catch.

### Done-when
- the cause of each failure is found and fixed, shown to be outside the checks, or, where it could not be reproduced, the failing check is made to report its cause, with the evidence

### Notes
Causes found from the code, and what was done:
- test-hooks, "a commit from before mise": the case ran the real scripts of 5898ec1, whose tools/pomar and tools/reuse fetch a pomar archive from GitHub and pip-install reuse from PyPI on a build folder's first run. Seen: a test-hooks run in a fresh DARG_BUILD made `downloads/`, `toolchain/` and `reuse/` inside the push. The gate waited on two networks and a cold cache, and the failure came right after a download. The original failure's own output was not kept, so the exact step that failed was not seen; the dependence is shown, not the instance. Fixed by removing it: the commit keeps its real tools/check, the three tools it calls are stand-ins that log their arguments, and the test asserts the six calls.
- check, "failed with no output": `reuse lint --quiet` exits 1 and prints nothing on any finding (shown in a probe repo). Every other step of the check prints why it failed. Not reproduced: 12 concurrent runs sharing one DARG_BUILD, and 4 beside each other and tools/fetch calls, all passed (the installs I meant to race failed on this host's own mise config, so an install beside a check was not tried). So the cause of that one failure is not proven; the one place the check could fail silently is closed: the report is kept and shown on a failure.
- A deadline in every test: pomar's default 10 s per test. With 40 busy loops beside it, `mise run test` failed 4 tests by that timeout alone (shipped-rate gates, 120 and 240 Hz measures, a course-limit test). The suite now sets no deadline; CI's 30 minutes is the hang guard.
- Wall-clock and scheduling verdicts: the step's cost against its 1 ms budget (95th percentile, `step_rate_test`), and `threads >= 2` of the worker callback (`worker_callback_test`). Both now `test_timing_`, skipped (saying so) by `test` and `box3d-test`, run alone by `test-timing`, in CI in the debug and release build.
- Not timing-sensitive, left: the hooks' real checks are slow under load but assert no time; `test-env`'s `xvfb-run -a` (the display-number race) did not fail in 48 parallel runs.

## Next
Lead reviews and integrates.

## Evidence
Per failure, the branch of the first criterion that applies:
- The 10 s deadline (found along the way, not one of the two reports): found and fixed.
- test-hooks, "a commit from before mise": the network dependence is shown but not proven to be the failure (the original output was not kept); the dependence is removed. The original symptom was an empty dp log after a push that succeeded, so on a dp mismatch test-hooks now prints the push's own output after the checked/wanted line (the log of the tools a before-mise tools/check called prints only when that case's own assertion on it fails). Mutation: `.githooks/pre-push`'s `dp check` replaced by `true` failed every case with, for example, "test-hooks: a commit from before mise: checked [], wanted [before-mise]; the push before it said:" followed by "pre-push: checking eb0b2b2 before-mise" (the hook ran and named the commit, but called no dp); reverted.
- check, "no output": not reproduced; the failing check now reports its cause (reuse's report is shown on failure).

- `mise run test`, load 13 on 16 cores, before: 1005 passed in 2m21s. With 40 `yes` loops beside it, before: 4 failed by `(timeout 10s)`; after `--timeout 0`: 1009 passed, 0 failed (7m35s).
- The old cost assertion under the same 40 loops: 95th percentile 8410721 ns against 1000000, failed; unloaded it is about 410000 ns. `mise run test-timing`: 4 + 1 passed in 6 s, alone.
- The budget (1 ms, a quarter of one core at 240 Hz) and `threads >= 2` are unchanged; the timeout is removed, not set, so nothing is fitted. What would disprove the new split: a `test_timing_` test that runs, unasked, in `mise run test` (it prints "skipped"), or one that is renamed out of the prefix, or that skips. Each judge prints `timing-judged: LABEL` after it asserts, and test-timing lists every label in one place and fails unless all were printed (a skip and a misspelt prefix both pass pomar). Round-1 review mutations: renaming the shipped judge's prefix to `test_timin_` ran 3 tests and failed with "the src judge 'shipped' did not run to its end"; making test-timing export another variable than DARG_RUN_TIMING failed with all five labels reported missing. CI's timing step now sets DARG_REQUIRE_VEHICLE_SOURCES=1 so absent sources panic instead of skipping; `test`, `box3d-test` and `smoke` unset DARG_RUN_TIMING. Mutations, each failing its intended assertion and not the build: `COST_BUDGET_NANOS = 1` fails `judge_cost` ("the 95th percentile of a step is 409139 ns, over the budget of 1"); `threads >= 5` fails "the callback ran on 4 thread"; with no DARG_RUN_TIMING the tests print "skipped" and pass.
- test-hooks: passes in the new form (19 min with 40 busy loops beside it). Mutation: `run_checks`'s before-mise branch `"$snapshot/tools/check"` replaced by `true` fails only the new assertion, "a commit from before mise was not checked by its own tools/check: " (empty log); the push and the dp log still passed.
- check: a file with an unknown licence reference now fails with reuse's report (verified), and passes again once removed.
- `mise run test-check-imports`, `test-fetch`, `test-env` pass.
- astra review: four rounds (round 1 not ready; rounds 2 and 3 ready after fixes; round 4 ready to merge, no findings). Reports: /opt/coding/share/darg/agent-herder/darg-pomar.gate-flakes-review.01MA1EAB865WZX50YGFTRYFXQC.6.md and earlier rounds.
- merged as #112 (0f27e963), CI green in 11m51s

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision → D-UHUV5DQKHQWUEAN4: a test whose verdict is a time or a thread schedule is named `test_timing_`, is skipped by the suites and run alone by `mise run test-timing`; the suites carry no per-test deadline
- [x] learning → L-EX7SVOI36S3B65J4: pomar's `pomar test` kills a test at 10 s by default
- [x] learning → L-DDCV574SKZ5TYEP2: a quiet flag on a check turns every finding into a silent exit 1
- [x] learning → L-BLCNFWIBLVMUMKQS: a test that can skip its claim needs a marker that prints only after what it vouches for; measurement and assertion get separate markers
- [x] backlog → dropped: the `xvfb-run -a` display race was not reproduced in 48 parallel runs, and nothing points at it
- [x] backlog → dropped: the silent check failure needs no item; the check now prints reuse's report when it fails, so a recurrence explains itself
- [x] backlog → B-JC2BPZOHMWSFKIJY: a stand-in check for the test-hooks cases that only need a push

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 test-hooks's before-mise case made hermetic; check shows reuse's report on failure
- 2026-12-17 timing tests split into `test-timing`; the suites run with no per-test deadline
- 2026-12-17 round 1 of review: judges print markers that test-timing requires, CI requires the vehicle sources, the suites unset DARG_RUN_TIMING, the first criterion reworded
- 2026-12-17 round 2 of review: test-hooks prints the push output on a mismatch (and the before-mise tools' log when its own assertion fails); the cost judges print `timing-judged:` only after both assertions, the record-only ones `timing-ran:` after either outcome, and test-timing requires each by name. Observed once, at 60 Hz in 4 the record printed an invalid workload (1673 stray contacts, ended at -0.22, -38.95); no reason for the rate's rejection is drawn from it. Mutation: budget 1 ns fails "over the budget of 1" and test-timing reports 'timing-judged: shipped' missing; the other markers still print.
- 2026-12-17 phase execute → finalize
