---
phase: execute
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
- No test exists for the capture task (tests cover check-imports, hooks, env, fetch); none added.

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
