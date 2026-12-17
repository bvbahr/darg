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
The course is some 1 km across and the free camera's far plane is 1200 m. A marker 5 mm above its ground (a painted line, a decal) must show over it from the home view, a kilometre away. The window's depth buffer is 24 bit, and a perspective projection spends most of it close to the near plane.

## Decision
The fragment shader writes `gl_FragDepth = log2(1/gl_FragCoord.w + 1) * uLogFar` with `uLogFar = 1 / log2(far + 1)`, per fragment: a vertex-stage value would be wrong on large triangles, as the log of an interpolated depth is not the interpolated log. `Renderer.draw_from` takes the far plane for it. A render check draws a marker 5 mm over a 4 km ground from four distances out to the far plane and requires it over at least 80 of 81 sampled points.

## Why
Under Mesa with perspective 24-bit depth the marker showed over its ground at 72 of 81 points at 47 m, 0 at 471 m, 40 at 943 m and 57 at 1132 m; with logarithmic depth it is 81 of 81 at each. The step of the logarithmic depth is about 0.4 mm at 1000 m, under the 5 mm, and constant in proportion to distance. A reversed-Z float depth buffer needs a context the window does not ask for; pushing the near plane out costs the close view.

## Consequences
Writing the depth turns off the early depth test, a cost the course's few draws do not feel. A shader that draws into the scene writes the same depth, or its fragments fight the rest.
