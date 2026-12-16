---
status: accepted
date: 2026-12-16
read_if:
  - you change the camera or start the vehicle slice
refs:
  - src/stage/stage.pmr#draw
---

# D-447YERD6PZCFC5AJ S1's camera keeps a fixed world-frame offset from the stand-in

## Context
S1 needs a view of the stand-in moving and turning; a chase camera needs a vehicle to chase.

## Decision
The camera keeps the scene's fixed world-frame offset from the interpolated stand-in. A proper chase camera belongs to the vehicle slice.

## Why
A fixed offset never degenerates, and a turn shows as the wedge turning against the ground, which is what S1 must show.

## Consequences
- The view does not follow the stand-in's heading; the vehicle slice replaces this camera rather than extends it.
