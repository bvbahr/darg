---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - The scripts under tools/ that people and CI run are mise file tasks in mise-tasks/, and the README and hooks name them
  - pomar comes from mise (its github backend lists github:bbodi/pomarlang 0.1.0) at the pinned release, in place of toolchain/pomar.pin and tools/fetch
  - mise.lock holds each tool's version and checksum, and CI installs from it
  - AGENTS.md, the hooks and CI run the checks through the mise tasks; tools/test-hooks and tools/test-check-imports (or their tasks) pass; CI green
  - astra reviewed it; a five-dimension learning
---

# task/mise-tasks

## Purpose
Run the pomar line's tasks and get its tools through mise, as the Goose line does, so setup reads the same on every line and every tool arrives pinned and checked

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-IMXVNWF3P3Y4A5QS Move the pomar line's tasks and tools to mise

### Why
The owner wants mise as the one manager of tasks and tools on all three lines (2026-12-16), so a lane's setup reads the same everywhere and every tool arrives at a pinned, checked version. The Goose line already runs its tasks as mise file tasks; the pomar line runs its own scripts under tools/ and fetches pomar by hand.

### Done-when
- The scripts under tools/ that people and CI run are mise file tasks in mise-tasks/, and the README and hooks name them
- pomar comes from mise (its github backend lists github:bbodi/pomarlang 0.1.0) at the pinned release, in place of toolchain/pomar.pin and tools/fetch
- mise.lock holds each tool's version and checksum, and CI installs from it

### Notes
The pin's policy holds unchanged (D-DZYKDUKDU4SMWJHG): a bump is a change of its own. The system packages (tools/install-packages) may stay with apt.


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
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
