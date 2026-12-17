---
phase: finalize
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
Close: the owner's ratings are in the report, and their weights are in the project's context for the written evaluation.
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Report, exercise, coders' reports and diaries, lead's probes and both reviews: gpc21:/opt/coding/share/darg/language-comparison (shelf, pushed)
- Subjective section: three coders, orders Goose/pomar/C3, pomar/C3/Goose and C3/Goose/pomar
- Review by astra: nine findings, all acted on; its second pass left four wording fixes, applied in its own words and not reviewed again
- Owner's sheet: rating.ask.json beside the report, `dert check` sound; all five questions answered 2026-12-17 and added to the report, with pomar's closed development (GitHub: one commit per release, two so far)

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] backlog: main's pre-push check should not depend on which python3 is first on PATH (B-TWBWVW6LHTCCHWBW)

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 the host's python3 shim fails main's pre-push check inside its copy (L-VAZVC6ILMWP4ORKQ); pushed with /usr/bin ahead on PATH, every check still run
- 2026-12-17 phase execute → finalize
