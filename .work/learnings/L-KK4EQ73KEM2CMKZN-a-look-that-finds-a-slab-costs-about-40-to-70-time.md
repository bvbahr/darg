---
date: 2026-12-17
read_if:
  - you time or budget the paving scans
  - you add a test that reaches the looks budget
refs:
  - src/sim/paving.pmr#LOOKS_PER_ELEMENT
---

# L-KK4EQ73KEM2CMKZN A look that finds a slab costs about 40 to 70 times one that finds nothing in a debug build

## Observation
A debug pomar build takes about 5 ns for a look that finds nothing and 190 to 360 ns for one that finds a slab, since paving takes the slab's corners. A refusal at the budget of looks is therefore a few seconds at the most for the largest course (about 7 s measured), not the 0.7 s a flat per-look cost would give. The budget bounds work, not time.

## Why it matters
A test of the bound counts looks and needs no clock, so it stays out of test-timing. Expect the suite to carry those seconds when a layout is made to reach the budget.
