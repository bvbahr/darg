---
status: accepted
date: 2026-12-16
read_if:
  - you retune the orbit view or put scenery behind the showcase
  - you add a camera to the switch
refs:
  - src/camera_rig/orbit.pmr#Orbit
  - src/main_test.pmr#test_gl_the_orbit_view_draws_the_showcased_vehicle
---

# D-S4BGFJIQWUYDF4B5 The orbit camera turns about the centre of the drawn bounds, is tuned by its own content document, and is proved by a test inside the window's package

## Context
S2 owns an orbit view of the assembled 4x4, and its CI proof must show the vehicle, not only a non-blank frame.

## Decision
The orbit turns about the centre of the vehicle's drawn bounds, not its mass centre, because main loads the look and not the assembly. Its tuning is a content document that reuses the free camera's bindings, and the switch goes round free, chase and orbit rather than taking a key per camera. The smoke is a test_gl_ test in package main that builds the stage and picks the camera through main's own functions, so the vehicle's centre is projected by the camera that drew it and the clear colour comes from the scene, instead of checking a captured PPM.

## Why
The view frames what is drawn. A check through main's own functions cannot drift from what main shows.

## Consequences
- The smoke's corner holds sky only for the shipped opening: retuning the document or adding scenery behind the showcase can fail it, and it names the corner when it does.
