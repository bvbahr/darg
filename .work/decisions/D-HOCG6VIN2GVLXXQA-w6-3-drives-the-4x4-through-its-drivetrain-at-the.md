---
status: accepted
date: 2026-12-17
read_if:
  - you run W6.3 or compare a throttle across two cars
refs:
  - src/scenario/fixture.c3#driven
  - src/sources_tests/bump_tests.c3#crossed_ground_leaves_the_lightest_wheel_some_load
supersedes:
  - D-GURURFGVIIJ2O7KZ
---

# D-HOCG6VIN2GVLXXQA W6.3 drives the 4x4 through its drivetrain at the throttle Goose set

## Context
Goose's W6.3 crosses diagonal slabs of 0.08 m and 0.15 m at a throttle of 0.12. On the box car's constant drive that throttle was 58.8 N m a wheel and stalled the car, so the box car ran at a matched torque (D-GURURFGVIIJ2O7KZ). The box car is gone: the scenarios run on the 4x4 from the rig.

## Decision
W6.3 drives the 4x4 through its own engine, gearbox and final drive at a throttle of 0.12, as Goose's scenario is written. Each step reads the wheels' spins and asks the rig's drivetrain for the gear and each wheel's torque (`Scenario.driven`). No torque is derived or matched. Every threshold stays Goose's.

## Why
A throttle names a drive on the car it was set on. On the 4x4 the real drivetrain gives the scenario's meaning without a conversion, and the gear and torque follow the wheel spins as in the game.

## Consequences
Every other scenario that drives still uses the constant drive (D-ONPBCD7BAKR2L2P6); only W6.3 goes through the drivetrain.
