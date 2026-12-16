---
date: 2026-12-16
read_if:
  - budgeting the step or choosing a rate for cost
  - a cost figure comes out the same in debug and release
refs:
  - src/assets/step_rate_test.pmr#judge_cost
---

# L-GBJE3RKRIO62ISPK The step costs about 0.4 ms at 120 to 240 Hz, whatever the build

## Observation
On an i7-11700KF the step is about 0.42 ms at the 95th percentile (0.39 ms mean) at 120/4, 240/4 and 240/8, debug and release alike. Box3D is a prebuilt C library that pomar's optimisation does not touch. The 60/4 cost run left the runup (1,673 stray contacts), so it is no cost figure.

## Why it matters
240 Hz is about a tenth of a core against the 1 ms budget, so the rate is not cost-limited here. A cost gate must read the percentile and the workload's validity, not the mean. This stops being true on another host or a different Box3D build.
