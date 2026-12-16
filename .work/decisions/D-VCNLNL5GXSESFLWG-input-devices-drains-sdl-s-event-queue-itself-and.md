---
status: accepted
date: 2026-12-16
read_if:
  - you change input, add a device or handle a window event
refs:
  - src/input/devices.pmr#pump
---

# D-VCNLNL5GXSESFLWG input/devices drains SDL's event queue itself, and reads the keyboard from SDL's key state

## Context
SDL has one event queue. The binding's window poll (sdl3::GlWindow.poll) reads it for quit and resize.

## Decision
src/input/devices drains the queue and the window's own poll is not used. The keyboard is read from SDL's key state, which that drain keeps current.

## Why
GlWindow.poll swallows every event it reads, gamepad arrivals and departures included, so a second reader would never see a pad plugged in.

## Consequences
- Every event darg reacts to goes through devices' drain, window events included.
