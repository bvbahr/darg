---
status: accepted
date: 2026-12-17
read_if:
  - you add a theory function for W
  - a fixture reads a corner or a centre height
refs:
  - src/sim/theory_fixture.pmr
  - src/sim/car.pmr#corner
---

# D-M2X3COGVGUWEQ44E W's theory takes the vehicle wherever a mount, the placement offset or the mass's place matters

## Context
W was written against the centred box car. The 4x4 has off-centre mounts, a mass that sits off the middle, and a 7 mm placement offset. A theory that reads only the spec gives it the box car's symmetric figures.

## Decision
Theory functions take the vehicle wherever a mount, the offset or the mass's place enters the figure, and fixtures read corners through `car::corner`. Spec-only functions stay for whole-car figures that do not depend on place: mass, wheelbase, front share and the bicycle model.

## Why
The alternative was to keep the spec theory and widen W's bounds for the 4x4. That would hide real differences: per side, the 4x4 tips at 49.8° and 48.0°, and only one of its rear wheels locks. Centred corners derived in a fixture could also be passed to an off-centre car by accident.

## Consequences
A theory figure for a vehicle is checked against an oracle worked from golden, not from the code under test. A new theory function says which of the two it is. `Corner.derive` with centred mounts goes once the box car does.
