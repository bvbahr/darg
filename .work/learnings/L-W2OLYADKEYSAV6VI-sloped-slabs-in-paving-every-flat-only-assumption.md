---
date: 2026-12-17
read_if:
  - you make paving carry a new shape
refs:
  - src/sim/paving.pmr#height_at
---

# L-W2OLYADKEYSAV6VI Sloped slabs in paving: the flat-only assumptions of the probes, the start check and the look test do not fail to compile, and reading finds most of them

## Observation
Paving ramps needed heights by z, with level slabs laid at one mean. The flat-top assumptions (probes stands_on, the start check's envelope corners, the look test's box bounds and flat top_area) did not fail to compile. Reading for every use of plan.top found them; only the look test and the world's region count failed on their own. A review then found three more by reading the paving code: `highest_at` started from the hull's first corner, so a ramp whose hull listed its corners from another one was missed (it now starts from a point at the requested z); two touching ramps of different rises were laid at heights that did not agree on their shared edge (now refused); and a marked shape that found nothing to weld to stayed apart without a word (now refused).

## Why it matters
A new paved shape is not done when it compiles: search every use of Plan.top, test the shipped course's region count, and test the shape with its corners listed in every order and with its neighbours' rises different.
