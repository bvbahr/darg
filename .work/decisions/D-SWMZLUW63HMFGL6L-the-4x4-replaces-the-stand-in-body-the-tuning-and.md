---
status: accepted
date: 2026-12-17
read_if:
  - you add a body's number or colour to the tuning or the look
  - you change what the game drives or draws
refs:
  - content/tuning.json
  - content/look.json
  - src/sim/sim.c3
  - src/view/car_drawing.c3
supersedes:
  - D-5QPQAKHDDV467M6W
---

# D-SWMZLUW63HMFGL6L The 4x4 replaces the stand-in body: the tuning and the look carry no stand-in

## Context
S4 PR 3 has the game drive the classic 4x4 and retires the stand-in cube that D-5QPQAKHDDV467M6W made content.

## Decision
The tuning and the look carry no `stand_in` section, and a document that still has one is refused. The car's figures are the rig's, derived from the pinned assembly, the typed vehicle and the vehicle tuning; what it looks like is the assembly's models, drawn from the car's own bodies.

## Why
A stand-in's extent was one half-extent shared by collision and drawing so that the two could not drift. The 4x4 keeps that guarantee another way: its collision boxes and its drawn parts come from the same assembly, and the drawing follows the bodies the simulation steps.

## Consequences
A change to how the car drives is a vehicle tuning edit; a change to how it looks is a change of vehicle. The ground and the scene's colours stay the look's.
