---
created: 2026-12-16
---

# B-XDHRCXRIXJMAFT3W Report two Box3D wheel joint bugs upstream

## Why
TODO: the need or problem, and who has it.

## Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

## Notes
1. The spin impulse is warm-started twice when steering is off (wheel_joint.c b3WarmStartWheelJoint, lines 555, 571, 580–582 at the physics pin), so an unsteered wheel at its motor limit gives 1.98 times its torque. darg works round it with steering enabled and a zero limit.
2. b3GetWheelJointForce returns a stale constraint force; contact-manifold impulses give the true load.
Also Goose's WheelJointDef comment names the wrong axes. Repro: the W slice's wheel_axis_tests and wheel_motor_tests. Filed by the owner or with their go-ahead, since it is outward.
- goose_physics' closest_point skips mesh shapes on a body (returns 3.4e38) and crashes on a mesh shape given directly (L-6JJLEMEGT4QHZDLX); repro: a paved region's body from S3's course_world.
- owner (sheet s4-feel): draft the reports on the dert shelf (/opt/coding/share/darg/upstream/); the owner files them
- C3 line: the Goose binding's reports (the WheelJointDef comment, closest_point) and the drafting are the Goose line's, on main. Here the two Box3D bugs are confirmed through the C3 binding and the evidence added to the same drafts, so upstream gets one report per bug.
- C3 line, W: the getter is faulty, not stale (L-XN23I7UYPX336U6C): the upstream report names the mixed-up lower limit and impulse and the upper impulse's sign; the doubled warm-start is confirmed in the car's acceleration (L-F5UDW75KMBPHCLHJ)
