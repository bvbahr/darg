---
status: accepted
date: 2026-12-16
read_if:
  - changing the drivetrain, the gearbox or the pedals
refs:
  - src/car.goose#apply
  - src/car.goose#best_gear
  - src/sim.goose#controls
---

# D-FPHPJDPBSYO2GXX2 The 4x4 drives through an automatic gearbox on skelly's engine curve, and its brake pedal reverses below 1 m/s

## Context
S4 drives skelly's 4x4 from skelly's engine curve, gearbox and final drives; the box car had a constant torque a wheel. Gear changes by the driver are out of S4's scope, and a gamepad has one trigger for each pedal.

## Decision
- The drive is an engine curve through an automatic gearbox. One shaft speed, the mean of the driven wheels' spin through their final drives, sets the revs. Every step, coasting included, the gearbox takes the gear of the most output torque below the redline, or reverse for a negative throttle.
- Each driven wheel's motor is set to the redline's spin through its gearing, with the curve's torque at those revs. The clutch holds idle revs from a standstill.
- The brake pedal drives backwards below the tuning's reverse_below (1 m/s), so one trigger stops and then backs the car.

## Why
It is the least drivetrain that uses skelly's figures as they are and drives with two pedals and no shift input.

## Consequences
- The low range skelly gives (2.72) is read but not used: the car always runs in high range.
- The gearbox hunts with the wheels in the air (B-DTCOKS3Q6YYFOX7M).
- The owner finds the power and gearing off (B-LPYD3IR6FZRSRQFG).
