---
status: accepted
date: 2026-12-16
read_if:
  - you draw, open a window or read input devices
refs:
  - pomarlang:vendor/sdl3.pmr
  - pomarlang:vendor/gl.pmr
---

# D-L2CXEDKE2I65SMW6 The pomar line draws with SDL3 and OpenGL, after a spike

## Context
pomar v0.1.0 ships bindings for raylib, and for SDL3 with OpenGL. Its examples show neither drawing a lit vehicle scene.

## Decision
The pomar line draws with SDL3 and OpenGL, after a spike that shows them working on this host (owner, pomar kickoff sheet, question renderer: "spike it first to see it work").

## Why
The owner chose explicit control over the shorter route; it is also the binding with a documented browser path, should the browser come back. The spike tests the binding before anything is built on it.

## Consequences
- If the spike fails, the renderer goes back to the owner with the spike's evidence, not silently to raylib.
