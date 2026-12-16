---
status: accepted
date: 2026-12-16
read_if:
  - adding a key or a script feature
  - relying on a scripted run's screenshot
refs:
  - src/script.goose#command_at
  - src/darg.goose#drive
---

# D-ZAA42NSQAI672DDV A scripted run guarantees the simulation, not the picture

## Context
A driving script (`--script`) replays commands for screenshots and checks by hand; the window also has keys that change the simulation (reset, F5) and keys that change only the view.

## Decision
A scripted run guarantees the simulation, not the picture. The script is the only source of sim commands, counted in whole frames and stepped without the stall cap, so every run steps the same; reset, F5 and the driving devices do nothing in it. The view's controls (chase camera, F1, Tab, Escape) stay live, as they change nothing simulated.

## Why
It keeps the command boundary (D-F3G7J4PTL2L7V7IN) the one way into the simulation and makes a scripted run repeatable, while still letting its watcher look around.

## Consequences
A screenshot repeats only when the view's controls are left alone.
