---
status: accepted
date: 2026-12-16
read_if:
  - you draw, open a window or read input devices
  - you change a vendored binding
refs:
  - c3-vendor:libraries/sdl3.c3l/version.c3i
  - c3-vendor:libraries/opengl.c3l/manifest.json
---

# D-YD3AIBGP4RRUNQEF The C3 line draws with SDL3 and OpenGL after a spike, fixing the vendored binding where it must

## Context
c3lang/vendor's bindings name C3 0.8.1, and its SDL3 binding declares SDL 3.5.0, while this host and the pomar line's CI run older SDL3 releases; the pomar line met a link failure on a function C3's binding also declares (owner, C3 kickoff sheet, question renderer).

## Decision
The C3 line draws with SDL3 and OpenGL, after a spike that compiles, links and runs a lit, depth-tested box with c3c 0.8.7 against the SDL3 on this host and in CI. The lead may fix the vendored binding, and comes back to the owner only if SDL3 with OpenGL cannot work.

## Why
The same renderer stack as the pomar line narrows the renderer differences between those two lines. The spike tests the binding's version gap before anything is built on it.

## Consequences
- Each binding fix is recorded as a learning, as evidence on the vendor bindings for the evaluation.
- A failed spike goes back to the owner with its evidence, not silently to raylib.
