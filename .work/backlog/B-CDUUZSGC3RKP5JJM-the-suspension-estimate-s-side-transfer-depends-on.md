---
created: 2026-12-17
---

# B-CDUUZSGC3RKP5JJM The suspension estimate's side transfer depends on the sub-step count

## Why
The suspension estimate's side transfer in a steady corner reads 14 to 17 % under M a h / t at one sub-step, against 5 % at the shipped 8: its bias in rolling depends on the sub-step count. A use of the per-wheel shares at another sub-step count (a tuned step, a rig at one sub-step) would read them wrong without knowing it.

## Done-when
- the estimate's dependence on the sub-step count is explained, and either removed or bounded by a test at each count darg runs

## Notes
TODO
