---
created: 2026-12-16
---

# B-2GOSRM6PNZ6K6DDA Make the orbit smoke's corner check robust to retuning and scenery

## Why
The smoke's top-left corner is sky only for the shipped orbit opening, so retuning content/orbit_camera.json or putting scenery behind the showcase can fail it (D-S4BGFJIQWUYDF4B5); it names the corner, but the cause is then a test assumption.

## Done-when
- the corner is chosen from the scene's own sky or horizon, or a retuning that moves it fails with the reason stated in the tuning's own test

## Notes
TODO
