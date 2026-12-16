---
status: accepted
date: 2026-12-16
read_if:
  - you draw or pose a part of the assembled vehicle
  - you add a turn to a placed part
refs:
  - src/content/assembly.pmr#transform
  - src/stage/vehicle_look.pmr
---

# D-OJ6RMIL4FR37LSSA A part's turn becomes a matrix in one place, assembly::transform, which the showroom and the mass agree on

## Context
The showroom drew placements sites while the physics weighed the assembly's parts, so a part's turn became a matrix in one place and a point in another.

## Decision
`assembly::transform` is the one place a part's turn (None, Mirrored, HalfTurn) becomes a matrix; the stage's drawing and its orbit bounds use it, and a test holds it to where `mass::Piece.place` puts each part's centre of mass.

## Why
Two derivations of one turn can drift apart unseen; a single one, checked against the mass, keeps the picture where the weight is, the seated spare included.

## Consequences
- Game-drive poses each body's parts by this transform, then the body's pose; a new turn is added here and to `mass::Piece.place` together, or the test fails.
