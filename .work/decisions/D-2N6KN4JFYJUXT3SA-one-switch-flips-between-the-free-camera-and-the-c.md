---
status: accepted
date: 2026-12-16
read_if:
  - you add a camera, a mode or a binding that shares W A S D
  - you change what the camera switch does
refs:
  - src/camera_rig/viewer.pmr#switched
  - src/camera_rig/viewer.pmr#drives
---

# D-2N6KN4JFYJUXT3SA One switch flips between the free camera and the chase camera, and only the chase camera drives

## Context
The free camera flies on the same keys a driver uses, and the course is judged from both views.

## Decision
One switch (Tab, a gamepad's back button) flips between the free camera and the chase camera. Only the chase camera drives; the free camera keeps its pose while it is hidden.

## Why
With one switch the free camera and driving share W A S D with no mode of their own, so neither needs a second set of bindings or a held modifier, and the free camera is where it was left when it is shown again.

## Consequences
- A frame resolves the switch before it routes any input (L-NBNBN33Z6XFN2BRJ).
- Only the gamepad in use switches.
- A third view joins the same cycle, as the orbit view did.
