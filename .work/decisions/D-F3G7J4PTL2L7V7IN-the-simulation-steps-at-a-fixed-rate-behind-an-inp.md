---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you connect input, time or rendering to the simulation
  - you add networking, replays or headless tests
refs:
---

# D-F3G7J4PTL2L7V7IN The simulation steps at a fixed rate behind an input-command boundary

## Context
There is no multiplayer in milestone 1, but mork's model is a server that alone decides what happens (kickoff sheet, question networking).

## Decision
The simulation steps at a fixed rate, separate from rendering, and takes player input only through a boundary of plain commands, so a server can own the simulation later without a rewrite.

## Why
It costs little now, and a simulation that reads devices or frame times directly is expensive to make authoritative afterwards. A fixed step also makes tuning and tests repeatable.

## Consequences
- Simulation code never reads a device, a window or the frame clock; rendering interpolates between steps.
- Keyboard and gamepad differ only in the commands they produce, so steering assistance for digital input lives on the input side of the boundary.
- Replays and headless tests (B-QHZIXXYOB5GS2AVA) can feed recorded commands without a window.
