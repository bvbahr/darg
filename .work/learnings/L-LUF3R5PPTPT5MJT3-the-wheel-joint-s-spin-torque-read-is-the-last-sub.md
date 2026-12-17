---
date: 2026-12-17
read_if:
  - building a torque or impulse balance from wheel_joint_get_spin_torque
refs:
  - physics/wheel_contact_test.pmr#Setting
---

# L-LUF3R5PPTPT5MJT3 The wheel joint's spin torque read is the last sub-step's

## Observation
The wheel joint's spin torque read (wheel_joint_get_spin_torque) is the last sub-step's. A wheel's spin balance built from it closes to 0.002 % at one sub-step, and misses by 4 to 13 % at four or more.

## Why it matters
A torque or impulse budget over a step built from the joint's torque read holds only in a one-sub-step world; with sub-steps, read it from the momentum change, as for the contact's load (L-AVTHOATPZEICXE2S), or from the spin's change and the contact's torque (the rig's `implied`).
