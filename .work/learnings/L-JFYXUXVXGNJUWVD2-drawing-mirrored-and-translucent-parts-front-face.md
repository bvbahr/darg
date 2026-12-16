---
date: 2026-12-16
read_if:
  - you draw a mirrored transform or a translucent mesh
  - you touch the draw list or the normal matrix
refs:
  - src/render/transform.pmr
  - src/render/draw_list.pmr
---

# L-JFYXUXVXGNJUWVD2 Drawing mirrored and translucent parts: front face per draw, winding tested on the screen, glTF alpha only for BLEND

## Observation
- A mirroring transform needs glFrontFace per draw, not a global cull setting; the normal matrix is one 3x3 uniform per draw worked out on the CPU, not an inverse per vertex, and tested headless; glDrawElements with an element buffer in the vertex array takes a null offset.
- Winding is tested on what the screen shows (a projected triangle's signed area), so the test agrees with GL's rule and not with the code.
- glTF alpha counts only for alphaMode BLEND. Opaque draws keep their order before translucent ones, farthest first; sort_by is not stable, so the order of adding is the tie-break.

## Why it matters
A wrong mirror shows as inside-out far-side wheels, which a frame read-back at the centre does not catch.
