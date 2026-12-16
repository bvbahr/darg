---
status: accepted
date: 2026-12-16
read_if:
  - you add a command a press triggers
  - you change how reset or restart presses reach a step
refs:
  - src/input/bindings.pmr#merged
---

# D-ST72VUWVRY4FZCSU Presses of one action between two steps are one press

## Context
Reset and restart are presses a step must act on exactly once (DESIGN §1: a press in a frame of zero steps is taken by the next step; a frame of several steps takes it once, at its first). Two presses of one action can arrive before any step takes the first.

## Decision
Presses of one action between two steps are one press.

## Why
Reset and restart are idempotent at a step: doing either twice with no step between leaves the car where doing it once does. Keeping a count would add state that changes nothing a person can see, and DESIGN's exactly-once rule is per step, not per press.

## Consequences
A command that is not idempotent at a step (none today) would need a counted latch instead.
