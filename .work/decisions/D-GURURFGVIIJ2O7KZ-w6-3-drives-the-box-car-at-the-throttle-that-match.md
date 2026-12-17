---
status: accepted
date: 2026-12-17
read_if:
  - you run W6.3 or compare a throttle across two cars
refs:
  - src/scenario/theory.c3#reference_wheel_torque
  - src/scenario/theory.c3#matching_throttle
  - src/sources_tests/bump_tests.c3#crossed_ground_leaves_the_lightest_wheel_some_load
---

# D-GURURFGVIIJ2O7KZ W6.3 drives the box car at the throttle that matches the 4x4's first-gear wheel torque

## Context
Goose's W6.3 crosses diagonal slabs of 0.08 m and 0.15 m at a throttle of 0.12, set on the 4x4, whose throttle goes through its engine curve and first gear. On the box car, whose throttle is a constant drive, 0.12 is 58.8 N m a wheel: the car stalls against the 0.15 m slab and the gate fails at its threshold. The failure went to the owner with the run, as the gate matrix requires.

## Decision
Owner's ruling of 2026-12-17 (match-torque): W6.3 drives the box car at the throttle that gives each wheel the torque Goose's 0.12 gives the 4x4 in first gear, 85.26 N m (0.174 of the constant drive), derived from the pinned 4x4's idle torque, first ratio and final drive. Every threshold stays Goose's; the 0.12 run stays as measured evidence.

## Why
A throttle names a drive, not a torque, across two cars; what the gate tests is the wheels' load on crossed ground at the torque the scenario meant. Deriving the torque from the pinned vehicle keeps the figure sourced.

## Consequences
S4 runs W6.3 again with the 4x4's real drivetrain, where Goose's 0.12 applies as written, and this matching then has no use.
