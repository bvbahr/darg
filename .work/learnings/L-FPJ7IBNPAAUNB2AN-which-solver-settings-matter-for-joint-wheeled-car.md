---
date: 2026-12-16
read_if:
  - choosing the step, sub-steps, workers or continuous collision
  - a car sinks on landing or passes through a thin obstacle
  - relying on replay determinism
refs:
  - src/tests/landing_tests.goose
  - src/tests/stability_tests.goose
  - src/tests/obstacle_tests.goose
  - src/sim.goose
---

# L-FPJ7IBNPAAUNB2AN Which solver settings matter for joint-wheeled cars

## Observation
- Constraint hertz between 30 and 120 Hz changed none of 27 landings. A 2.0 m drop at 8 sub-steps sinks the tyre 7.9 cm at 1/60 s and 7 mm at 1/240 s; at 1/60 s, 8 sub-steps sink more than 4 (0.8 cm).
- A wheel struck by a 0.2 m ridge at 15 m/s is pulled 0.16 m off its joint line at 1/60 s with 4 sub-steps, 5 mm at 1/240 s with 8.
- On the one drive tested (1/60 s, 4 sub-steps), 4 workers match 1 worker and a repeat bit for bit in every transform at every step. One sub-step is stable but rides 0.07 to 0.3 m off at 30 and 15 Hz.
- Into a 0.05 m wall at 25 m/s, with continuous collision on nothing passes the far face; with it off the tub ends 264 mm past it while the tyres stay inside. On a 0.25 m step it keeps the deepest tyre at 6.6 mm against 82 mm.

## Why it matters
These set the defaults: 60 Hz with 4 sub-steps and continuous collision on. Sink and joint separation are step artifacts that shrink with a finer step, not tuning faults. Determinism is shown for one drive only, so replay claims for other worlds need their own test.
