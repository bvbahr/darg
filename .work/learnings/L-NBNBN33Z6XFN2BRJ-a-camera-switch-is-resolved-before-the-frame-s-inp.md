---
date: 2026-12-16
read_if:
  - you route input between cameras or modes
  - you read the mouse or its wheel through SDL
refs:
  - src/camera_rig/viewer.pmr#switched
  - src/input/devices.pmr
---

# L-NBNBN33Z6XFN2BRJ A camera switch is resolved before the frame's input is routed, and mouse look is set when its button changes

## Observation
- A mode switch read in the same frame as the input it routes must be resolved before any of that input is routed, or the frame splits between the two modes: driving with the old camera and flying with the new.
- SDL's relative mouse mode is set only when the look button changes, not every frame, and the wheel's notches are kept as a remainder because a high-resolution wheel reports fractions of one. SDL3's wheel direction can be flipped by the device.

## Why it matters
Both are device-facing behaviours the headless tests cannot see, so the switch is tested as a pure step on commands and the SDL calls are left to mise run smoke and a look at the frames.
