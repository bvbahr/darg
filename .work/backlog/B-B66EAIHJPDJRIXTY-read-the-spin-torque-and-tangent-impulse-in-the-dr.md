---
created: 2026-12-16
---

# B-B66EAIHJPDJRIXTY Read the spin torque and tangent impulse in the driven wheel rig to explain its steady slip

## Why
The driven rig shows a steady slip at coarse steps (the chassis up to 8 % short of the speed the spin means); whether it is the solver or a resistance is unknown, and it decides whether a finer step or a tyre setting removes it.

## Done-when
- the driven rig reads the motor spin torque (wheel_joint_get_spin_torque) and the contact tangent impulse, and the slip is attributed with figures

## Notes
TODO
