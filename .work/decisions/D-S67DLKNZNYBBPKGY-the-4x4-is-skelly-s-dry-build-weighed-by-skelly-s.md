---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you build the 4x4's bodies, mass or collision
  - you compare a vehicle's mass, centre or inertia with another figure
refs:
  - src/assembly.goose#assemble
  - src/assembly.goose#properties
  - src/mass.goose
  - src/tests/assembly_tests.goose
---

# D-S67DLKNZNYBBPKGY The 4x4 is skelly's dry build, weighed by skelly's assembly rule

## Context
skelly's blueprint fits parts at the release's sites; the release exports per-part mass, centre and boxes but no inertia, and its tool weighs the kerb build (fluids included).

## Decision
The 4x4 is skelly's dry build: every fitting and the stowed spare are rigid kit on one chassis body, the four road wheels separate. Mass, centre and inertia follow skelly's `assembledVehicle` rule (each part's mass spread over its boxes by volume, cuboid plus parallel axis, diagonal only), golden-tested against skelly's own code at the pin. Release sites the blueprint does not fit are left out only when they name no skelly item; one that does is refused as drift.

## Why
One rule for mass in darg and skelly keeps the two from disagreeing on how the car handles. A darg-only method (re-centred boxes, mesh integral) lands 2 to 6 % apart, within the method's limit but a second truth to maintain.

## Consequences
- The chassis weighs 1580.6 kg with inertia 2879 / 2972 / 582 kg m2; the whole car 1687.0 kg dry, 3068 / 3206 / 655.
- Tyres and rims overlap axle and brake boxes by design, so the wheels must not collide with the chassis body.
- Box3D sees about 750 boxes on one body; their cost is unmeasured.
