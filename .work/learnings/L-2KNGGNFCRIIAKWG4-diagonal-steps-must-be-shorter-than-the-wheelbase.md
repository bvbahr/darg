---
date: 2026-12-16
read_if:
  - you lay steps under a car's two sides
  - you assert a wheel's load share while rolling
refs:
  - src/sim/bump_fixture.pmr#crosses_two_diagonal_steps
---

# L-2KNGGNFCRIIAKWG4 Diagonal steps must be shorter than the wheelbase, and a rolling wheel's share is read from the one-sub-step contact

## Observation
The first W6.3 run laid two 3 m steps under the front-left and rear-right paths on a 2.54 m wheelbase. The rear step is on the right wheels' line too, so the front-right wheel met it a wheelbase of road before the rear-right wheel, before the reference at 3 s, and the run read a least share of 0.0 from the spring's load estimate. With steps a third of the wheelbase long (0.85 m), occupancy read from the wheels' contacts with the two step shapes (the front-right wheel off the rear step 0.72 s before the front-left reaches its own) and loads from the contact loads of a world of one sub-step, the least share is 0.136 (rear-left, 5.57 s), above the bound 0.10. The geometry and the measure changed together; which of them moved the figure was not separated.

## Why it matters
A diagonal-step fixture must keep the step shorter than the wheelbase less a tyre, and must read a rolling wheel's load from the one-sub-step contact, not the spring estimate (D-VYULNJ4BUTLR2Q4U, L-AVTHOATPZEICXE2S). Otherwise a pinned failure may belong to the fixture.
