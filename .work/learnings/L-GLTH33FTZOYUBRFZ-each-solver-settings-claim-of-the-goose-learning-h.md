---
date: 2026-12-17
read_if:
  - choosing the step, sub-steps, workers or continuous collision
  - a car sinks on landing or passes through a thin obstacle
  - relying on replay determinism
refs:
  - src/sources_tests/landing_tests.c3#the_hold_hertz_and_the_step_are_measured
  - src/sources_tests/stability_tests.c3#the_drive_repeats_to_the_bit
  - src/tests/pile_tests.c3#a_pile_runs_the_same_across_workers
  - src/sources_tests/bump_tests.c3#the_bump_stop_holds_and_the_filter_has_work
  - src/sources_tests/obstacle_tests.c3#a_wall_stops_the_car_with_continuous_collision
  - src/sources_tests/drive_tests.c3#the_car_rides_at_road_speed
---

# L-GLTH33FTZOYUBRFZ Each solver-settings claim of the Goose learning holds on the C3 box car, the sink refined

## Observation
Each claim of L-FPJ7IBNPAAUNB2AN, tested through C3's binding on the W box car:
- Hold hertz 30 to 120 changes no landing: confirmed by W8's 27 cells; across them the sink moved by at most 6e-8 m and no gate moved, though the landings are not bit for bit equal. No landing from 0.1 to 2.0 m gains energy (the fastest rise is at most 0.207 of the fall's speed).
- Sink by the step: confirmed, 2.0 m in 8 sub-steps sinks 79.0 mm at 1/60 s and 6.9 mm at the game's step (Goose 7.9 cm and 7 mm), and 8 sub-steps sink more than 4. Refined: the sink is not monotonic in sub-steps, as 2 sub-steps sink more than 4 too (24.1, 7.5 and 79.0 mm in 2, 4 and 8).
- A 0.2 m ridge at 15 m/s pulls a wheel off its joint line by the step: confirmed, 0.137 m at 60 Hz and 5.1 mm at the game's step (Goose 0.16 m and 5 mm), so the 3 cm the design allowed holds only at the game's step.
- 1 and 4 workers and a repeat match bit for bit: confirmed for the box car's 14 s drive at 60 Hz in 4 sub-steps, asserted at every sample; a 400-box pile agrees in its final transforms across 1 and 4 workers and a repeat, measured and not asserted. One car gives Box3D few contacts, and nothing shows its work was split among the workers, so the car's agreement does not show workers agreeing on shared work. The pile is the comparison made for that, and B's probe shows that a pile's work does reach several threads.
- One sub-step is stable but rides off at 30 and 15 Hz: confirmed, 0.069 m and 0.298 m off the reference (Goose 0.074 and 0.30); 4 sub-steps cut the 1/15 s offset to 0.016 m and 8 to 0.003 m, so the sub-step count, not the step alone, sets the ride height. The highest travel in that cell does not depend on the joint's upper stop (unchanged with the stop 0.5 m higher or 0.2 m lower); at 1/240 s it does.
- Wall and step with continuous collision: confirmed. Into the 0.05 m wall at 25 m/s nothing passes the far face with it on; with it off the chassis ends 0.219 m past the far face and the tyres stay inside. On the 0.25 m step the deepest tyre sinks 6.4 mm on against 83.0 mm off (Goose 6.6 and 82); with it on the car ends hung on the step, with it off it climbs. With it on, the tyres stop 0.026 m short of the wall, not the tub's lead of 0.285 m, as the wheels slide forward of the stopped tub in their soft joints by 0.264 m.
- The spinning wheel's sink at road speed: confirmed, 0.107 m at 60 Hz and 5.5 mm at the game's step (Goose's figures), and a 0.02 m strip at 25 m/s keeps 0.806 of the speed at 60 Hz and 0.963 at the game's step for the same reason.
- An off-centre mass creeps round under full throttle, shrinking with the step: confirmed, -4.90 degrees at 60 Hz, -0.24 at the game's step, 0.001 with the centre on the midline.

## Why it matters
The step and sub-steps, not tuning, decide sink, joint separation, ride height and the strip's loss on this line too, which keeps the game at 240 Hz in 8 sub-steps (D-WLIIH7NBQGAYV46D) and continuous collision on. A replay claim beyond one car or the pile needs its own test.
