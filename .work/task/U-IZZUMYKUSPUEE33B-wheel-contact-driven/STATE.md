---
phase: finalize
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

Results: `tools/check` clean; `tools/pomar test src` and `physics/box3d.sh test` pass (three new driven tests).

**Rig.** The held-speed rig (physics/wheel_contact_test.pmr) with `Drive.Driven`: the same corner (chassis point 395.15 kg locked against turning and sideways, 26.6 kg wheel R 0.375 on the wheel joint, 2 Hz, zeta 0.7, +-0.2 m), but the chassis point is no longer set to the speed; it is free along the road. The two modes share every line but the launch and the speed hold (`Drive`).
**Motor.** A speed-controlled motor with a torque ceiling, not a constant torque: `wheel_joint_set_spin_motor_speed` v/R (13.33, 40.0, 80.0 rad/s) with `wheel_joint_set_max_spin_torque` 490 N m, `wheel_joint_enable_spin_motor`, set after the 1 s settle, from rest. 490 N m is the configured ceiling; the torque the motor applied was not read. The ceiling is DESIGN.md of U-OMJTIPX336RZR5EK ("Drive and brake"): the engine's 400 N m peak x third gear 1.4 x high range with final drive 3.5 / 4 driven wheels = 490 N m per wheel (computed in the test from those three figures; DESIGN's own spin target is +-40 m/s over the radius, so there the motor always saturates). Steering is enabled with limits 0 and 0 (hertz 10, damping 1, 1500 N m, DESIGN's front values) so the spin motor is warm-started once (L-IC5C5BYVPS33XTCL, DESIGN source 6).
**Bringing a run to speed.** The motor target at the ceiling, from rest; the run-up begins when the wheel's spin reaches near the target, a measured threshold of 99 % of it (the chassis point lags the target, see below), runs for the distance the nominal speed covers in 2 s (2 v metres: 10, 30, 60 m; not 2 s of time), then 100 m of chassis travel is measured. Ground half length 350 m (was 150), start -345 m: ground length and start position changed together and neither was varied alone.
**Columns.** As the held-speed table's, and: spin / (nominal v/R) is the held-speed table's column (the wheel's mean spin over the target speed over the radius); spin / (road speed / R) uses the chassis point's measured mean speed over the window (1 is rolling without slip); the road speed over the window, and its mean over the window's first and last 10 m (steady where the two agree).

**Tests assert** only rig invariants: finite positions, wheel spin and contact impulse each step; suspension within its stops + 5 cm; hub within 2 m of the chassis point along the road; at least two steps in the window, a window finished within the time cap, a positive finite road speed and finite spin ratios; the settle's loaded contact and sag.
**Detached wheel.** With the wheel joint not created (the motor calls and the settle's sag assert switched off for the check, edit reverted) all three driven tests fail on the first step: "the suspension is 5.15 m up after 1 steps, its stops are -0.138 and 0.262" (the chassis point falls from its start, the wheel is not under it).

Driven (spin motor, 490 N m ceiling, chassis free along the road):

| contact shape | step Hz | target speed m/s | chassis point swing mm | hub swing mm | steps with no loaded contact | largest hub offset along the road mm | spin / (nominal v/R) | spin / (road speed / R) | road speed over the window m/s | road speed, window's first 10 m | road speed, window's last 10 m |
|---|---|---|---|---|---|---|---|---|---|---|---|
| cylinder hull, 32 sides | 60 | 5 | 4.065 | 8.978 | 0 of 1206 | 0.214 | 1.006 | 1.011 | 4.977 | 4.978 | 4.976 |
| cylinder hull, 32 sides | 60 | 15 | 9.809 | 18.979 | 0 of 414 | 86.807 | 1.000 | 1.036 | 14.482 | 14.449 | 14.465 |
| cylinder hull, 32 sides | 60 | 30 | 31.533 | 30.986 | 0 of 212 | 447.170 | 0.999 | 1.058 | 28.332 | 27.925 | 28.751 |
| cylinder hull, 32 sides | 120 | 5 | 0.627 | 2.328 | 0 of 2427 | 0.122 | 0.998 | 1.009 | 4.944 | 4.944 | 4.943 |
| cylinder hull, 32 sides | 120 | 15 | 3.838 | 6.416 | 260 of 822 | 60.867 | 1.000 | 1.027 | 14.600 | 14.584 | 14.603 |
| cylinder hull, 32 sides | 120 | 30 | 1.422 | 13.343 | 102 of 410 | 42.004 | 1.000 | 1.025 | 29.265 | 28.972 | 29.460 |
| cylinder hull, 32 sides | 240 | 5 | 0.104 | 1.844 | 0 of 4856 | 0.107 | 0.994 | 1.006 | 4.942 | 4.942 | 4.942 |
| cylinder hull, 32 sides | 240 | 15 | 0.576 | 2.388 | 495 of 1617 | 0.061 | 0.997 | 1.008 | 14.840 | 14.836 | 14.839 |
| cylinder hull, 32 sides | 240 | 30 | 1.800 | 6.723 | 507 of 813 | 51.178 | 0.997 | 1.012 | 29.537 | 29.528 | 29.562 |
| capsule along the axle | 60 | 5 | 0.001 | 0.001 | 0 of 1208 | 0.000 | 1.000 | 1.007 | 4.966 | 4.966 | 4.966 |
| capsule along the axle | 60 | 15 | 0.004 | 0.002 | 0 of 413 | 0.000 | 1.000 | 1.032 | 14.530 | 14.530 | 14.530 |
| capsule along the axle | 60 | 30 | 0.002 | 0.001 | 0 of 215 | 0.015 | 1.000 | 1.073 | 27.949 | 27.890 | 27.968 |
| capsule along the axle | 120 | 5 | 0.001 | 0.001 | 0 of 2404 | 0.000 | 1.000 | 1.002 | 4.991 | 4.991 | 4.991 |
| capsule along the axle | 120 | 15 | 0.000 | 0.000 | 0 of 808 | 0.000 | 1.000 | 1.011 | 14.844 | 14.844 | 14.844 |
| capsule along the axle | 120 | 30 | 0.010 | 0.005 | 0 of 412 | 0.000 | 1.000 | 1.029 | 29.160 | 29.160 | 29.160 |
| capsule along the axle | 240 | 5 | 0.000 | 0.000 | 0 of 4805 | 0.000 | 1.000 | 1.001 | 4.995 | 4.995 | 4.995 |
| capsule along the axle | 240 | 15 | 0.000 | 0.000 | 0 of 1606 | 0.000 | 1.000 | 1.004 | 14.941 | 14.942 | 14.942 |
| capsule along the axle | 240 | 30 | 0.013 | 0.005 | 0 of 806 | 0.000 | 1.000 | 1.008 | 29.771 | 29.771 | 29.771 |
| sphere | 60 | 5 | 0.009 | 0.014 | 0 of 1208 | 0.000 | 1.000 | 1.007 | 4.966 | 4.966 | 4.966 |
| sphere | 60 | 15 | 0.016 | 0.016 | 0 of 413 | 0.000 | 1.000 | 1.032 | 14.531 | 14.532 | 14.532 |
| sphere | 60 | 30 | 0.095 | 0.076 | 0 of 217 | 0.015 | 1.000 | 1.085 | 27.639 | 27.585 | 27.657 |
| sphere | 120 | 5 | 0.006 | 0.012 | 0 of 2406 | 0.000 | 1.000 | 1.002 | 4.988 | 4.988 | 4.988 |
| sphere | 120 | 15 | 0.023 | 0.027 | 0 of 810 | 0.000 | 1.000 | 1.013 | 14.812 | 14.812 | 14.812 |
| sphere | 120 | 30 | 0.006 | 0.025 | 0 of 412 | 0.004 | 1.000 | 1.029 | 29.150 | 29.151 | 29.151 |
| sphere | 240 | 5 | 0.007 | 0.008 | 0 of 4806 | 0.000 | 1.000 | 1.001 | 4.994 | 4.992 | 4.992 |
| sphere | 240 | 15 | 0.004 | 0.011 | 0 of 1606 | 0.000 | 1.000 | 1.004 | 14.941 | 14.942 | 14.942 |
| sphere | 240 | 30 | 0.028 | 0.046 | 0 of 808 | 0.000 | 1.000 | 1.009 | 29.720 | 29.720 | 29.720 |

Held-speed (the merged rig, rerun on this branch; chassis point set to the speed):

| contact shape | step Hz | target speed m/s | chassis point swing mm | hub swing mm | steps with no loaded contact | largest hub offset along the road mm | spin / (nominal v/R) | spin / (road speed / R) | road speed over the window m/s | road speed, window's first 10 m | road speed, window's last 10 m |
|---|---|---|---|---|---|---|---|---|---|---|---|
| cylinder hull, 32 sides | 60 | 5 | 3.460 | 9.153 | 0 of 1203 | 0.366 | 1.005 | 1.007 | 4.988 | 4.980 | 4.980 |
| cylinder hull, 32 sides | 60 | 15 | 7.333 | 19.416 | 0 of 402 | 173.157 | 1.000 | 1.005 | 14.927 | 14.977 | 14.977 |
| cylinder hull, 32 sides | 60 | 30 | 22.204 | 32.496 | 0 of 201 | 436.905 | 0.992 | 0.998 | 29.821 | 29.974 | 29.972 |
| cylinder hull, 32 sides | 120 | 5 | 0.917 | 2.319 | 0 of 2403 | 0.214 | 1.001 | 1.003 | 4.994 | 4.990 | 4.990 |
| cylinder hull, 32 sides | 120 | 15 | 2.023 | 6.474 | 254 of 800 | 0.244 | 0.991 | 0.992 | 14.989 | 14.988 | 14.989 |
| cylinder hull, 32 sides | 120 | 30 | 0.756 | 11.790 | 100 of 401 | 39.658 | 0.993 | 0.995 | 29.927 | 29.989 | 29.989 |
| cylinder hull, 32 sides | 240 | 5 | 0.210 | 1.851 | 0 of 4802 | 0.183 | 1.002 | 1.003 | 4.998 | 4.996 | 4.996 |
| cylinder hull, 32 sides | 240 | 15 | 0.454 | 2.361 | 488 of 1600 | 0.214 | 0.997 | 0.997 | 14.997 | 14.995 | 14.995 |
| cylinder hull, 32 sides | 240 | 30 | 1.675 | 7.212 | 486 of 800 | 45.929 | 0.993 | 0.993 | 29.992 | 29.993 | 29.993 |
| capsule along the axle | 60 | 5 | 0.000 | 0.000 | 0 of 1200 | 0.000 | 1.007 | 1.007 | 5.000 | 5.000 | 5.000 |
| capsule along the axle | 60 | 15 | 0.003 | 0.003 | 0 of 400 | 0.000 | 1.034 | 1.034 | 15.000 | 15.000 | 15.000 |
| capsule along the axle | 60 | 30 | 0.067 | 0.035 | 0 of 200 | 0.000 | 1.074 | 1.074 | 30.000 | 30.000 | 30.000 |
| capsule along the axle | 120 | 5 | 0.001 | 0.001 | 0 of 2400 | 0.000 | 1.002 | 1.002 | 4.999 | 5.000 | 5.000 |
| capsule along the axle | 120 | 15 | 0.018 | 0.009 | 0 of 800 | 0.000 | 1.011 | 1.011 | 15.000 | 15.000 | 15.000 |
| capsule along the axle | 120 | 30 | 0.000 | 0.000 | 0 of 400 | 0.031 | 1.031 | 1.031 | 30.000 | 30.000 | 30.000 |
| capsule along the axle | 240 | 5 | 0.006 | 0.000 | 0 of 4799 | 0.000 | 1.001 | 1.001 | 5.002 | 5.000 | 5.000 |
| capsule along the axle | 240 | 15 | 0.000 | 0.000 | 0 of 1600 | 0.000 | 1.004 | 1.004 | 15.000 | 15.000 | 15.000 |
| capsule along the axle | 240 | 30 | 0.023 | 0.011 | 0 of 800 | 0.000 | 1.008 | 1.008 | 30.000 | 30.000 | 30.000 |
| sphere | 60 | 5 | 0.009 | 0.014 | 0 of 1200 | 0.000 | 1.007 | 1.007 | 5.000 | 5.000 | 5.000 |
| sphere | 60 | 15 | 0.009 | 0.017 | 0 of 400 | 0.000 | 1.034 | 1.034 | 15.000 | 15.000 | 15.000 |
| sphere | 60 | 30 | 0.104 | 0.062 | 0 of 200 | 0.000 | 1.086 | 1.086 | 30.000 | 30.000 | 30.000 |
| sphere | 120 | 5 | 0.006 | 0.011 | 0 of 2400 | 0.000 | 1.002 | 1.003 | 4.999 | 5.000 | 5.000 |
| sphere | 120 | 15 | 0.054 | 0.035 | 0 of 800 | 0.000 | 1.013 | 1.013 | 15.000 | 15.000 | 15.000 |
| sphere | 120 | 30 | 0.006 | 0.022 | 0 of 400 | 0.031 | 1.031 | 1.031 | 30.000 | 30.000 | 30.000 |
| sphere | 240 | 5 | 0.005 | 0.007 | 0 of 4799 | 0.000 | 1.002 | 1.001 | 5.002 | 5.000 | 5.000 |
| sphere | 240 | 15 | 0.001 | 0.006 | 0 of 1600 | 0.000 | 1.004 | 1.004 | 15.000 | 15.000 | 15.000 |
| sphere | 240 | 30 | 0.100 | 0.076 | 0 of 800 | 0.031 | 1.009 | 1.009 | 30.000 | 30.000 | 30.000 |

**Observations**
- All 27 driven windows finish; the wheel's spin reaches at least 99 % of the target in every run (spin / nominal v/R is 0.994 to 1.006 for the hull, 1.000 for the sphere and capsule).
- Steady speed is shown only where the window's first and last 10 m agree. Driven, they agree within 0.1 m/s in every run but two, both hull: 60 Hz and 30 m/s (27.925 to 28.751 m/s) and 120 Hz and 30 m/s (28.972 to 29.460). Every sphere and capsule run, and the other hull runs, are within 0.08 m/s; the road speed over those windows is steady and short of the target by 0.1 to 8 % (5 m/s 4.94 to 4.99; 15 m/s 14.48 to 14.94; 30 m/s 27.64 to 29.77), most at 60 Hz. For the two hull runs that are not steady the road speed is a mean over a window in which it changed.
- The wheel's spin leads the measured road speed (spin / road speed / R 1.001 to 1.085 driven, 1.001 to 1.086 held for the round shapes), most at 60 Hz and 30 m/s. In the held rig the chassis speed is set, so the lead is the wheel's against a given road speed; in the driven rig the road speed itself lies below the target, and the wheel is at its target with the chassis behind it (an interpretation, not tested).
- Hull, driven against held: steps with no loaded contact at 15 and 30 m/s, 120 Hz then 240 Hz, 260 and 102, 495 and 507 against 254 and 100, 488 and 486; all other hull runs 0. Chassis swing 31.5 against 22.2 mm at 60 Hz and 30 m/s, 3.84 against 2.02 mm at 120 Hz and 15 m/s; the other hull swing pairs (driven against held, mm) are 4.065 and 3.460 (60 Hz, 5 m/s), 9.809 and 7.333 (60 Hz, 15 m/s), 0.627 and 0.917, 1.422 and 0.756 (120 Hz, 5 and 30 m/s), 0.104 and 0.210, 0.576 and 0.454, 1.800 and 1.675 (240 Hz, 5, 15 and 30 m/s). Hub offset along the road: 60.9 against 0.24 mm at 120 Hz and 15 m/s, 86.8 against 173.2 at 60 Hz and 15 m/s, 51.2 against 45.9 at 240 Hz and 30 m/s, 0.06 against 0.21 at 240 Hz and 15 m/s; the offsets of the faceted wheel are irregular between the two modes and rates. Sphere and capsule: swings 0.11 mm or under in both modes, every step loaded in all 36 sphere and capsule runs, hub offset 0.031 mm or under.
- **The held-speed figures of the merged task (#24) are geometry-sensitive.** This branch's held rows differ from #24's hull rows: 22.2 against 34.6 mm swing at 60 Hz and 30 m/s, and the largest hub offset at 240 Hz and 30 m/s 45.9 against 20.1 mm (60 Hz and 15 m/s 173.2 against 170.6, other cells by tenths of a millimetre or less). Only the ground length (150 to 350 m) and the start (-145 to -345 m) changed, together. Hypothesis, not tested: the faceted wheel's behaviour at a coarse step depends on where the facets fall along the road, which the start shifts; nothing isolates the ground length from the start. Quote #24's hull figures with that in mind.
- A 60 Hz, 15 m/s sphere debug run (not kept) held the chassis point at 14.53 m/s for 25 s with the wheel at its 40.0 rad/s target and no resistance in the rig. Hypothesis, not tested (no motor torque was read): the steady slip at coarse steps is the solver's.
- #25 merged (b28f383) after astra re-review 3 and a merge of origin/pomar onto the checked set_mass_data, table byte-identical; CI green

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning: on the wheel contact rig with the spin motor (490 N m ceiling, speed v/R) and the chassis point free, the wheel reaches at least 99 % of its target spin and the chassis point settles 0.1 to 8 % short of the road speed it means (most at 60 Hz), steadily except for the hull at 30 m/s at 60 and 120 Hz; sphere and capsule swings are 0.11 mm or less with every step loaded in both modes; the faceted hull's swings (up to 9.3 mm apart at 60 Hz and 30 m/s), hub offsets and unloaded steps differ irregularly from held. Mechanisms are hypotheses, untested. → L-DSLMLRZCCNFZGPGM
- [x] backlog: read the motor's spin torque (wheel_joint_get_spin_torque) and the contact's tangent impulse in the driven rig to see whether the steady slip at coarse steps is the solver's or a resistance. → B-B66EAIHJPDJRIXTY
- [x] learning: #24's hull figures are geometry-sensitive: moving the ground length and the start together changed the held hull's swing at 60 Hz and 30 m/s from 34.6 to 22.2 mm and its largest hub offset at 240 Hz and 30 m/s from 20.1 to 45.9 mm. W's shape decision quotes #24's table, so it must be read with that (and ideally the rig repeated from several start offsets, ground length held; start offset is the untested hypothesis). → L-WFOG3RBA623MJPET, and noted on W's shape decision
- [x] backlog: repeat the held and driven hull rows over several start offsets, then ground lengths separately, before a hull figure is quoted. → B-H4VVIJKTVF6X7UUV

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 driven mode and table measured
- 2026-12-16 phase execute → finalize
