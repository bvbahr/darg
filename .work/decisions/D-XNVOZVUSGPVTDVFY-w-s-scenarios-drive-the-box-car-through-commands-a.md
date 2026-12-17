---
status: accepted
date: 2026-12-17
read_if:
  - you add or port a W scenario or its prediction
refs:
  - src/box_car/driver.c3
  - src/box_car/theory.c3
  - src/box_car/harness.c3#touches
---

# D-XNVOZVUSGPVTDVFY W's scenarios drive the box car through commands and are judged against theory worked apart from the driver

## Context
W's scenarios carry Goose's gates onto the C3 box car. A scenario that drives the car through a path of its own, or checks against a prediction built from the same code it tests, can pass on a fault it shares with the prediction.

## Decision
A scenario drives the box car through S1's command and the box car's driver: a brake beats the throttle, the throttle is the constant drive (its torque a parameter, the steady figure by default), a steer to the right is a negative joint angle, and the pedal and handbrake torques are read from the golden. Its defaults are the same at every rate (sleep off), the game's rate changing only the step and the sub-steps, on Goose's ground. Predictions come from the theory over the spec and are worked independently of the driver: the Ackermann angles from the turn's radius, the roll as Goose's sprung-body formula, the squat and dive from the whole car (ruling 3b). The harness counts a tyre as on a body by any contact point that is closed or pushed in the step. A bank is composed after the tilt, as Goose's ground frame is.

## Why
One command path means W2.3's high torque and every other drive run the code the game will run. A prediction that shares the driver's formula would hide the driver's fault. A rolling wheel's last sub-step reads no load (L-7GPZS5R3EZML2HV3), so a touch counted from it alone would miss contact. Equal defaults at every rate mean a difference between rates is the step's, not the setup's.

## Consequences
S4 moves these scenarios onto the 4x4 by swapping the fixture behind the seam; the driver and the theory's spec-reading functions are what it replaces or recomputes.
