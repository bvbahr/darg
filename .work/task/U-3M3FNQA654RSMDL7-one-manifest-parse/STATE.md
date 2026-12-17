---
phase: execute
parent: U-ICF7XXGQ3VCBUY5G
owner:
  - claude
created: 2026-12-17
success_criteria:
  - The parity tests parse the 4.6 MB manifest once per test process, not once per case, with every case still asserting what it did
  - mise run test-sources is measured before and after, and the saving recorded
---

# task/one-manifest-parse

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-4AXCSUWI3JC6VX6G Share one parse of the 4.6 MB manifest across the parity tests, which re-parse it per case (about 0.1 s each)

### Why
TODO: the need or problem, and who has it.

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- The 27 parity cases (`src/sources_tests/parity_tests.c3`) share one compaction of the manifest and the parsed-once entry text of the model they mutate, held on the raw libc heap because the runner's leak check counts `mem` per test, and freed by a `@finalizer`. Test code only. Each case still opens the pinned documents, holds them accepted, mutates one anchor and holds the named refusal.
- Counts, before and after: `mise run test` 453 passed plus 4 in the teardown process; `mise run test-sources` 107 passed.
- Timing, `testrun --test-filter parity_tests` user CPU over three alternating runs on a host at load average about 37 (wall time was unusable): before 16.9, 19.1, 19.1 s; after 16.0, 18.5, 17.4 s, so about 1.1 s saved of about 18 s. Whole-task wall time (compile included) was noise at that load: `mise run test-sources` 54 to 67 s before, 80 s after.
- Most of a case's 0.3 to 0.4 s stays in the product: `assembly::assemble` parses the manifest itself, twice per case (the baseline accepted check, then the refusal), and is not test code.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] backlog: the parity cases each run the unmutated baseline through `assembly::assemble` again (a 4.6 MB parse apiece); memoizing that one result per process, or letting the assembly take a parsed manifest, would save the bulk of the remaining 0.3 s per case
- [ ] learning: the test runner's tracking allocator flags any `mem` block that outlives its test as a leak; process-wide test state goes on the libc allocator (`LibcAllocator`, `&raw`) and a `@finalizer`, and a parse's nodes cannot be shared at all since they live in the case's `@pool`

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 parity cases share the manifest's compaction and model entry across the process; measured
