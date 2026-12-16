---
status: accepted
date: 2026-12-16
read_if:
  - adding moving scenery or props
  - changing the free camera or its tuning
  - feeding input to the simulation
refs:
  - src/target.goose#pose_at
  - src/free_camera.goose#advance
  - content/look.json
---

# D-7AZD5LKLIELXLCGC A scripted target is simulation state; the free camera is view state

## Context
The course needs a moving target to inspect and a camera to inspect it with, without a vehicle, and the simulation takes input only as commands (D-F3G7J4PTL2L7V7IN).

## Decision
A scripted target's pose is a pure function of the step count, moved as a kinematic body. The free camera is view state with its own command boundary, named `free_camera` beside S1's follow `camera`, and tuned in `content/look.json` with S1's key names.

## Why
A pose computed from the step count cannot drift and replays exactly; a camera kept out of the simulation cannot change it.

## Consequences
A target turns in place at waypoints within Box3D's rotation cap, so turns count in its period. Targets that hit and are hit are S5c's.
