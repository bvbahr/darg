---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the cause of each failure is found and fixed, or shown to be outside the checks, with the evidence
  - the timing-sensitive tests run apart from the suite (or are bounded so load cannot fail them), as the owner directed on 2026-12-17
---

# task/gate-flakes

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-EF33ZKM2EDQXWSMW Find why test-hooks and check each failed once and passed on a rerun

### Why
`mise run test-hooks` failed once in backstop-cleanup's gates with "a commit from before mise: checked [], wanted [before-mise]", right after a `tools/fetch` download and an install, and passed on the rerun; `mise run check` failed once with no output just after it, and passed on every rerun. A gate that fails at random teaches its runners to rerun until green, which hides the failure it exists to catch.

### Done-when
- the cause of each failure is found and fixed, or shown to be outside the checks, with the evidence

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
