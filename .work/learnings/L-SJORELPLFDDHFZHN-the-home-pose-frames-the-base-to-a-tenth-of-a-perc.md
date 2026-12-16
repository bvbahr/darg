---
date: 2026-12-16
read_if:
  - you change the camera lens, aspect or home pose
  - you judge a drawn slope from a capture
refs:
  - src/camera_rig/view.pmr#View.home
  - src/camera_rig/view_test.pmr
  - src/render/render.pmr
---

# L-SJORELPLFDDHFZHN The home pose frames the base to a tenth of a percent, and a slope shows in a world-space checker, not in the light

## Observation
- The home pose at pitch -60 frames the whole base with its near corner at about 0.899 of the half-field, a tenth of a percent inside the 0.9 limit. Any change of lens, aspect, wall or base size needs the framing test rerun; it derives its corners from the shipped course, so moving a wall fails it.
- A dirt ramp on dirt ground under a high sun differs in light by a few percent, and does not show at all in a still. A checker laid in world space shows every slope without a change of lighting.
- 24-bit projection depth resolved about 0.13 m at the home pose's 470 m, so the 2 cm paved layer striped through the base; depth is written logarithmically (D-SJHHBJA67XCLKGHY).

## Why it matters
It says why the home pose has no slack to spare and why the scene's checker is content, and the stripes explain why a camera carries its far distance.
