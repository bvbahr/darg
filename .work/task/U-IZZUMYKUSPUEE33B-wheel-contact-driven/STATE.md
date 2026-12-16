---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - the wheel_contact measurement repeated with the spin motor driving, at 60, 120 and 240 Hz
  - the Evidence table gives each shape's figures from the held-speed table with the chassis free along the road and the wheel driven by its spin motor at the 4x4's drive torque per wheel (W's DESIGN or the assembled 4x4's content), with the motor's torque and speed and how the run is brought to speed stated
  - the tests assert only rig invariants (finite values, suspension within its stops, hub with the chassis, a nonempty window), nothing about the figures
---

# task/wheel-contact-driven

## Purpose
Show what the wheel contact figures do when the spin motor drives the corner and the chassis point is free along the road.

## Scope
In: the held-speed rig's driven mode, its table.
Out: choosing a shape or step rate; the four-wheel car.

## Context & constraints
The held-speed rig (U-XFJAABKFC6CK4LMK) and its asserts stay; DESIGN.md of U-OMJTIPX336RZR5EK gives the drive torque.

### Origin
Promoted from backlog: B-AF7SPQRMWUKDGDD3 Repeat the wheel contact measurement with the wheel driven by its spin motor

### Why
The wheel-contact rig holds the chassis speed and lets the wheel roll free; at 60 Hz and 30 m/s the round wheels spin up to 9 % ahead of the road. Driven by its spin motor at the 4x4's torques, that lead may act on the chassis, which the held-speed rig cannot show.

### Done-when
- the wheel_contact measurement repeated with the spin motor driving, at 60, 120 and 240 Hz


## Next
Sonnet coder measures on physics/wheel_contact_test.pmr's rig with the spin motor driving

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
Reproduce (the second prints both tables' rows again): `physics/box3d.sh test`; `physics/box3d.sh build && tools/pomar test physics --run wheel_contact -v`.

Results: `tools/check` clean; `tools/pomar test src` 547 passed; `physics/box3d.sh test` 55 passed (three new driven tests).

**Rig.** The held-speed rig (physics/wheel_contact_test.pmr) with `Drive.Driven`: the same corner (chassis point 395.15 kg locked against turning and sideways, 26.6 kg wheel R 0.375 on the wheel joint, 2 Hz, zeta 0.7, +-0.2 m), but the chassis point is no longer set to the speed; it is free along the road. The two modes share every line but the launch and the speed hold (`Drive`).
**Motor.** `wheel_joint_set_max_spin_torque` 490 N m, `wheel_joint_set_spin_motor_speed` v/R (13.33, 40.0, 80.0 rad/s), `wheel_joint_enable_spin_motor`, set after the 1 s settle, from rest. The torque is DESIGN.md of U-OMJTIPX336RZR5EK ("Drive and brake"): the engine's 400 N m peak x third gear 1.4 x high range with final drive 3.5 / 4 driven wheels = 490 N m per wheel (computed in the test from those three figures). Steering is enabled with limits 0 and 0 (hertz 10, damping 1, 1500 N m, DESIGN's front values) so the spin motor is warm-started once (L-IC5C5BYVPS33XTCL, DESIGN source 6).
**Bringing a run to speed.** Motor target v/R at the torque cap, from rest; the run-up begins when the wheel's spin reaches 99 % of the target (the chassis point lags the target by up to a few per cent, see below), then 2 s of run-up, then 100 m of chassis travel measured. Ground half length 350 m (was 150), start -345 m. Columns as the held-speed table's, plus the road speed: the chassis point's mean z-speed over the window. Spin / (v/R) here is the wheel's mean spin over (road speed / R).

**Tests assert** only rig invariants: finite positions, wheel spin and contact impulse each step; suspension within its stops + 5 cm; hub within 2 m of the chassis point along the road; nonempty window; the window finished within the time cap; the settle's loaded contact and sag.
**Detached wheel.** With the wheel joint not created (the motor calls and the settle's sag assert switched off for the check, edit reverted) all three driven tests fail on the first step: "the suspension is 5.15 m up after 1 steps, its stops are -0.138 and 0.262" (the chassis point falls from its start, the wheel is not under it).

Driven (spin motor at 490 N m, chassis free along the road):

| contact shape | step Hz | target speed m/s | chassis point swing mm | hub swing mm | steps with no loaded contact | largest hub offset along the road mm | spin / (v/R) | road speed over the window m/s |
|---|---|---|---|---|---|---|---|---|
| cylinder hull, 32 sides | 60 | 5 | 4.065 | 8.978 | 0 of 1206 | 0.214 | 1.011 | 4.977 |
| cylinder hull, 32 sides | 60 | 15 | 9.809 | 18.979 | 0 of 414 | 86.807 | 1.036 | 14.482 |
| cylinder hull, 32 sides | 60 | 30 | 31.533 | 30.986 | 0 of 212 | 447.170 | 1.058 | 28.332 |
| cylinder hull, 32 sides | 120 | 5 | 0.627 | 2.328 | 0 of 2427 | 0.122 | 1.009 | 4.944 |
| cylinder hull, 32 sides | 120 | 15 | 3.838 | 6.416 | 260 of 822 | 60.867 | 1.027 | 14.600 |
| cylinder hull, 32 sides | 120 | 30 | 1.422 | 13.343 | 102 of 410 | 42.004 | 1.025 | 29.265 |
| cylinder hull, 32 sides | 240 | 5 | 0.104 | 1.844 | 0 of 4856 | 0.107 | 1.006 | 4.942 |
| cylinder hull, 32 sides | 240 | 15 | 0.576 | 2.388 | 495 of 1617 | 0.061 | 1.008 | 14.840 |
| cylinder hull, 32 sides | 240 | 30 | 1.800 | 6.723 | 507 of 813 | 51.178 | 1.012 | 29.537 |
| capsule along the axle | 60 | 5 | 0.001 | 0.001 | 0 of 1208 | 0.000 | 1.007 | 4.966 |
| capsule along the axle | 60 | 15 | 0.004 | 0.002 | 0 of 413 | 0.000 | 1.032 | 14.530 |
| capsule along the axle | 60 | 30 | 0.002 | 0.001 | 0 of 215 | 0.015 | 1.073 | 27.949 |
| capsule along the axle | 120 | 5 | 0.001 | 0.001 | 0 of 2404 | 0.000 | 1.002 | 4.991 |
| capsule along the axle | 120 | 15 | 0.000 | 0.000 | 0 of 808 | 0.000 | 1.011 | 14.844 |
| capsule along the axle | 120 | 30 | 0.010 | 0.005 | 0 of 412 | 0.000 | 1.029 | 29.160 |
| capsule along the axle | 240 | 5 | 0.000 | 0.000 | 0 of 4805 | 0.000 | 1.001 | 4.995 |
| capsule along the axle | 240 | 15 | 0.000 | 0.000 | 0 of 1606 | 0.000 | 1.004 | 14.941 |
| capsule along the axle | 240 | 30 | 0.013 | 0.005 | 0 of 806 | 0.000 | 1.008 | 29.771 |
| sphere | 60 | 5 | 0.009 | 0.014 | 0 of 1208 | 0.000 | 1.007 | 4.966 |
| sphere | 60 | 15 | 0.016 | 0.016 | 0 of 413 | 0.000 | 1.032 | 14.531 |
| sphere | 60 | 30 | 0.095 | 0.076 | 0 of 217 | 0.015 | 1.085 | 27.639 |
| sphere | 120 | 5 | 0.006 | 0.012 | 0 of 2406 | 0.000 | 1.002 | 4.988 |
| sphere | 120 | 15 | 0.023 | 0.027 | 0 of 810 | 0.000 | 1.013 | 14.812 |
| sphere | 120 | 30 | 0.006 | 0.025 | 0 of 412 | 0.004 | 1.029 | 29.150 |
| sphere | 240 | 5 | 0.007 | 0.008 | 0 of 4806 | 0.000 | 1.001 | 4.994 |
| sphere | 240 | 15 | 0.004 | 0.011 | 0 of 1606 | 0.000 | 1.004 | 14.941 |
| sphere | 240 | 30 | 0.028 | 0.046 | 0 of 808 | 0.000 | 1.009 | 29.720 |

Held-speed (the merged rig, rerun on this branch; chassis point set to the speed):

| contact shape | step Hz | target speed m/s | chassis point swing mm | hub swing mm | steps with no loaded contact | largest hub offset along the road mm | spin / (v/R) | road speed over the window m/s |
|---|---|---|---|---|---|---|---|---|
| cylinder hull, 32 sides | 60 | 5 | 3.460 | 9.153 | 0 of 1203 | 0.366 | 1.007 | 4.988 |
| cylinder hull, 32 sides | 60 | 15 | 7.333 | 19.416 | 0 of 402 | 173.157 | 1.005 | 14.927 |
| cylinder hull, 32 sides | 60 | 30 | 22.204 | 32.496 | 0 of 201 | 436.905 | 0.998 | 29.821 |
| cylinder hull, 32 sides | 120 | 5 | 0.917 | 2.319 | 0 of 2403 | 0.214 | 1.003 | 4.994 |
| cylinder hull, 32 sides | 120 | 15 | 2.023 | 6.474 | 254 of 800 | 0.244 | 0.992 | 14.989 |
| cylinder hull, 32 sides | 120 | 30 | 0.756 | 11.790 | 100 of 401 | 39.658 | 0.995 | 29.927 |
| cylinder hull, 32 sides | 240 | 5 | 0.210 | 1.851 | 0 of 4802 | 0.183 | 1.003 | 4.998 |
| cylinder hull, 32 sides | 240 | 15 | 0.454 | 2.361 | 488 of 1600 | 0.214 | 0.997 | 14.997 |
| cylinder hull, 32 sides | 240 | 30 | 1.675 | 7.212 | 486 of 800 | 45.929 | 0.993 | 29.992 |
| capsule along the axle | 60 | 5 | 0.000 | 0.000 | 0 of 1200 | 0.000 | 1.007 | 5.000 |
| capsule along the axle | 60 | 15 | 0.003 | 0.003 | 0 of 400 | 0.000 | 1.034 | 15.000 |
| capsule along the axle | 60 | 30 | 0.067 | 0.035 | 0 of 200 | 0.000 | 1.074 | 30.000 |
| capsule along the axle | 120 | 5 | 0.001 | 0.001 | 0 of 2400 | 0.000 | 1.002 | 4.999 |
| capsule along the axle | 120 | 15 | 0.018 | 0.009 | 0 of 800 | 0.000 | 1.011 | 15.000 |
| capsule along the axle | 120 | 30 | 0.000 | 0.000 | 0 of 400 | 0.031 | 1.031 | 30.000 |
| capsule along the axle | 240 | 5 | 0.006 | 0.000 | 0 of 4799 | 0.000 | 1.001 | 5.002 |
| capsule along the axle | 240 | 15 | 0.000 | 0.000 | 0 of 1600 | 0.000 | 1.004 | 15.000 |
| capsule along the axle | 240 | 30 | 0.023 | 0.011 | 0 of 800 | 0.000 | 1.008 | 30.000 |
| sphere | 60 | 5 | 0.009 | 0.014 | 0 of 1200 | 0.000 | 1.007 | 5.000 |
| sphere | 60 | 15 | 0.009 | 0.017 | 0 of 400 | 0.000 | 1.034 | 15.000 |
| sphere | 60 | 30 | 0.104 | 0.062 | 0 of 200 | 0.000 | 1.086 | 30.000 |
| sphere | 120 | 5 | 0.006 | 0.011 | 0 of 2400 | 0.000 | 1.003 | 4.999 |
| sphere | 120 | 15 | 0.054 | 0.035 | 0 of 800 | 0.000 | 1.013 | 15.000 |
| sphere | 120 | 30 | 0.006 | 0.022 | 0 of 400 | 0.031 | 1.031 | 30.000 |
| sphere | 240 | 5 | 0.005 | 0.007 | 0 of 4799 | 0.000 | 1.001 | 5.002 |
| sphere | 240 | 15 | 0.001 | 0.006 | 0 of 1600 | 0.000 | 1.004 | 15.000 |
| sphere | 240 | 30 | 0.100 | 0.076 | 0 of 800 | 0.031 | 1.009 | 30.000 |

**Observations**
- Driven runs finish all 27 windows; the wheel's spin reaches the target in every run. Road speed over the window is below the target (5 m/s 4.94 to 4.99; 15 m/s 14.48 to 14.94; 30 m/s 27.64 to 29.77), by most at 60 Hz (0.5 % at 5 m/s, 3 % at 15, 5.6 to 7.9 % at 30) and least at 240 Hz (0.1 to 1.5 %). The wheel spins faster than the road speed means: spin / (v/R) is above 1 in every driven run, 1.001 to 1.085, largest at 60 Hz and 30 m/s for the sphere (1.085) and capsule (1.073), where the held rig had 1.086 and 1.074.
- Chassis and hub swings, loaded contact and hub offset of the driven runs are of the same order as the held runs for each shape and rate. Hull, steps with no loaded contact at 15 and 30 m/s, 120 Hz then 240 Hz: driven 260 and 102, 495 and 507; held 254 and 100, 488 and 486; all other hull runs 0; none of the 54 sphere and capsule runs, held or driven, has a step without loaded contact. Hull chassis swing driven 31.5 mm at 60 Hz and 30 m/s against held 22.2 mm; 3.84 mm at 120 Hz and 15 m/s against 2.02 mm; the other hull pairs differ by under 1.2 mm. Sphere and capsule swings are 0.11 mm or under in both modes.
- The held rows differ from the merged task's table in the hull rows at 60 Hz and 30 m/s (22.2 against 34.6 mm) and a few others by tenths of a millimetre: this branch's ground is longer and the roll starts at -345 m instead of -145 m. Hypothesis: the swing of a hull at a step rate this coarse depends on where the facets fall along the road, which the start shifts; not tested.
- The lead of spin over road speed does not show as a drive transient: in a 60 Hz, 15 m/s sphere debug run (not kept) the chassis point stayed at 14.53 m/s for 25 s while the wheel stayed at 40.0 rad/s (the motor's target). Hypothesis: with no resistance, the steady state keeps a slip the solver does not close at coarse steps; not tested (no motor torque was read).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: on the wheel contact rig with the spin motor at 490 N m and the chassis point free, the wheel's spin runs ahead of the road speed by 0.1 to 8.5 % (most at 60 Hz, 30 m/s) and the chassis point's speed falls short of the motor's target by up to 8 %, for every shape; the swings and loaded contact are of the held rig's order (hull at 120 and 240 Hz still has 100 to 507 steps with no loaded contact). The mechanism is a hypothesis, untested.
- [ ] backlog: read the motor's spin torque (wheel_joint_get_spin_torque) and the contact's tangent impulse in the driven rig to see whether the steady slip at coarse steps is the solver's or a resistance.
- [ ] backlog: the held rows depend on where the roll starts for the hull at 60 Hz (22.2 against 34.6 mm); repeat from several start offsets before a swing figure is quoted.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 driven mode and table measured
