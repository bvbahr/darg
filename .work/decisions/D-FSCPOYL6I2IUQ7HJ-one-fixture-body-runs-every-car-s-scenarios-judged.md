---
status: accepted
date: 2026-12-16
read_if:
  - adding a car or scenario to the wheel fixtures
refs:
  - src/sim/scenario_fixture.pmr#Mode
  - src/sim/rest_fixture.pmr#settles_at_rest
---

# D-FSCPOYL6I2IUQ7HJ One fixture body runs every car's scenarios, judged or recorded

## Context
W1 to W3 run on the box car as pass/fail and on the Goose spec as recorded data only.

## Decision
`rest_fixture`, `drive_fixture`, `brake_fixture` and `axes_fixture` take any vehicle and a mode, judge or record. The chassis rigid is built in the removable fixture, not in the shared spec reader.

## Why
One body for both readings keeps the two cars measured identically, and the box car stays removable.

## Consequences
A new car gets every scenario by adding a vehicle, not a copy of the fixtures.
