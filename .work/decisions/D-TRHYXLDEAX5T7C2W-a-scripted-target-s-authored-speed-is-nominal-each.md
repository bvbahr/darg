---
status: accepted
date: 2026-12-16
read_if:
  - you author or read a target path
  - you compare a target's speed to its authored speed
refs:
  - src/sim/target_path.pmr#Path.build
---

# D-TRHYXLDEAX5T7C2W A scripted target's authored speed is nominal: each segment takes a whole number of steps

## Context
A path's stage boundaries are times, and a time compared to the step count needs a tolerance that no accepted duration satisfies everywhere (L-NJ5I5ZX6W4ZS7FH4).

## Decision
A target's authored speed is nominal. Each segment and dwell takes round(duration x rate) steps, at least one, so waypoints land on steps. The turn rate is nominal in the same way.

## Why
Whole steps make the timeline integer by construction, so the pose is a closed form of the step count with no tolerance and replays are bit-identical.

## Consequences
- A segment's duration differs from the authored one by up to half a step, except where the one-step minimum applies: a leg shorter than one step still takes one step, so it is covered more slowly than authored (DESIGN's example was a 0.1 m leg at 60 m/s, 0.9 steps off). The turn rate is nominal the same way: rounding a turn's duration to whole steps can make it faster or slower than the rate, and a turn shorter than one step is slower, since it still takes one step.
- Speed and period are bounded at load.
- Box3D's own clamps are checked against the poses the world is given, not the authored speed (L-GAL4KD6JLOPY274P).
