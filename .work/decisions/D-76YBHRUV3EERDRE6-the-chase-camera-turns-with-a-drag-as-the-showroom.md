---
status: accepted
date: 2026-12-16
read_if:
  - changing the chase camera's or the orbit's input
refs:
  - src/chase_bindings.goose#to_command
  - src/orbit.goose#drag
---

# D-76YBHRUV3EERDRE6 The chase camera turns with a drag as the showroom's orbit does, and the stick's way as a game's camera

## Context
The chase camera turns by a mouse drag and by the right stick (B-I3ILTVEBYIJMT373), and the two conventions people know point opposite ways.

## Decision
A drag turns the chase camera as the showroom's orbit does: the vehicle turns with the drag. The right stick turns it as a game's camera stick does: the camera goes the stick's way. The turn and zoom stay until C or the stick's click, as the overlay lists. The owner kept the direction and distance as built (sheet s4-feel).

## Why
Each input follows the convention its users already have; the showroom and the chase camera agree for the mouse.

## Consequences
A change to either direction is a change to both the showroom and the chase camera for the mouse.
