---
status: accepted
date: 2026-12-16
read_if:
  - changing the drivetrain, the gearbox or the pedals
refs:
  - src/car.goose#apply
  - src/gearbox.goose#wanted
  - src/sim.goose#controls
---

# D-FPHPJDPBSYO2GXX2 The 4x4 drives through an automatic gearbox on skelly's engine curve, and its brake pedal reverses below 1 m/s

## Context
S4 drives skelly's 4x4 from skelly's engine curve, gearbox and final drives; the box car had a constant torque a wheel. Gear changes by the driver are out of S4's scope, and a gamepad has one trigger for each pedal.

## Decision
- The drive is an engine curve through an automatic gearbox. One shaft speed, the mean of the driven wheels' spin through their final drives, sets the revs. Every step, coasting included, the gearbox takes the gear of the most output torque below the redline, or reverse for a negative throttle.
- Each driven wheel's motor targets the redline's spin through its gearing, with the throttle's share of the curve's torque at the engine's present revs (from the shaft speed through the gear), times the gearing and the wheel's drive share. Below idle the revs are held at idle, as a slipping clutch holds them, so the car pulls away on the curve's idle torque.
- The brake pedal drives backwards below the tuning's reverse_below (1 m/s), so one trigger stops and then backs the car.

## Why
It is the least drivetrain that uses skelly's figures as they are and drives with two pedals and no shift input.

## Consequences
- The low range skelly gives (2.72) is read but not used: the car always runs in high range.
- The gearbox hunts with the wheels in the air (B-DTCOKS3Q6YYFOX7M).
- The owner finds the power and gearing off (B-LPYD3IR6FZRSRQFG).
