---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - src/sim/drivetrain.pmr pure; drivetrain_test against hand-worked numbers, each with a mutation
  - Wired into car.pmr for the game path; the fixture's constant drive and raw brake untouched
  - Its PR into pomar merges after rig's, an astra review and green CI, with a learning on the five dimensions
---

# task/drivetrain

## Purpose
The engine curve through an automatic gearbox at the motors (S4 PLAN, drivetrain).

## Scope
In: src/sim/drivetrain.pmr and its test; the pedals group of content/vehicle_tuning.json (the reverse speed); after rig merges, wiring the module into src/sim/car.pmr for the game path.
Out: the fixture paths (constant torque per wheel, raw brake), low range, clutch and shift time, engine braking, gears by the driver (slice DESIGN, "The drivetrain, basic").

## Context & constraints
The module takes its figures as a Drive (curve, idle, redline, ratios) and a Leg per driven wheel (final drive, share), which the wiring builds from the typed vehicle (src/content/vehicle.pmr#Vehicle); it names no figure itself. It follows D-FPHPJDPBSYO2GXX2 on main, the Goose line's drive.
The blueprint's gearbox is `shift: manual` with shiftSimSeconds 0.25 where the design takes an automatic one (driver shifting is out of S4's scope); the figures used are the blueprint's ratios.

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Part 1 is done and reported. Part 2 (the wiring into car.pmr) waits for rig's merge.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 drivetrain.pmr written pure with drivetrain_test; the pedals tuning group reads from content/vehicle_tuning.json
