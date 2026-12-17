---
date: 2026-12-17
read_if:
  - you make paving carry a new shape
refs:
  - src/sim/paving.pmr#height_at
---

# L-W2OLYADKEYSAV6VI Sloped slabs in paving: every flat-only assumption of the probes, the start check and the look test is found by the tests

## Observation
Paving ramps needed heights by z, with level slabs laid at one mean. The flat-top assumptions (probes stands_on, the start check's envelope corners, the look test's box bounds and flat top_area) did not fail to compile; each was found by reading for plan.top, and the look test and the world's region count by failing.

## Why it matters
A new paved shape is not done when it compiles: search every use of Plan.top and test the shipped course's region count.
