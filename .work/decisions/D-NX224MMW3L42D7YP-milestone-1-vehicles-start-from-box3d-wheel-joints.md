---
status: accepted
date: 2026-12-16
read_if:
  - you build or change the vehicle physics model
  - you consider cast-based wheels or a custom tyre model
  - you give surfaces their own grip
refs:
supersedes:
  - D-RVOUF5ERZNJVVNK6
---

# D-NX224MMW3L42D7YP Milestone 1 vehicles start from Box3D wheel joints; contact callbacks are not yet settled for the C3 line

## Context
Box3D offers a WheelJoint with suspension, a spin motor and steering, and continuous collision detection on by default. When the owner set the baseline, nothing in Goose or skelly showed a wheel-joint car being driven. The alternative is cast-based wheels with darg's own tyre forces (kickoff sheet, question vehicle-model; independent review of the first draft). The Goose line's physics package left out Box3D's custom contact filters and pre-solve callbacks, which bound that line's per-surface grip to materials and friction mixing, or to a switch to cast-based wheels. The C3 line reaches Box3D through its own extern bindings, so that limit is not inherited.

## Decision
Milestone 1 starts from a bounded wheel-joint baseline. It switches to cast-based wheels only if the baseline fails the envelope the owner set. Whether the C3 line binds and uses Box3D's contact callbacks is left open for the owner.

## Why
It is the least code that reaches a drivable car, so the owner can judge feel early. Test evidence decides the switch, not a prior belief about which model is better. The callback policy shapes the binding and the vehicle code beyond this baseline, so it is the owner's call, put to them on its own sheet.

## Consequences
- The vehicle code keeps the wheel model behind one seam, so a switch to cast-based wheels replaces the wheel model, not the vehicle.
- Until the owner settles the callback policy, per-surface grip work assumes neither callbacks nor their absence and states which it needs.
- A switch to cast-based wheels, or the callback policy, is a new decision that supersedes this one; a switch carries the failed test as its evidence.
