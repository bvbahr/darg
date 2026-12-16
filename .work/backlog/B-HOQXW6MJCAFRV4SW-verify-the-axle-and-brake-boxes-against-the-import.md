---
created: 2026-12-16
---

# B-HOQXW6MJCAFRV4SW Verify the axle and brake boxes against the imported wheel geometry

## Why
Tyre and rim boxes overlap the axle and brake boxes in skelly-assets' export by design (D-VRTCDD5O35MVZPRB), so the wheel bodies must not collide with the chassis. W's wheel-joint fixture tests an artificial overlap, not the imported geometry, so nothing yet shows the real overlap is harmless once S4 builds the bodies.

## Done-when
- S4 checks the real wheel, axle and brake boxes of the imported 4x4 against the collision filtering it uses, and the finding is recorded

## Notes
TODO
