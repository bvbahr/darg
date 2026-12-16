---
date: 2026-12-16
read_if:
  - reading a suspension's force from a Box3D wheel joint
  - calling b3GetWheelJointForce or b3Joint_GetConstraintForce on a wheel
refs:
  - src/sim/wheel.pmr#suspension_estimate
---

# L-YRNVVLHQ2WIMWLGR b3GetWheelJointForce is wrong, so a wheel joint's constraint force is no source of a suspension's force

## Observation
At the pinned revision `b3GetWheelJointForce` (wheel_joint.c:359-372) adds `lowerSuspensionLimit`, a length, where `lowerSuspensionImpulse` belongs, adds the upper limit's impulse where it should subtract it, and takes its components in a stale order. The warm start (wheel_joint.c:545-552) is the correct reference. Read from the source; no probe of the wrong value was run.

## Why it matters
`b3Joint_GetConstraintForce` on a wheel joint is therefore no source of a suspension's force. The wheel seam estimates a wheel's load from the spring's travel instead. The submodule stays pinned, so a fix upstream is a Box3D change.
