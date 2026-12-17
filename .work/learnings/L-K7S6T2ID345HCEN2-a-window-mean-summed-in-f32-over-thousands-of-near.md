---
date: 2026-12-17
read_if:
  - you average a per-step reading over a long window
  - a bound misses by a fraction of a millimetre on a long run
refs:
  - physics/wheel_contact_test.pmr#add_balance
---

# L-K7S6T2ID345HCEN2 A window mean summed in f32 over thousands of near-equal steps drifts the same way each time

## Observation
The slip attribution's window mean of a 0.37 m lever, summed in f32 over about 4800 steps, departed by up to 0.14 mm. The lever agreed to 0.16 µm on every single step. Adding near-equal terms rounds the same way each time, so the error grows with the sum, up to 2^-24 of it, instead of cancelling. Summing in f64 removed it.

## Why it matters
A mean that misses a derived bound by a coherent fraction of a millimetre on a long window points at the sum before the physics. The rig's other window sums (`Balance.implied`, `Balance.thrust`) are still f32. They carry idle-share assertions and have shown no regression. This stops being true once every window sum is f64 or compensated.
