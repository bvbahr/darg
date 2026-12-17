---
phase: execute
parent: U-H2GKZYCQLINLK324
owner:
  - BR
  - claude
created: 2026-12-17
success_criteria:
  - A report on the dert shelf compares the three lines on toolchain, development friction, FFI, correctness and ecosystem, each finding marked as caused by the language or a library and as measured or not, gaps shown
  - The report has a separate subjective section on how nice each language and its tooling is to work with, drawn from the same exercise written in all three by coders who each wrote all three in a different order
  - Step cost is left out, and raw effort, commits and delivery speed are not scored (owner, 2026-12-17)
  - An independent review finds no unsupported claim left, and the owner can add their own rating on a sheet
---

# task/preliminary-language-comparison

## Purpose
Give the owner a preliminary comparison of the Goose, pomar and C3 lines at the point all three share, the drivable 4x4 (S4), before S5 and the feel verdicts are in. It informs the later go/no-go and does not replace the written evaluations.

## Scope
In: the two sources DESIGN.md names, the report, its review, the owner's rating sheet.
Out: step cost, effort and delivery speed as scores, naming a winner, any change to the pomar or c3 branch.

## Context & constraints
The comparison point is S4: closed on Goose, driving on pomar with three W gate tasks held on the owner, code complete on C3 and awaiting the owner's first drive. The pins compared are the lines' own.

## Next
Three coders write the exercise while the lead reads the record and the ecosystems; then the report, its review and the owner's sheet.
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
- [ ] backlog: main's pre-push check should not depend on which python3 is first on PATH; the host's mise shim fails it in the pushed copy

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 the host's python3 shim fails main's pre-push check inside its copy (L-VAZVC6ILMWP4ORKQ); pushed with /usr/bin ahead on PATH, every check still run
