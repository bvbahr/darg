---
status: accepted
date: 2026-12-16
read_if:
  - changing the launch, rest penetration, sink or ridge bounds of the 4x4
  - asking why a bound differs from W's
refs:
  - src/sim/step_rate_fixture.pmr#LAUNCH_TRAVEL_MOST
  - src/assets/classic_world_test.pmr#PENETRATION_BOUND
  - src/sim/landing_fixture.pmr#SINK_BOUND
  - src/assets/step_rate_test.pmr#CONTROL_RIDGE_MISS_MOST
---

# D-RROSXRHNS2OXYSRJ The owner's bounds for the 4x4 at the shipped rate

## Context
The 4x4 missed what DESIGN first wrote: a 2 mm launch travel (it moves 2.12 mm), a 1 mm rest penetration (it rests 1.05 to 1.14 mm deep), and W's stop at the ridge. The owner was asked on 2026-12-16.

## Decision
The owner set: a moving launch up to 2.5 mm, inclusive (a standing start keeps 2 mm); rest penetration up to 1.25 mm at both rates; the shipped rate's tyre sink up to 50 mm at every drop, 2 m included; the shipped ridge judged on structure, 30 mm overshoot and 30 degrees of lean, without the stop being reached. W's own bound on the stroke's end is not loosened: the 4x4's +31.7 mm at 60/4 is a tracked exception pinned in (30, 35] mm.

## Why
A bound the shipped rate misses by a hair is either wrong or a real defect; the owner chose each number rather than letting a test constant drift to fit. Keeping the 60/4 miss pinned in a range, not waived, means a return inside 30 mm is noticed and reviewed.

## Consequences
A return of the 60/4 ridge inside 30 mm fails the pin and calls for a review of the exception. The unexplained shortfall at finer steps stays in the backlog.
