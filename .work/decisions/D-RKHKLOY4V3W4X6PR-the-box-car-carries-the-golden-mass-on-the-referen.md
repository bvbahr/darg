---
status: accepted
date: 2026-12-17
read_if:
  - you change the box car or move the W scenarios onto the 4x4
  - a brake or drive gate moves with the wheel's inertia
refs:
  - src/box_car/spec.c3#with_chassis_centre_x
  - src/box_car/car.c3#build
  - src/box_car/fenders.c3
  - fixtures/box_car.json
  - fixtures/fender_probes.json
  - src/box_car/car.c3#Rig
  - src/sources_tests/box_car_tests.c3
---

# D-RKHKLOY4V3W4X6PR The box car carries the golden mass on the reference's fitted-box wheels, skelly's tyre and Goose's tub, in a source root of its own

## Context
The C3 line has no 4x4 until S4, so W builds a box car again as the scenarios' only regression guard. Two gates need an off-centre mass (W3.2's lighter rear and W2.1's centred control, D-DU42U7DAXOV6LMZ7), and the brake gates turned on the wheel's inertia.

## Decision
The box car is a source root of its own, shared by the tests and the sources' tests. It carries skelly's golden mass distribution with its off-centre centre, and a centred copy for the control that moves the whole car's centre and works each corner's share again. The wheel's inertia is the reference's fitted boxes', from the wheel model's collision boxes held to the pinned sidecar, the mass split by volume. Each corner's spring carries that corner's lever-rule share, as Goose's rig does, so every corner has the same sag. The tyre carries skelly's friction and rolling resistance, and the joints the tuning's hold. The steering stop is the inner wheel's Ackermann angle at the cited lock, and a lock whose turning circle falls inside the track is refused. The chassis is Goose's tub with test-only, massless fender probes (owner's ruling 2a). The tyres are spheres (D-LSGJGT7RDXZBPSIH); a faceted tyre exists only where a scenario asks the rig for one (W1.4's 32-sided slope roll, W10's hulls), and the box car's spec refuses a tuning whose tyres have sides, so the shipped tuning cannot put it on hulls.

## Why
Two scenarios need a faceted tyre: Goose's W1.4 gates a 32-sided tyre's slope roll, and W10 compares hulls against the sphere. Every other scenario, and the shipped tuning, stands on spheres; a rig option that only a scenario sets gives those two their facets without risking the rest.

Every figure of the car's makeup above is read from a cited source, so a test fails if one drifts and no figure of the box car's own stands in for the 4x4's. A uniform disc's inertia put W3.2's rolling rear right under its gate (0.732 against Goose's 0.807) and W3.1's speed after the stop below zero; the fitted boxes give 0.808 and a positive residual with the gates as written. Without the rolling resistance W3.2's predicted deceleration moves by about 3 %. A stop short of the Ackermann angle would hold a wheel short of its target.

## Consequences
- S4 swaps the box car for the 4x4 behind the wheel seam and recomputes the predictions, with the gates unchanged; the box car is then deleted.
- A spec change that moves a share or the inertia moves the brake and drive figures, and the tests holding the spec to the golden and the pinned vehicle fail first.
