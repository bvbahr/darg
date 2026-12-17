---
date: 2026-12-17
read_if:
  - planning the mutations that show a measured bound can fail
  - writing a coder's brief that names its mutations
refs:
  - src/assets/classic_w_stability_shape_tilt_test.pmr
---

# L-ODQJEOBEWX4MDXJ6 A mutation's defect can miss the assertion it targets

## Observation
In W12, the brief's defect banked the stillness run at 85 degrees. The car slid instead of tipping, so its lean stayed at 30 and 22 degrees and never reached the tilt band's assertion. A shift by more than the band's width always reached it.

## Why it matters
A defect that does not reach its assertion lets the test pass, and it proves nothing about whether the bound can fail. Run each planned defect before trusting it.
