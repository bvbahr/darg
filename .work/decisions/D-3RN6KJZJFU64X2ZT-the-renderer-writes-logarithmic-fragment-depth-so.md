---
status: accepted
date: 2026-12-17
read_if:
  - you change the depth buffer, the projection's near or far plane, or what a shader writes to gl_FragDepth
  - a thin marker or a decal flickers against the surface under it at a distance
refs:
  - src/gl/renderer.c3
  - src/render_check/depth.c3
---

# D-3RN6KJZJFU64X2ZT The renderer writes logarithmic fragment depth, so a marker 5 mm above its ground holds over the course

## Context
The course is some 1 km across, and a marker 5 mm above its ground must show over it from the home view. The window's depth buffer is 24 bit, and a perspective projection spends most of it close to the near plane, so at the course's distances the marker and its ground z-fight.

## Decision
The renderer writes a logarithmic depth per fragment, and the render check holds it against that marker from near to the far plane, in either draw order.

## Why
It keeps a fixed share of the distance everywhere, so the 5 mm survives out to the far plane. It is written per fragment because a value made per vertex is wrong on a large triangle. A reversed-Z float buffer needs a context the window does not ask for, and pushing the near plane out costs the close view.

## Consequences
Writing the depth turns off the early depth test, a cost the course's few draws do not feel. A shader that draws into the scene writes the same depth, or its fragments fight the rest.
