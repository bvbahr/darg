---
status: accepted
date: 2026-12-16
read_if:
  - a W scenario drives at a constant wheel torque
refs:
  - src/tests/scenario.goose#constant_drive
---

# D-ONPBCD7BAKR2L2P6 constant_drive caps a wheel's target spin at 40 m/s of road speed

## Context
Some W scenarios (W2, W9) need a constant torque at the wheels, as the box car had, rather than the drivetrain. A wheel motor whose target spin is unbounded spins the tyre 2.3 rad a sub-step once it slips, and a tyre spun that far sinks into the ground and drops the chassis onto its boxes.

## Decision
scenario::constant_drive sets each driven wheel's motor to the given torque with its target spin capped at 40 m/s of road speed.

## Why
40 m/s is above every speed those scenarios reach, so the torque is constant over the run, and below the spin at which the tyre sinks.

## Consequences
A scenario faster than 40 m/s under constant_drive needs the cap raised and the sink checked.
