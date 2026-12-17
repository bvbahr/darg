---
created: 2026-12-16
needs: owner
---

# B-2JWDYYZF2FYR6WIU W7 on-window lateral acceleration is 0.78 of the patch's limit on the box car, DESIGN asks 0.8

## Why
The box car on W7's low-grip patch gives 0.78 of the patch's limit on average where DESIGN asks 0.8 to 1.2, and the test holds that miss as a known failure. The owner, who owns the box car's tyre and the W7 bound, must say which of them moves, or the pin stays.

## Done-when
The on-window mean is within [0.8, 1.2] on the box car, or the owner restates the bound with a reason, and the pin in `grip_change_fixture::crosses_a_patch` is lifted.

## Notes
W7's on-window lateral acceleration is 0.782 of the patch's limit on the box car (DESIGN's [0.8, 1.2]); placing the patch differently gave 0.780 to 0.801. The test pins it as a known failure and fails if the figure stops failing; no remedy is known. W5.3 also misses, by another measure (L-RGJ7VACAYVPQBW65).
- drive 2026-12-17: skipped; the owner must say whether the box car's tyre or the W7 bound moves (its Why)
