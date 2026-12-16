---
phase: execute
parent: U-ICF7XXGQ3VCBUY5G
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A C3 program built with c3c 0.8.7 (through mise) and the c3lang/vendor sdl3 and opengl bindings at bd2c686 opens an SDL3 window with a GL context and draws a lit, depth-tested, rotating 3D box with a perspective camera, against this host's SDL 3.2.10
  - 'Evidence on this host: screenshots and a short clip captured under Xvfb with Mesa, plus the exact build and run commands, linked for the owner through dert'
  - 'Every fix the vendored bindings needed (version gap: they declare SDL 3.5.0 and name C3 0.8.1) is listed, and findings on the five evaluation dimensions are in Harvest, separating C3 from SDL3, GL, Mesa and the bindings'
---

# task/sdl3-gl-spike

## Purpose
Show that C3's vendor SDL3 and OpenGL bindings compile, link and draw a lit, depth-tested 3D scene with c3c 0.8.7 on this host, before anything is built on them (D-YD3AIBGP4RRUNQEF). Diagnostic: findings and evidence are kept; the spike code lives in scratch and is not the renderer.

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
