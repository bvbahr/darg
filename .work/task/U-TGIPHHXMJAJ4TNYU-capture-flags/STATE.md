---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - mise run capture takes darg flags after the views, and a capture with -overlay is one command
---

# task/capture-flags

## Purpose
A capture with darg flags such as -overlay is one mise command

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-L6MOW4MIJYZVGQ2N mise run capture passes flags such as -overlay to darg

### Why
The capture task runs darg with fixed flags, so the overlay's frames were made by hand with the release binary and mise-tasks/headless.

### Done-when
- mise run capture takes darg flags after the views, and a capture with -overlay is one command

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Form: `mise run capture -- DIR [VIEW...] [-DARG_FLAG [VALUE]...]`; arguments from the first dash-led one on go to darg after the fixed flags. `mise run capture -- DIR` is unchanged (chase).
- Prediction, before looking: flags not passed means the -overlay frames hash the same as the plain ones; a bad flag means a zero exit.
- Result: frame-00000.png, -00145 and -00290 differ by hash between /scratch/agent1/darg/U-TGIPHHXMJAJ4TNYU/plain/chase and .../overlay/chase. `-nosuchflag` fails the capture (exit 2) with darg's "error: unknown flag: -nosuchflag" and usage.
- Review round 1. Disproofs written before measuring: a refusal claim fails if `-view home`, `--view=home`, `-frames=3`, `--every 2`, `-frame-hz=60` or `-capture x` exits 0, does not name its flag, or creates the folder; the allowed claim fails if `-overlay -steer -0.35` is refused; the failed-run claim fails if `-nosuchflag` on a reused folder changes the earlier frames.tsv hash or leaves a `.frames.tsv.*`; the `--` claim fails if a dash-led DIR errors in realpath.
- Round 1 results: all six overrides exit 2 naming the flag (the parser's spelling, `--view` stays `--view`), no folder created; `-overlay -steer -0.35` exits 0 and its frames.tsv differs from the plain one (the steer took); `-nosuchflag` over the earlier overlay capture left frames.tsv at the same sha256 (92017635...) and no temporary file; `mise run capture -- -dash` captured into ./-dash (removed after). -throttle and -steer stay overridable on purpose, as driving.
- Review round 2. Disproofs written before measuring: `-help` or `-print-tuning` over a reused folder fails the claim if it exits 0, changes the earlier frames.tsv hash or leaves a `.frames.tsv.*`; a normal run fails it if frames.tsv is not replaced; `-content=-view` fails the claim if the task refuses it as fixed instead of passing it to darg. For the value question, std/flag.pmr takes the argument after any non-bool flag as its value unconditionally (a bool takes only -name or -name=value), so a check that told values from flags would need darg's flag table; the inline form is the correct documented path and is what the check lets through.
- Round 2 results: `-help` and `-print-tuning` exit 1 (conversion finds no frames), frames.tsv stays at sha256 92017635... and no temporary file is left; a normal run then replaced it (4155ef86...); `-content=-view` reached darg, which said "cannot read -view/tuning.json". The EXIT trap now precedes the temporary file with an empty guarded path; that one is by reading, not by an interrupt test.
- No test exists for the capture task (tests cover check-imports, hooks, env, fetch); none added.
- astra review: round 1 ready after fixes, round 2 ready after fixes; the lead checked round 2's fixes (ba5a460) against each finding
- merged as #92: CI green on the merged head (run 49973308625, 11m42s)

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
- 2026-12-17 phase execute → finalize
