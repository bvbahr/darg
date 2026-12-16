---
phase: initialize
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - darg's milestone 1 (physics and vehicles) runs in pomar on Linux
  - A written evaluation of pomar, drawn from this project's learnings and set against the Goose line's, is in the owner's hands
---

# project/darg-pomar

## Purpose
darg's vehicle-physics playground built a second time, in pomar instead of Goose, beside the Goose line, so the two languages can be judged on the same game. pomar is the owner's pick; source at ~/devel/pomarlang (v0.1.0).

## Scope
In: TODO
Out: TODO

## Context & constraints
- pomar is pinned to release v0.1.0 (tag v0.1.0, b5e8c70), the owner's choice: its linux-x64 release tarball is the toolchain, and ~/devel/pomarlang (checked out at that tag) is the source to read.
- The branch `pomar` forks darg's main at 17a8933, so it carries the Goose line's units and records; which of them carry over is open (Next).

## Next
- Held on the owner's kickoff sheet (shelf pomar-kickoff/pomar-kickoff.ask.json, reviewed by astra): parity and evaluation dimensions, the inherited units and records, CI branch, platforms, physics engine, renderer. Its answers fill Scope and move the project to execute.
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
