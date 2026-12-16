---
date: 2026-12-16
read_if:
  - choosing or changing the wheel's contact shape
  - explaining sideways force or steering offset at small body roll
refs:
  - physics/wheel_contact_test.pmr#attach
  - physics/wheel_contact_test.pmr#wheel_contacts
---

# L-WVU5KX7JYKP4RVSK A capsule wheel adds sideways force, steering offset and kerb yaw that a sphere does not

## Observation
On a corner rig whose sideways and forward velocity is reset every step (single runs), at W5.3's 3.4 degrees of roll a capsule rolling straight pushes the corner sideways with 15 to 16 % of the corner's weight and sits 4.3 to 4.5 degrees off its steering target; a sphere pushes almost nothing. Across a perpendicular kerb the capsule yaws (up to 37 degrees, its steering spring at the cap) while the sphere crosses straight. Steered on flat ground the capsule bears on two points across its axis and lags its steering target slightly; lateral force is near the friction limit for both. At 8 m/s over a 0.25 m kerb the capsule's hub rises half as high as the sphere's, a measured difference whose cause was not found.

## Why it matters
A capsule is a source of sideways force and steering disturbance at the body roll the car reaches, which a sphere is not. Its possible gains (a contact line, a lower launch) are single rig runs, not vehicle evidence.
