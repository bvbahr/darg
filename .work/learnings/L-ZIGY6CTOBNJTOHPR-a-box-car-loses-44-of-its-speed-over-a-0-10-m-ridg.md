---
date: 2026-12-16
read_if:
  - you set a kerb or a ridge for a vehicle
  - you read speed lost over a bump
refs:
  - src/sim/bump_fixture.pmr#takes_a_ridge_at_a_walk
---

# L-ZIGY6CTOBNJTOHPR A box car loses 44 % of its speed over a 0.10 m ridge and 54 % over 0.20 m at 15 m/s

## Observation
On the box car, a coasting 3 m/s run over a 0.10 m ridge lost 1.33 m/s (44 % of its speed), and a 15 m/s run over a 0.20 m ridge lost 8.13 m/s (54 %) and launched the hubs to 0.726 m over static. The wheels are spheres meeting the ridge's vertical face; the hub peak rise over the 0.10 m ridge was 0.102 to 0.103 m, and the stroke's end was overshot by 15 mm at speed. DESIGN bounds only that no speed is gained.

## Why it matters
Kerbs and steps in S5b will meet the same sphere-on-a-face contact; the speed cost of a 0.10 m face is large before any bound asks for it. That the sphere is the cause is a hypothesis, not tested here.
