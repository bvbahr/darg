---
date: 2026-12-17
read_if:
  - choosing between step rate and sub-steps
  - tuning Box3D's contact hertz
refs:
  - physics/wheel_contact_test.pmr#matched
  - physics/wheel_contact_test.pmr#Setting
---

# L-EZFAR6PEO62KH4QC At equal solver passes a finer step beats more sub-steps for a rolling wheel

## Observation
At equal solver passes per second, a rolling wheel sinks and slips far less with a finer step than with more sub-steps: 240 Hz x 1, 120 Hz x 2 and 60 Hz x 4 slip 0.69, 2.71 and 8.54 % at 30 m/s. Box3D also caps the soft contact's hertz at 0.125 over the sub-step, so stiffer contact needs more sub-steps before it can help, and helps less than the finer step.

## Why it matters
When a step budget has to be chosen for rolling contact, spending it on the step rate buys more than spending it on sub-steps; the cost is the collision and contact update running as often as the step.
