---
date: 2026-12-17
read_if:
  - a criterion asks a figure to equal its baseline after the arithmetic changes
refs:
  - src/sim/theory_fixture.pmr
---

# L-RJFQNZ2CV56E63KG Reformulating a theory per corner moves a ratio-minus-one figure by ulps of the ratio

## Observation
W3.2's rear brake margin on the box car went from 0.0423913 to 0.04239154 when it was summed per corner instead of per axle. The two formulas are equal in exact arithmetic. The change is two f32 ulps of the ratio, near 1.04, before the one is subtracted, so it looks like a relative change of 6e-6 in the margin.

## Why it matters
A criterion that a figure "equals the baseline" breaks on a sound refactor whenever the figure is a small difference of near-equal quantities. Bound such a figure by ulps of the quantity before the subtraction (2⁻²² here, approved for W3.2 only), or keep the old arithmetic.
