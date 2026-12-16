---
date: 2026-12-16
read_if:
  - bounding wheel spin against road speed
  - tuning the box car's pedal torque or tyre
refs:
  - src/sim/drive_fixture.pmr#spin_follows_the_road
---

# L-VOBQPZVT5VRZAQS3 The box car's rear wheels lag the road under pedal torque even at 240 Hz

## Observation
The box car's rear pedal torque is 4.2 % under what its tyre holds against the road torque it must supply (the Goose car's margin is 19.6 %), so the rear wheels lag the road by 10 % even at a 1/240 step. The spin bound holds on the front wheels; the rear is recorded.

## Why it matters
A thin margin turns a step-rate question into a tyre question. A rear spin bound needs more margin, not a finer step.
