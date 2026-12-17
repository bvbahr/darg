---
phase: execute
parent: U-H2GKZYCQLINLK324
owner:
  - lead (Opus 5.5)
  - coder Sonnet 5.5
created: 2026-12-17
success_criteria:
  - a commit runs only the per-commit checks that keep history coherent (dp check --staged, the commit-msg lint), in seconds
  - a push runs mise run check on each pushed commit's tree, blocking the push if it fails
  - mise run test runs named test modules when asked, and the full suite by default; CI still runs the full check and suite on every pull request
  - AGENTS.md says when the full suite runs and when a targeted run is enough
---

# task/selective-checks

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
A Sonnet coder implements the brief /opt/coding/share/darg/s5/selective-checks-brief.md; astra reviews.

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
- 2026-12-17 owner, 2026-12-17: be more selective with checks; run the full test suite less often; the pre-commit check becomes a pre-push check
- 2026-12-17 targeted test modules: mise run test -- <module>…, unknown names fail
- 2026-12-17 pre-commit keeps dp check --staged; pre-push runs mise run check on each pushed tip
