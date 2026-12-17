---
phase: execute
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
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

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
