---
date: 2026-12-16
read_if:
  - you pick a wheel shape
  - you read a seam or ground measurement taken with a hull wheel
refs:
  - src/sim/probes_test.pmr#test_the_phase_sweep_of_a_drum_over_a_mesh_of_two_slabs_at_60_hz
  - src/sim/probes_test.pmr#test_the_phase_sweep_of_a_drum_over_a_mesh_of_two_slabs_at_240_hz
---

# L-YR5AMCZ46AOVBS4O A 32 or 42 facet hull does not roll steadily at 14 m/s and 60 Hz, even over one box

## Observation
A drum hull of 32 facets (the most b3CreateCylinder makes), rolling on its axis at 14 m/s, strays 121 mm over one box with no seam at 60 Hz and 21.8 mm at 240 Hz: it hops, since a facet arrives every 4 ms and several fall in one 16.7 ms step. A 42 facet drum (the hull limit) strays 155 mm at 60 Hz and 3.8 mm at 240 Hz. Over two boxes or a mesh the seam's effect is below this noise (124.9 and 49.6 mm at 60 Hz) and cannot be told apart.

## Why it matters
The seam criterion is the sphere's alone; it says nothing of a faceted wheel. A wheel needs a shape without facets, or a step rate that puts a facet in every few substeps, and a higher rate is not shown to cure it (21.8 mm still fails 3 mm). It adds to the case for a sphere as the wheel contact (L-6EVYEWLTO3MARDHC, D-LLHROFU57NHCBAB3).
