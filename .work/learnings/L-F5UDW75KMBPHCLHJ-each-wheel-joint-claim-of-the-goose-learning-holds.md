---
date: 2026-12-17
read_if:
  - building or tuning a wheel joint
  - reading wheel load, spin or joint error
  - an unsteered wheel's torque looks doubled
refs:
  - src/tests/wheel_axis_tests.c3#identity_frames_slide_on_x_and_spin_about_z
  - src/sources_tests/rest_tests.c3#the_car_rings_down_at_its_ride
  - src/sources_tests/drive_tests.c3#the_warm_start_is_measured_with_steering_off
  - src/sources_tests/drive_tests.c3#a_wheel_without_fast_rotation_stops_at_the_spin_clamp
  - src/sources_tests/drive_tests.c3#the_wheels_spin_ahead_of_the_road_by_a_bounded_lead
  - src/sources_tests/grip_tests.c3#switching_the_ground_takes_the_corner_to_the_new_limit
  - src/sources_tests/steering_tests.c3#the_car_turns_the_kinematic_corner
  - src/sim/vehicle/wheel.c3#State
---

# L-F5UDW75KMBPHCLHJ The Goose wheel-joint claims through C3's binding: all but the force getter's held, one half untested

## Observation
Each claim of L-7GPZS5R3EZML2HV3, tested through C3's own binding on the W box car at the physics pin:
- Axes: confirmed by W0's probe. Suspension runs along frame A's x, spin about B's z, steering about A's x; Goose's WheelJointDef comment is wrong as the learning says.
- Spring on the joint's reduced mass: confirmed by W1's ring-down, 1.83 Hz and damping 0.667 for 2 Hz and 0.7 asked (Goose 1.87 and 0.69; a 60 Hz step quantises the time).
- Spin clamp at pi/4 radians a step without fast rotation: confirmed by W2.2's control, 16.92 m/s against the predicted 17.67.
- Doubled spin warm-start with steering off: confirmed in the car, not in the joint. With the rear pair's steering off the car accelerates at 1.531 of the prediction against 1.005 with it on, while the joint's own spin torque reads its limit either way, so a torque is checked through the acceleration it gives.
- Spin ahead of the road: confirmed by W2.1, 9.1 % at 60 Hz and 1.3 % at the game's step (Goose 9 % and 1.5 %).
- Zero-limit steering holds the loaded rear wheels within 0.07 degrees: confirmed by W5.2 and W5.3, 0.0044 degrees in the corner and 0.0450 in the slide.
- The constraint-force getter: contradicted in its cause; it is faulty, not stale (L-XN23I7UYPX336U6C). That rests on Box3D's source and a probe, not on W1's named comparison, which no longer reads the getter. Loads come from the contact manifolds, whose sum is the weight at 60 Hz and at the game's step.
- `total_normal_impulse` over the step is twice the weight at rest: confirmed by W1, 2.0000 at both rates.
- A rolling wheel reads no load on its last sub-step while grounded: confirmed and stronger. At 25 m/s every grounded wheel-step read zero (716 of 716 at 60 Hz, 2876 of 2876 at the game's step), not some, so a rolling car's grip and contact are never read from that load.
- The hub's distance off the joint line as the joint error: carried as the separation W6 and W8 gate. Under drive and steering it is about a millimetre on the soft joint, so a later gate sets its bound from its own load and not from the settled car's micrometre. Whether the joint's own linear separation includes the suspension's travel is not tested here.
- A shape's friction change applies on the next step: confirmed by W7.2; the chassis's positions and velocities equal the unswitched run's through the switch's sample and differ at the next.

## Why it matters
The claims confirmed above held through C3's binding as through Goose's wrapper, so they are Box3D's behaviour at the pin and not a wrapper's. The getter's claim did not hold as stated, and whether the joint's own separation includes the travel is untested. S4 builds the 4x4 on the same joint and seam, and each item above gives wrong numbers silently rather than an error.
