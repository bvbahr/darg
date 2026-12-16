---
status: accepted
date: 2026-12-16
read_if:
  - you add a figure to vehicle_tuning.json or tuning.json
  - you add a rig refusal
refs:
  - src/content/vehicle_tuning.pmr#VehicleTuning
  - src/content/car_spec.pmr#geometry_fault
  - src/sim/rig.pmr#Rig
---

# D-OQUDE5Y3CFMFU3XI Vehicle tuning gains the groups skelly keeps in code, the steering joint is darg's, and the rig refuses what a parsed spec would

## Context
Some figures skelly keeps only in code (load-share floor, the chassis' friction, the reference drive's gears and target speed) and the steering joint's spring and stop are darg's own. The rig also had to refuse inputs DESIGN's list did not name.

## Decision
vehicle_tuning.json gains load_shares, chassis and reference_drive groups, each citing its source, and its loader refuses any group it does not know. tuning.json gains a steering section. The rig refuses uneven road wheels, uneven drive, a missing gear, and a layout that fails the geometry check a parsed spec passes; one geometry check serves both.

## Why
A figure not owned by the export is validated JSON content, not a literal in code. A derived car must meet the same checks as a parsed one, or coincident axles reach the steering geometry with a zero wheelbase.

## Consequences
Content loads vehicle_tuning at start and refuses an unknown group. Refusals name the fittings or axles at fault.
