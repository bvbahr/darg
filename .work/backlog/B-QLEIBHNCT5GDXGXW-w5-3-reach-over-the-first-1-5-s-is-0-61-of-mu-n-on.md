---
created: 2026-12-16
---

# B-QLEIBHNCT5GDXGXW W5.3 reach over the first 1.5 s is 0.61 of mu N on the box car, DESIGN asks 0.8

## Why
The box car's fast corner does not reach DESIGN's friction share in the first 1.5 s, and the test holds that miss as a known failure. Whoever owns the box car's tyre and the W5.3 bound (the owner) must say which of them moves, or the pin stays.

## Done-when
The reach over the first 1.5 s is within [0.8, 1.05] on the box car, or the owner restates the bound with a reason, and the pin in `turn_fixture::slides_at_the_limit` is lifted.

## Notes
W5.3's sideways impulse over the first 1.5 s is 0.614 of mu times the normal impulses on the box car at 12 m/s, steer 0.5, against DESIGN's [0.8, 1.05]. The test pins it as a known failure and fails if the figure stops failing; DESIGN gives no reason for the miss and no remedy is known. The owner decides whether the bound, the car or the tyre moves. Figures: L-DDWTEEDXTAJI3HDS, the unit U-LXENMVKB3UVHYFT4's Evidence.
- 2026-12-17 (U-JTB5EIT35SCKZCAS): the 4x4 at 60/4 misses it the same way, 0.6176 (box car 0.614), at patch 0.35 too; the 4x4 at the shipped 240/8 holds it, 0.8852. The 4x4's miss is a verified miss of W's bound at the coarse step, so the rate, not the car, is what moves it: the owner says whether W5.3 is gated at the game's step (as D-2DG5BJ2GEKOAFV5T did for the Goose 4x4's other gates) and the box car keeps its pin until T6.
