---
date: 2026-12-16
read_if:
  - you draw a mirrored transform or a translucent mesh
  - you touch the draw list or the normal matrix
refs:
  - src/render/transform.pmr
  - src/render/draw_list.pmr
  - src/render/transform_test.pmr
---

# L-JFYXUXVXGNJUWVD2 Drawing mirrored and translucent parts: a mirror turns the winding per draw, and winding is tested on the screen

## Observation
- A mirroring transform reverses winding, so the front face is a property of each draw, not of a global cull setting; the normal matrix is likewise per draw.
- Winding is tested on what the screen shows (a projected triangle's signed area), so the test agrees with GL's rule and not with the code under test.
- glTF alpha counts only for alphaMode BLEND; translucent draws follow the opaque ones, farthest first, with a stable tie-break because the sort is not stable.

## Why it matters
A wrong mirror shows as inside-out far-side wheels, which a frame read-back at the centre does not catch.
