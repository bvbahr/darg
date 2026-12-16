---
date: 2026-12-16
read_if:
  - you set the step rate
  - you place a car at speed
refs:
  - src/assets/classic_world_test.pmr#TRAVEL_MOVED_LAUNCHED
---

# L-EBMF3WGCYY2RQQAH At 60 Hz in 4 sub-steps a launched car sinks; at 240 Hz in 8 the 4x4 peaks at 2.07 mm

## Observation
At the shipped 60 Hz in 4 sub-steps any car launched at 16.7 m/s sinks: W's box car and the 4x4 both move a wheel's travel about 2 cm in ten steps. At 240 Hz in 8 the 4x4's springs peak at 2.07 mm from where they began, every wheel alike, against DESIGN's 2 mm.

## Why it matters
Launch placement is only as good as the step rate it runs at. The rig's world tests run at the provisional 240/8 baseline and hold the launch to 2.5 mm; the step-rate task must re-check the bound at the rate it chooses.
