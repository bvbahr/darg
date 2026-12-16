---
status: accepted
date: 2026-12-16
read_if:
  - you change the chase camera or its content
  - you add a camera that follows a body
refs:
  - src/camera_rig/chase.pmr#advance
  - src/camera_rig/chase.pmr#eye
  - src/content/chase_camera.pmr#agreeing
  - content/chase_camera.json
supersedes:
  - D-447YERD6PZCFC5AJ
---

# D-N3FAFU7XMJHXQXKO The chase camera keeps only an eased heading and the player's view, places its eye from the body each frame, and owns its lens as content

## Context
S1's camera kept a fixed world-frame offset from the stand-in, and that decision said a vehicle slice would replace it with a proper chase camera. S4 drives the 4x4, so the owner needs a view that stays behind the car as it turns, and that they can turn, tilt and zoom.

## Decision
The chase camera keeps only an eased heading, the player's turn, pitch and distance. It places its eye from the followed body's pose every frame, behind that heading. Its lens and every feel figure live in their own content document, content/chase_camera.json, and scene.json no longer carries a camera. That document refuses a lens whose near or far plane could clip the followed point at any allowed distance.

## Why
State kept apart from the body's place means a jump, a reset or a recovery needs no special case: the next frame's eye is behind wherever the body now is. The feel figures are the owner's to tune, so they are content. The lens is refused on load because only the loader sees every allowed distance at once.

## Consequences
The figures shipped are first guesses for the owner to judge by feel. A camera that should lag the body's position as well as its heading would need positional state, which this design leaves out on purpose.
