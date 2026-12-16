---
date: 2026-12-16
read_if:
  - you set a cornering bound for the box car
  - you tune the tyre's lateral grip
refs:
  - src/sim/lateral_fixture.pmr#Scan
---

# L-RGJ7VACAYVPQBW65 W5.3 and W7 both fall short of DESIGN's lateral figure on the box car, by measures that differ

## Observation
Two scenarios miss DESIGN's lateral bound on the box car, each by its own measure. W5.3's failing figure is the sideways impulse over the first 1.5 s as a share of mu times the normal impulses, 0.614 (bound [0.8, 1.05]); its peak lateral acceleration over any window is 5.94 of mu g 7.60 m/s2 (0.78), recorded and not bounded. W7's failing figure is the on-window mean lateral acceleration, 0.782 of the patch's limit of 3.04 m/s2 (bound [0.8, 1.2]); the patch placed at three entry times gave 0.780 to 0.801. No six-step window in either used more than 0.89 of mu N. The review confirmed the denominators and the window alignment. Both runs are pinned as known failures.

## Why it matters
The two shortfalls are of a similar size, but one is a window mean of the resultant over mu N and the other a mean acceleration over mu g, so they do not show one whole-car grip ceiling. That one cause lies behind both is a hypothesis; it was not tested.
