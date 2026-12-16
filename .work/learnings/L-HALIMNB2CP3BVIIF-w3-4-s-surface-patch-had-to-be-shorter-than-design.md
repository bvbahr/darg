---
date: 2026-12-16
read_if:
  - changing the W3.4 surface patch scenario
  - judging split-friction braking windows
refs:
  - src/sim/brake_fixture.pmr#PATCH_LENGTH
---

# L-HALIMNB2CP3BVIIF W3.4's surface patch had to be shorter than DESIGN said

## Observation
The 15 m patch cannot be crossed at 10 m/s under the pedal: the car stops in 16.4 m on it. A recovery window with all four wheels on the far slab needs the rear wheel to leave first, so the patch is 6 m, 1 m ahead of the front axle, under DESIGN's bounds. The patch window is about 0.43 s, not about 2 s.

## Why it matters
The bounds stayed DESIGN's; only the geometry changed. Lengthening the patch again makes the recovery check unmeasurable.
