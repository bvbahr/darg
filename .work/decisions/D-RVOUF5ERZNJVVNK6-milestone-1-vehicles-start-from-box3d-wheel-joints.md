---
status: accepted
date: 2026-12-16
read_if:
  - you build or change the vehicle physics model
  - you consider cast-based wheels or a custom tyre model
refs:
---

# D-RVOUF5ERZNJVVNK6 Milestone 1 vehicles start from Box3D wheel joints

## Context
Box3D offers a WheelJoint with suspension, a spin motor and steering, and continuous collision detection on by default. Nothing in darg or skelly yet shows a wheel-joint car being driven. The alternative is cast-based wheels with darg's own tyre forces (kickoff sheet, question vehicle-model; independent review of the first draft).

## Decision
Milestone 1 starts from a bounded wheel-joint baseline. It switches to cast-based wheels only if the baseline fails the envelope the owner set.

## Why
It is the least code that reaches a drivable car, so the owner can judge feel early. Test evidence decides the switch, not a prior belief about which model is better.

## Consequences
- The vehicle code keeps the wheel model behind one seam, so a switch to cast-based wheels replaces the wheel model, not the vehicle.
- Per-surface grip comes from materials and friction mixing, or from a cast-based switch. Box3D's contact filters and pre-solve callbacks, which the Goose line cannot reach, stay unused on the pomar line for parity (D-75UCGDI4NJ6HMGKU).
- A switch to cast-based wheels is a new decision that supersedes this one, with the failed test as its evidence.
