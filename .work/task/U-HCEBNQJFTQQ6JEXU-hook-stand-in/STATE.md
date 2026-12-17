---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the cases that only need the hook's call use a stand-in check, and the ones that test the real check's verdict still run it
  - test-hooks still fails when the pre-push hook skips its check (the mutation from U-YEYTXFNHTC6EBXNA)
---

# task/hook-stand-in

## Purpose
`mise run test-hooks` must run after any change to a check or a hook, and it takes minutes because it runs the real check on every commit it pushes, though most of its cases test only that the pre-push hook calls the check. This unit keeps the real check for the cases that test what it finds.

## Scope
In: mise-tasks/test-hooks: a stand-in verdict for the check, each case reading the verdict it vouches for.
Out: the hooks and the checks themselves; any time bound on test-hooks.

## Context & constraints
gate-flakes (U-YEYTXFNHTC6EBXNA) already put a mise stand-in in test-hooks for the network; this unit reuses that seam and adds no second one. test-hooks must still fail when the pre-push hook skips its check.

### Origin
Promoted from backlog: B-JC2BPZOHMWSFKIJY Give test-hooks a stand-in check for the cases that only need a push

### Why
`mise run test-hooks` runs the real check on each of its 13 commits. That takes 8 minutes on an idle host and 19 under load, and it is required after any change to a check or a hook. Most cases test only whether the push hook calls the check, not what the check finds.

### Done-when
- the cases that only need the hook's call use a stand-in check, and the ones that test the real check's verdict still run it
- test-hooks still fails when the pre-push hook skips its check (the mutation from U-YEYTXFNHTC6EBXNA)

### Notes
From gate-flakes (U-YEYTXFNHTC6EBXNA), which already uses stand-ins for the network.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Before measuring, what would show a case lost its strength: (a) a case that needs only the hook's call passes with the hook not calling the check at all; (b) a case that needs the real verdict passes with the real check broken; (c) a case passes without its verdict log line (the stand-in's `verdict.log`, which `checked` and `verdict` read). Seam: the mise stand-in of gate-flakes, which already stood in for mise and ran the real check through `exec`; with CHECK_STAND_IN set it answers per commit marker (real for REAL_CHECK_FOR, rejected for REJECTED, else a pass) and logs it, so no second seam.
- Cases sorted. Needs only the call (stand-in pass; `checked` asserts the check was asked for exactly the commits dp checked): pushing to a new remote (base), two advanced branches (main-2, side-1: the push enumerates them), push by URL, by URL to a new remote, a deletion (nothing asked), the pin-bump push (the mise stand-in logs each commit's install and check in its own copy). Needs only a refusal to stop the push, not what the check finds (stand-in rejects broken-1; each case asserts a rejected verdict on broken-1 via `verdict`): broken at its tip, tip clean with a broken parent, clean branch alongside a broken one, new remote with a broken parent, pushurl lacking a broken parent, stale tracking ref's parent; these test which commits the hook sends. Needs the real verdict (runs the real check; asserts a real verdict line and the refusal naming src/sim/frame.pmr): import-std-os, a commit with an unused import, refused; and side-1, a clean commit the real check passes in the hook's copy. Unchanged, run their own stub as before: the from-before-mise case (tools/check stubs) and the submodule case (its own mise-tasks/check; CHECK_STAND_IN unset).
- Mutation 1, pre-push hook skips run_checks: test-hooks fails (every pushing case: 'the check was asked for [], wanted [...]', the refusing cases 'wanted fails, got ok', the bump cases 'not installed from its own pins'). Reverted; passes. Mutation 2, `exit 0` as the first line of mise-tasks/check (the real verdict broken): the stand-in logs its dispatch before the real check runs, so the verdict line stays; what fails is only 'pushing a commit the real check refuses: wanted fails, got ok' and 'the real check's refusal was not shown'. The clean side-1 run still passes, as it should. Reverted; passes. Mutation 3, side-1 removed from REAL_CHECK_FOR: fails 'two advanced branches, the clean commit the real check passes: no real verdict on side-1' (asserted before `checked` clears the log). Reverted; passes. Each rejection case now clears the logs before its push, so its `rejected` verdict on broken-1 is its own.
- Wall time of mise run test-hooks on this host (load average 4 to 12 from other agents): before 6m45.8s (real), after 32.1s (and 31.1s, 31.5s on repeated runs). A measurement, no bound asserted. test-check-imports, fmt and check pass.
- astra review: round 1 ready after fixes (shared verdict log across rejection cases; side-1 real verdict unasserted; STATE TODOs), round 2 ready to merge
- merged as #114, CI green in 6m3s; local gate on the merged tree: check 0, test-check-imports 0, test-hooks 0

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
- 2026-12-17 stand-in verdicts in test-hooks; mutations recorded
- 2026-12-17 review fixes: rejection cases clear logs, side-1 real verdict asserted
- 2026-12-17 phase execute → finalize
