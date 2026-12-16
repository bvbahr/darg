---
status: accepted
date: 2026-12-16
read_if:
  - changing what a reload does
refs:
  - src/darg.goose#drive
---

# D-D27DHMNKZT2EEBU4 F5 restarts the drive under the tuning read again

## Context
F5 reads the tuning again while the game runs. The step rate, gravity, the vehicle and the start are all built into the running world.

## Decision
F5 restarts the drive under the tuning read again, at the start it names, instead of changing the running world. The new tuning is checked whole, start and vehicle included, before the running drive is let go. The owner kept this as built (sheet s4-feel).

## Why
One path for every key is simpler and cannot leave half a change applied, and a refused reload costs nothing.

## Consequences
A reload loses the car's place and speed; trying a tuning mid-drive means driving back.
