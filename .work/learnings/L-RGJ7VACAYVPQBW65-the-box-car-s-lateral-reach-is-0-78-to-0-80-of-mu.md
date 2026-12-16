---
date: 2026-12-16
read_if:
  - you set a cornering bound for the box car
  - you tune the tyre's lateral grip
refs:
  - src/sim/lateral_fixture.pmr#Scan
---

# L-RGJ7VACAYVPQBW65 The box car's lateral reach is 0.78 to 0.80 of mu g in W5.3 and in W7

## Observation
The box car's whole-car lateral acceleration stays at about 0.78 to 0.80 of mu g in W5.3 (peak window 5.94 of 7.60 m/s2) and in W7 on the patch (on-window mean 0.782 of the limit 3.04 m/s2, patch placed at 1.5 s, 1.75 s and 1.8 s entry gave 0.801, 0.782 and 0.780), and no six-step window in either used more than 0.89 of mu N. The review confirmed the denominators and the window alignment. DESIGN's [0.8, 1.2] (W7) and [0.8, 1.05] (W5.3) sit at that edge, and both runs are pinned as known failures.

## Why it matters
The shortfall is the same in two different scenarios, which points at the car and not at a fixture's geometry; its cause was not isolated here. Whether S3's tyres need a cornering model is the owner's call.
