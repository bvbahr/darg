---
status: accepted
date: 2026-12-16
read_if:
  - changing the stepper or the frame clock
  - a step is lost or gained over a run of frames
refs:
  - src/sim/stepper.pmr#Stepper
  - src/content/tuning.pmr#STEP_HZ_LEAST
  - src/main.pmr#Clock
---

# D-CFUXNLI7CECWZBD7 The stepper counts whole clock ticks, and a scripted frame is one tick

## Context
A float sum of frame lengths, or a frame length rounded to nanoseconds, lands a hair either side of a step's boundary and loses a step over a scripted run: three frames of 144 Hz gave 4 steps, not 5, at 240 Hz.

## Decision
The stepper's clock is exact, whole ticks with no rounding, and a scripted frame is one such tick. A step rate under 8 is refused.

## Why
An exact clock makes a scripted run reproduce on any host; a float tolerance would only move the miss. The catch-up budget is 8/60 s, which at under 8 steps a second is zero steps, so tuning refuses such a rate. The representation is the ref's.

## Consequences
A scripted frame rate must be a whole number. The budget is the same wall time at every step rate.
