---
status: accepted
date: 2026-12-16
read_if:
  - you change the renderer's depth or projection
  - you add a camera or lens
refs:
  - src/render/render.pmr
  - src/render/camera.pmr#Camera
---

# D-SJHHBJA67XCLKGHY Depth is written logarithmically, so a camera carries its far distance

## Context
Twenty-four bit projection depth resolves about 0.13 m at the home pose's 470 m. The course's surfaces lie 2 cm apart, so the paved layer striped through the base from the home pose.

## Decision
The renderer writes depth as log2(1 + w) over log2(1 + far), so every camera carries its far distance.

## Why
Resolution that follows distance keeps layers of a few centimetres apart at hundreds of metres, which a 24-bit projection depth did not.

## Consequences
- A camera built without a far distance cannot be drawn.
- The depth test and any later depth read follow the logarithmic value, not the projection's.
