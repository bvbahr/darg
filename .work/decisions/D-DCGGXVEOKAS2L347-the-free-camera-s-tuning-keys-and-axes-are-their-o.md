---
status: accepted
date: 2026-12-16
read_if:
  - you change the free camera's content or pitch
  - you add a camera that has its own bindings
refs:
  - src/content/free_camera.pmr#FreeCamera
  - src/camera_rig/view.pmr#View.home
---

# D-DCGGXVEOKAS2L347 The free camera's tuning, keys and axes are their own content document, with a pitch limit of 85 degrees

## Context
The DESIGN put the camera's tuning in tuning.json and its keys in controls.json, with a pitch limit of 89 degrees. W was changing the tuning document in the same period, and the render's Camera.looking refuses a view within 0.999 of straight up.

## Decision
The free camera's tuning, keys and gamepad axes are one content document of their own, content/free_camera.json, read by src/content/free_camera. Its pitch limit is 85 degrees, and the home pose's pitch is refused at load when it passes the limit.

## Why
The camera is view state, not simulation tuning or a driving binding, so it has its own document as it has its own command boundary. The document's reader refuses a pitch above 87 and render refuses a view near straight up; 85 stays clear of both, where 89 would have been refused by the renderer at the limit.

## Consequences
- Editing the camera never touches tuning.json or controls.json, and W's tuning changes did not meet S3's.
- A later camera (the orbit view) follows the same shape: its own document, its own loader.
