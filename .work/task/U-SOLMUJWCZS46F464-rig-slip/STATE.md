---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the driven rig reads the motor spin torque (wheel_joint_get_spin_torque) and the contact tangent impulse, and the slip is attributed with figures
---

# task/rig-slip

## Purpose
The driven rig's steady slip at coarse steps is attributed, with figures, to the solver or to a resistance

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-B66EAIHJPDJRIXTY Read the spin torque and tangent impulse in the driven wheel rig to explain its steady slip

### Why
The driven rig shows a steady slip at coarse steps (the chassis up to 8 % short of the speed the spin means); whether it is the solver or a resistance is unknown, and it decides whether a finer step or a tyre setting removes it.

### Done-when
- the driven rig reads the motor spin torque (wheel_joint_get_spin_torque) and the contact tangent impulse, and the slip is attributed with figures

### Notes
TODO


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
