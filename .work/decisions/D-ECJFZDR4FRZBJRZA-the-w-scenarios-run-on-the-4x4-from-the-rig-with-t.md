---
status: accepted
date: 2026-12-17
read_if:
  - you change the scenario fixture or move a W scenario's car
  - a brake or drive gate moves with the wheel's inertia
refs:
  - src/scenario/fixture.c3
  - src/scenario/harness.c3
  - src/scenario/theory.c3
  - src/sim/vehicle/car.c3
supersedes:
  - D-RKHKLOY4V3W4X6PR
---

# D-ECJFZDR4FRZBJRZA The W scenarios run on the 4x4 from the rig, with the box car gone

## Context
The box car stood in for the 4x4 until S4: its own spec parse, wheel boxes, fender probes and driver, as the scenarios' regression guard. S4 built the rig, and the scenario harness runs on it.

## Decision
The W scenarios run on the 4x4 built from `rig::Rig`, through the scenario fixture (`src/scenario/fixture.c3`). The golden mass distribution, the wheel inertia, the sag, the tyre and the joints are the rig's. The chassis is the assembly's own boxes, so a tub or fender reading is a reading of those boxes. `theory` reads the rig. The box car, its spec parse, its fender probes and their fixtures are deleted.

## Why
One car for the game and its scenarios means a change to the rig shows in every gate and no second model drifts from the first. The gates keep their fixed thresholds, so a figure that moves is the 4x4's.

## Consequences
The gates' figures are recorded on the 4x4 beside the box car's and Goose's. A test that needs the car reads the pinned vehicle, so it runs among the sources' tests; the helper tests of the harness run headless on a synthetic rig.
