---
created: 2026-12-17
---

# B-L7EE3VXEOVN5HQQ4 Shorten wheel_contact_test's 700 m ground box to tighten the sphere's lever rounding budget

## Why
The sphere's lever rounding budget (115 u, about 6.8 µm, from #116) is dominated by `GROUND_HALF_LENGTH` = 350. Both the error in GJK's barycentric weights and the normal's tilt term scale with the box's length. As a result, a 3 µm shift of the lever now fails only the capsule. A shorter ground, long enough for the rig's longest run, would tighten the budget roughly quadratically.

## Done-when
- the rig's ground is sized from its longest run, the sphere budget is re-derived from it, and a lever shift of a few µm fails the sphere rows too

## Notes
refs: physics/wheel_contact_test.pmr#LEVER_ROUNDING_SPHERE
