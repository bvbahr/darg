---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - the wheel_contact measurement repeated with the spin motor driving, at 60, 120 and 240 Hz
  - the Evidence table gives each shape's figures from the held-speed table with the chassis free along the road and the wheel driven by its spin motor at the 4x4's drive torque per wheel (W's DESIGN or the assembled 4x4's content), with the motor's torque and speed and how the run is brought to speed stated
  - the tests assert only rig invariants (finite values, suspension within its stops, hub with the chassis, a nonempty window), nothing about the figures
---

# task/wheel-contact-driven

## Purpose
TODO: why this unit exists, in one or two sentences.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-AF7SPQRMWUKDGDD3 Repeat the wheel contact measurement with the wheel driven by its spin motor

### Why
The wheel-contact rig holds the chassis speed and lets the wheel roll free; at 60 Hz and 30 m/s the round wheels spin up to 9 % ahead of the road. Driven by its spin motor at the 4x4's torques, that lead may act on the chassis, which the held-speed rig cannot show.

### Done-when
- the wheel_contact measurement repeated with the spin motor driving, at 60, 120 and 240 Hz

### Notes
TODO


## Next
Sonnet coder measures on physics/wheel_contact_test.pmr's rig with the spin motor driving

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
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
