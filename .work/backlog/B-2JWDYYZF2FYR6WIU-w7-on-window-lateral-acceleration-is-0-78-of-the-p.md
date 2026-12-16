---
created: 2026-12-16
---

# B-2JWDYYZF2FYR6WIU W7 on-window lateral acceleration is 0.78 of the patch's limit on the box car, DESIGN asks 0.8

## Why
TODO: the need or problem, and who has it.

## Done-when
The on-window mean is within [0.8, 1.2] on the box car, or the owner restates the bound with a reason, and the pin in `grip_change_fixture::crosses_a_patch` is lifted.

## Notes
W7's on-window lateral acceleration is 0.782 of the patch's limit on the box car (DESIGN's [0.8, 1.2]); placing the patch differently gave 0.780 to 0.801. The test pins it as a known failure and fails if the figure stops failing; no remedy is known. The same shortfall appears in W5.3 (L-RGJ7VACAYVPQBW65).
