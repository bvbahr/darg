---
status: accepted
date: 2026-12-16
read_if:
  - you change how the car is driven or read its gear
  - you read the blueprint's gearbox
refs:
  - src/sim/rig.pmr#train_of
  - src/sim/car.pmr#drive
---

# D-2SWJMINVHCSHNELS The rig derives the drivetrain's Train once and the car drives through it, the design's automatic gearbox over the blueprint's manual

## Context
The 4x4's engine, gearbox, final drives and transfer shares are in the typed vehicle, the reverse speed is in the tuning, and the car needs them each step. The blueprint's gearbox is `shift: manual` with a shift time, where S4's design takes an automatic one.

## Decision
The rig derives one Train (drive, a leg per wheel in the order of the places, the reverse speed) once, and the car holds it with the gear it last took. `car::drive` is the game path and reads it; `wheel_commands` keeps the fixtures' constant torque and raw brake. Both end in one `commands_of`, so the brake wins over the motor in a single place. The gearbox is the design's automatic one: only the blueprint's ratios are read, never its manual shift or its shift time.

## Why
A figure copied into the car would drift from the pack; one derivation keeps the car free of figures. One place for the brake keeps the fixture and the game from disagreeing on it. The design rules over the blueprint, because driver shifting is out of S4's scope.

## Consequences
The overlay reads `Car.gear`. A recovery or a launch resets the gear to the first. A car built without a train (the wheel fixtures) is driven by `wheel_commands` and refuses `drive`.
