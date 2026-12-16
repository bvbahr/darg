---
phase: initialize
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - darg's milestone 1 (physics and vehicles) runs in C3 on Linux
  - A written evaluation of C3, drawn from this project's learnings and set against the Goose and pomar lines', is in the owner's hands
---

# project/darg-c3

## Purpose
darg's vehicle-physics playground built a third time, in C3 beside the Goose and pomar lines, so the three languages can be judged on the same game. C3 is the owner's pick; source at ~/devel/c3c (v0.8.7).

## Scope
In: TODO
Out: TODO

## Context & constraints
- C3 is pinned to release v0.8.7 (tag v0.8.7, 90de6bb): its linux release tarball is the toolchain, and ~/devel/c3c (checked out at that tag) is the source to read. The vendor bindings (sdl3, opengl, raylib6, glfw) live in c3lang/vendor, read at ~/devel/c3-vendor (bd2c686).
- The branch `c3` forks darg's main at d4e4fb3 (the Goose line with S4 closed and S5's slices open), so it carries the Goose line's units and records; which of them carry over is open (Next).
- The pomar line (branch `pomar`) already runs the same experiment; its kickoff answers and records are the precedent this line is set beside.

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
- Held on the owner's kickoff sheet (shelf c3-kickoff/c3-kickoff.ask.json, reviewed by astra, review-1.md beside it): parity and evaluation, the inherited units and records, the Goose source, CI, platforms, physics engine, Box3D's build, renderer, the C3 and bindings pin, the driving session. Its answers fill Scope and move the project to execute.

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
- 2026-12-16 kickoff sheet reviewed (astra, needs changes: Box3D's build, the SDL3 binding's version gap, the inherited workflows, the vendor pin, the host's capacity) and revised; handed to the owner
