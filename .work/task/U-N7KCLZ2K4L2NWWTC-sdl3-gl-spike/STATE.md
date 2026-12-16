---
phase: execute
parent: U-FICPOEGLQKZ4SZ6R
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A pomar program built with the pinned v0.1.0 toolchain opens an SDL3 window with a GL context and draws a lit, depth-tested, rotating 3D box with a perspective camera
  - 'Evidence on this host: screenshots and a short clip captured under Xvfb with Mesa, plus the exact build and run commands, linked for the owner through dert'
  - Findings on the five evaluation dimensions (toolchain, friction, FFI, correctness, performance) are listed in the task's Harvest, separating pomar from SDL3, GL and Mesa
---

# task/sdl3-gl-spike

## Purpose
Show that pomar v0.1.0's vendored SDL3 and OpenGL bindings open a window and draw a lit, depth-tested 3D scene on this host, before anything is built on them (D-L2CXEDKE2I65SMW6). Diagnostic: the findings and evidence are kept; the spike code is not the renderer.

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
