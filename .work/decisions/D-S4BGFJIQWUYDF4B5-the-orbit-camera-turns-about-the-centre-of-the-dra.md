---
status: accepted
date: 2026-12-16
read_if:
  - you retune the orbit view or put scenery behind the showcase
  - you add a camera to the switch
refs:
  - src/camera_rig/orbit.pmr#Orbit
  - src/main_test.pmr#test_gl_the_chase_and_orbit_views_draw_the_driven_car
---

# D-S4BGFJIQWUYDF4B5 The orbit camera turns about the centre of the drawn bounds, is tuned by its own content document, and is proved by a test inside the window's package

## Context
S2 owns an orbit view of the assembled 4x4, and its CI proof must show the vehicle, not only a non-blank frame.

## Decision
The orbit turns about the centre of the vehicle's drawn bounds, not its mass centre, because main loads the look and not the assembly. Its tuning is a content document that shares the free camera's bindings, and one switch goes round the cameras rather than taking a key per camera. The CI proof is a test in package main (see the ref) that goes through main's own choices, so the vehicle's centre is projected by the camera that drew it and the clear colour comes from the scene, instead of checking a captured file.

## Why
The view frames what is drawn. A check through main's own functions cannot drift from what main shows.

## Consequences
- The smoke needs some sky in view, wherever the view leaves it: the scene's sky colour is what shows the frame was cleared as the scene says, so a retuning that shows none fails it.
