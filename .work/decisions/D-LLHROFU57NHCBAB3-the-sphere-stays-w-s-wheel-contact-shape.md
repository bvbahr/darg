---
status: accepted
date: 2026-12-16
read_if:
  - changing the wheel's contact shape
refs:
  - .work/slice/U-OMJTIPX336RZR5EK-wheel-joint-fixture/DESIGN.md
  - physics/wheel_contact_test.pmr#attach
---

# D-LLHROFU57NHCBAB3 The sphere stays W's wheel contact shape

## Context
W chose a sphere tyre from the Goose run's coast (a hull loses most of a coast to its facets). The rig compared a capsule against it (L-WVU5KX7JYKP4RVSK).

## Decision
The sphere stays. The capsule is not adopted.

## Why
The capsule's measured costs (sideways force and steering offset at the car's body roll, yaw over a kerb) are effects on the vehicle; its possible gains are single rig launches whose cause is unexplained.

## Consequences
The angled kerb, the seam and sideways load stay unmeasured (B-TVNLGQYJ7FBJJFPU). A later shape change starts from those, not from this rig alone.
