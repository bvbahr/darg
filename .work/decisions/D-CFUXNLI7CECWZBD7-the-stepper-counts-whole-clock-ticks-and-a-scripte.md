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
The stepper keeps its pending time as an integer in units of 1 / (step_hz x tick_hz) seconds. A scripted run feeds it one tick per frame at a whole frame rate; real time uses nanosecond ticks. step_hz under 8 is refused.

## Why
Integer counting is exact and never negative, so a scripted run reproduces on any host. The catch-up budget is 8/60 s; under 8 steps a second it would be zero steps, so tuning refuses such a rate. A float tolerance would only move the miss.

## Consequences
A scripted frame rate must be a whole number. The budget is the same wall time at every step rate.
