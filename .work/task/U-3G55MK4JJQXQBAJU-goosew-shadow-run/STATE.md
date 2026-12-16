---
phase: execute
parent: U-H2GKZYCQLINLK324
owner:
  - claude
created: 2026-12-16
success_criteria:
  - goosew is pinned (release tag and archive digest) and fetched outside the repo, locally and in CI
  - darg's headless tests are compiled with goosew and run under Node; what builds and what fails (the physics package's C, the stdlib differences) is recorded with the exact errors
  - A CI job on pull requests runs the shadow build and reports its result without ever failing the PR
---

# task/goosew-shadow-run

## Purpose
The owner wants darg's code shadow-run through goose-to-wasm (goosew), a third-party Goose compiler targeting WebAssembly, to learn early what a browser build (B-6FX6H4Z5KAKNEGJ6) would hit, without gating anything.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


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
