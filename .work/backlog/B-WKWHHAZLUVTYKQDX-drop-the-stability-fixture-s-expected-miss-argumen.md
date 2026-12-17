---
created: 2026-12-17
---

# B-WKWHHAZLUVTYKQDX Drop the stability fixture's expected-miss argument once the box car goes

## Why
The box car's W9 cell at 15/1 is an expected miss, passed to `stability_fixture::cells_at` as a `?Cell` (src/sim/stability_fixture.pmr#BOX_CAR_UPPER_STOP_MISS), because pomar refuses zero-length arrays and has no empty slice. The 4x4 passes every cell. When T6 deletes the box car, this argument has no caller left that needs it and can go.

## Done-when
- `cells_at` takes no expected-miss argument, and every remaining W9 cell is judged.

## Notes
From w-stability-shape-tilt-4x4 (U-YHAKN2YM3NW57ZZF), for T6.
