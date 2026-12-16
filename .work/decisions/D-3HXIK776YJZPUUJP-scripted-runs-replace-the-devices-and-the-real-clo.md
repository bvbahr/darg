---
status: accepted
date: 2026-12-16
read_if:
  - you add a run mode, a capture or a smoke test
refs:
  - src/main.pmr#Clock.start
---

# D-3HXIK776YJZPUUJP Scripted runs replace the devices and the real clock in one place in main

## Context
CI's smoke run and the evidence captures must be repeatable, and nothing injects real input under Xvfb.

## Decision
A script (-frames with -throttle, -brake, -steer and -frame-hz) stands in for the devices and the real clock, chosen in one place in main. The simulation never sees a clock either way.

## Why
One switch point keeps the played and the scripted run the same program below it, so a scripted run is evidence for the played one.

## Consequences
- A new input or a new clock use goes through that switch point too, or scripted runs stop standing for played ones.
