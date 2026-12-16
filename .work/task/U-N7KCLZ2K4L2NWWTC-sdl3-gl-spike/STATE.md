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
In: one pomar program in `spike/sdl3-gl/` (a lit, rotating box through a still pillar, perspective camera, depth test), a script that checks, builds and captures it, a release binary the owner can run on a real display, findings in Harvest.
Out: the renderer itself, input beyond Escape and close, a browser build, any edit to pomarlang.

## Context & constraints
- pomar v0.1.0 from the release archive (sha256 checked), unpacked under /scratch/agent2/darg/sdl3-gl-spike/toolchain; not installed into ~.
- SDL3 is the host's Debian package libsdl3-dev 3.2.10+ds-1, installed by the owner; vendor/sdl3.pmr is generated from 3.4.2 headers.
- No display: Xvfb with Mesa llvmpipe. Builds, captures and temporary files under /scratch/agent2/darg/sdl3-gl-spike.

## Next
Owner runs the release binary on a real display (requirements under Evidence). Then finalize: harvest the findings into learnings and the renderer decision's follow-up.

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
- 2026-12-16 toolchain v0.1.0 unpacked and checked; SDL3 switched from a source build to the owner's libsdl3-dev 3.2.10 before any build began
- 2026-12-16 spike/sdl3-gl draws the lit, depth-tested box under Xvfb; release binary built for the owner's display
