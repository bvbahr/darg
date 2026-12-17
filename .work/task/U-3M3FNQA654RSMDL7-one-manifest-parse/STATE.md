---
phase: finalize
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
- 2026-12-17 measured on c3-manifest-parse (72ddf3e): about 1.1 s of 18 s CPU saved; scrapped, D-IYT6K6F75JKW5H4Z
- 2026-12-17 phase execute → finalize
