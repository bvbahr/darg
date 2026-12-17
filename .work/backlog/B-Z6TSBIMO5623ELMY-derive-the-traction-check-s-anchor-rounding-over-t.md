---
created: 2026-12-17
---

# B-Z6TSBIMO5623ELMY Derive the traction check's ANCHOR_ROUNDING over the ground-frame operations, as LEVER_ROUNDING is

## Why
The traction check's `ANCHOR_ROUNDING` (#113) is eight half-ulps at 0.25–0.5 m. It leaves out the operations Box3D performs in ground coordinates: the origin at y = −1, heights up to 1.375 m, and the relative-transform subtraction. Lever-allowance (#116) counts those for `LEVER_ROUNDING_*` and left the traction bound unchanged.

## Done-when
- `ANCHOR_ROUNDING` is derived over the operations and magnitudes Box3D actually uses, with the derivation beside the constant, and the traction check still passes with a mutation that fails it

## Notes
refs: physics/wheel_contact_test.pmr#check_traction, #lever_rounding
