---
created: 2026-12-16
---

# B-ZSNZBLLVKFOF54B7 W11 step with continuous collision: the car neither climbs nor stops

## Why
With the shipped continuous collision the car meets W11's step and neither climbs nor stops, which DESIGN does not accept; the owner's call on whether it should climb decides the remedy.

## Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

## Notes
Known failure with no remedy yet: see L-EXZBBRIBBKAELEOF. The owner decides whether the car should climb a 0.25 m step at 8 m/s; the control without continuous collision climbs it.

The 4x4 (classic_fixture::the_4x4, 60 Hz in 4 sub-steps, task w-obstacle-4x4) does not share the box car's failure: with and without continuous collision its W11.3 run ends rebounded, at rest, facing forward (heading 2.2 and 4.0 degrees), thrown back 0.82 and 0.78 m/s (bound 1.2), rolled back 2.64 and 2.40 m (bound 5.05), and every outcome bound holds (src/assets/classic_w_obstacle_test.pmr). Only the box car's "neither climbed nor stopped" remains, kept in src/sim/wheel_obstacle_test.pmr until the box car's W11 goes.
