---
created: 2026-12-16
---

# B-MQZM3AZ76IWF3Y2H W9 at 1/15 s and one sub-step passes its upper stop by 0.135 m

## Why
W9's coarsest cell overshoots the box car's suspension upper stop by a third of the travel, so either the cell is refused as a setting a player can pick, or the solver's behaviour there is understood; until then W9 pins it as a known failure on the box car. The 4x4 is judged by the bound in that cell like every other and does not miss it, so the item ends with the box car's removal unless the owner wants the cell understood anyway.

## Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

## Notes
Known failure with no remedy yet, listed for the owner: 0.1347 m on the box car (Goose 0.105 m) against the 0.1 m bound. The box car's test expects it (stability_fixture::BOX_CAR_UPPER_STOP_MISS, passed by wheel_stability_test until T6). Options to weigh: refuse the cell as a shipped setting, or find what the solver does at that step. See L-YG7XVFU5AX3QKQYT.

The 4x4's figure in the same cell (15 Hz, 1 sub-step, W9's script, `classic_w_stability_shape_tilt_test`): 0.0135 m past the upper stop against the 0.1 m bound, so it passes (local, `-v`, 2026-12-17; CI verdict pending). Its other cells' upper-stop travel is between -0.153 and 0.0135 m, and every cell is judged.
