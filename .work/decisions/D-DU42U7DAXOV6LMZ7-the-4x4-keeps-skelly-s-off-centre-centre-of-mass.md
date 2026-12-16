---
status: accepted
date: 2026-12-16
read_if:
  - the 4x4 pulls to one side
  - moving a vehicle's centre of mass
refs:
  - src/tests/drive_tests.goose#accelerates
  - src/tests/theory.goose#lighter_rear
---

# D-DU42U7DAXOV6LMZ7 The 4x4 keeps skelly's off-centre centre of mass

## Context
Skelly's assembly puts the 4x4's centre of mass 0.02455 m right of the midline (x = -0.02455, left is +x). Under full throttle the car turns right: 4.9 degrees in 9 s at 60 Hz with 4 sub-steps.

## Decision
The 4x4 keeps skelly's centre of mass. W2.1's control is a copy with its centre moved onto the midline and each corner's load share worked again for it.

## Why
The pull comes of the solver's sub-step, not of the car: it shrinks with the sub-step (0.96 degrees at 1/960 s, 0.22 at 1/1920 s) and the centred control drifts 0.008 degrees. Moving the centre would make darg's car differ from skelly's (D-S67DLKNZNYBBPKGY) to hide a solver effect.

## Consequences
- The lighter rear wheel is the rear left, which locks first under a full brake pedal (B-M2ZORRAUOBJSWMKJ).
- How to stop the drift is the owner's open question (B-5OBP6ABKE24XUF6S).
