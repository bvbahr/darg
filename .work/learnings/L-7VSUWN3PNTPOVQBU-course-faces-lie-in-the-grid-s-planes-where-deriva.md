---
date: 2026-12-16
read_if:
  - you draw a pattern from world coordinates on the course's geometry
refs:
  - src/render.goose#FRAGMENT_SHADER
---

# L-7VSUWN3PNTPOVQBU Course faces lie in the grid's planes, where derivatives are noise

## Observation
Course elements sit on whole metres, so the flat-shaded hulls have faces lying exactly in the 1 m grid's planes (the course slab's front face at a whole z). There a coordinate does not change across the face, its screen-space derivative is rounding noise, and a derivative-based test divides noise by noise: the face flickered between all line and none in a herringbone. Far from the origin a float is also too coarse to tell a small footprint's two ends apart unless the coordinate is first taken within its cell.

## Why it matters
A procedural pattern over the course's geometry meets the degenerate case on purpose, not by chance; it needs a defined answer for it (here, a face in a grid plane takes none of that plane's lines), not a guard against division by zero.
