---
phase: finalize
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A headless test drives a box car on four wheel joints through joint frames, steering, braking, suspension travel, a grip change and a landing from a drop, each with a pass condition
  - The findings (what works, what misbehaves, which joint and solver settings matter) are recorded as learnings, and any failure that argues for cast-based wheels is stated with its test
---

# slice/wheel-joint-fixture

## Purpose
Find out early whether Box3D wheel joints, as Goose exposes them, give a car that grips, steers, brakes, rides its suspension and lands without blowing up, before the 4x4 depends on them (D-RVOUF5ERZNJVVNK6).

## Scope
In: the box car spec, the wheel seam, scenarios W0 to W12 with pass bounds, the settings that matter (DESIGN.md).
Out: the 4x4's real driveline and tyre curve (S4), Goose code before S1 merges.

## Context & constraints
Box3D wheel joint axes differ from the Goose comment (see DESIGN.md source 1). Brakes, drive, tyre friction and travel are sized from skelly's 4x4 (vehicles.json); the ride is skelly's raycast 2 Hz, 0.7.


## Next
Approved by astra (fourth review); merge after green CI, then finalize

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- W0 (src/tests/wheel_axis_tests.goose, on Goose's pinned physics 805ad869): the solver's reading holds and Goose's `WheelJointDef` comment is wrong. With identity frames the wheel slides 0.139 m along frame x (0.0007 m along y and z) and keeps all of a spin about frame z (0 about x and y). With the box car's frames (both rotated by (0.5, 0.5, 0.5, 0.5)) the suspension is world up (y), the spin axis is world x, and a steering target of +0.3 rad is reached to 1e-8 and turns the wheel's rolling direction towards +x, a left turn. So suspension is frame A's x, spin is frame B's z and steering is about A's x, as DESIGN.md reads from the solver.

W1 (rest, ring-down, sleep, slope), box car, 9.81 m/s2, 4 sub-steps at 60 Hz:
- Settled 5 s: chassis 0.7 mm from rest height, travel within 5e-6 of the spring theory's sag (0.0621 m), wheel loads sum to the car's weight (17510.85 N, exact) when the manifold normal impulses are divided by the sub-step h (not dt), front share 0.487, tyre penetration 0.7 mm, joint separations below 1e-5.
- Ring-down from 5 cm above rest: first undershoot 5.2% of the release, minimum at 0.367 s, giving damping ratio 0.686 (asked 0.7) and body frequency 1.87 Hz (asked 2.0).
- Asleep within 3 s of rest. The joint's motor setters (set_max_spin_torque, set_spin_motor_speed) do not wake the sleeping island; the seam wakes it itself.
- Handbrake on 15 degrees: 4 mm in 5 s. Free roll on spheres matches gravity along the slope less wheel inertia within 5%; on the 32-sided tyre the car keeps 0.74 of that (8.2 m against 11.1 m in 3 s): faceted rolling loses energy, and 16 sides keep 0.62, 8 sides 0.40.
- Box3D's joint linear separation counts the travel along the suspension, so the seam measures the hub's distance off the suspension line itself.

W2 (drive, spin clamp, traction), box car on spheres:
- Box3D's wheel joint applies the spin motor's warm start twice when steering is off, so an unsteered wheel at its torque limit gives double torque (W2.0, the joint's own spin speed on a static chassis, so a turned axle does not bias it: 1.979x unsteered, 1.000x steered; the earlier 0.96x was the 0.3 rad steered axle's projection onto world z). With every wheel left to the seam's default the car accelerated at 1.5x the prediction (rear 2x, front 1x). The seam enables steering on every wheel and holds the unsteered ones straight with a zero limit, which is a soft constraint: loaded, the rear wheels' steering angle stays under 0.0014 degrees at full throttle, 0.004 degrees in the half-command corner and 0.07 degrees in the limit slide (bounds 0.05, 0.05, 0.5).
- With that, a = 4T/(R M_eff) = 2.84 m/s2 holds within 3% for 9 s (26.3 m/s at the end, past the 17.7 m/s clamp), heading drift 0.02 degrees, lateral drift 0.01 m, steady squat 0.63 degrees against the springs' 0.44+-0.25.
- Wheel spin runs ahead of the road: 9.3% at 60 Hz, 1.5% at 240 Hz, at 50 rad/s; the car's force is still right. It follows the turn per step, not friction or contact stiffness.
- Traction: with 2760 N m per wheel the car gets 0.993 of mu g, pitch 2.9 degrees.
- The 32-sided wheel hull fails W2.1: at 9 s the car reaches 16.2 m/s of 25.5 predicted and drifts 7.5 degrees off line (a facet is 7 cm and passes the substep at 25 m/s). The box car's tyre is a sphere (sides 0); W10 compares the shapes.

W3 (braking), box car, rolling start:
- Locked (3000 N m): stops in 0.997 of v^2/2 mu g, heading 0.004 degrees, lateral 1 mm, dive 1.18 degrees (theory 1.0-1.3), holds still (6 mm in 2 s).
- Pedal: 5.15 m/s2 against 5.07 predicted (+1.7%), no wheel locks. Wheel spin lags the road by 14% at 60 Hz and 2.3% at 240 Hz, the mirror of W2's lead: it follows the step, so the DESIGN's 10% holds only at the finer step.
- Handbrake: 3.22 against 3.28 predicted (-1.7%), heading change 0.28 degrees.
- Patch of 0.4 (raised 2 mm so a wheel is on one surface only): 3.13 m/s2 on the patch against 0.312 g = 3.06 predicted by MIX_MULTIPLY; 5.13 m/s2 after it (pedal 5.07). Under the default rule the patch gives 4.84 m/s2, 0.49 g, against the geometric mean's 0.56 g: the multiply rule is the one that reproduces tyre times surface, so W3.4 passes and the decision stands.

W5 (steering), box car, lock from skelly's MAX_STEER_RADIANS = 0.5 on the centreline wheel (content `centre_lock_radians`, validated), Ackermann to 33.0 degrees inner at full lock:
- Standstill: the inner wheel reaches its target within 2e-5 degrees in 0.5 s; the chassis moves 1.4 mm; the centreline lock recovered from the two angles is 0.5 rad.
- Half command at 5 m/s: path curvature (heading's turn over the distance covered) 0.1079 against the bicycle's 0.1066 (+1.2%, bound 8%); side-slip 2.6 degrees; the car leans outward 1.1 degrees. Parallel steering gives 0.1149 (+7.8%) at 3.4 degrees side-slip, so the corner separates the two only by 6.6 points.
- Limit, 12 m/s and half a command, [1, 2] s: the acceleration is taken at each step from successive velocities and split at that step into along the travel, across it and along the chassis' left, then averaged. Across the travel it is 0.77 of mu g and along it -0.39 (the slide brakes the car, so the total horizontal 0.84 is no measure of cornering); the side-slip over the window averages -20 degrees and is 7.5 degrees at the end; the roll 3.8 degrees is 1.37x the quasi-static prediction from the chassis-lateral acceleration (the slide's side-slip is still changing; bound [0.6, 1.6]), largest roll 3.9 degrees, speed lost over 4.5 s 8.4 m/s. The test fails for a car that only brakes (across 0.0). The earlier 1.10 mu g was yaw rate times ground speed, which is not an acceleration in a slide.

W6 (bump), box car, from a static baseline taken in a run of its own on flat ground (not from the first half second of the obstacle run):
- 0.10 m ridge at 3 m/s: the wheel centre rises 0.103 m, the travel 0.042 m (DESIGN predicted 0.07 to 0.115; the ridge is slow to a 0.5 s body). Axle sides within 1e-5 m, no wheel-chassis contact, tub clearance 0.27 m, lean 2.7 degrees, back to static height within 1 mm 2 s after, joint separation 1.1 mm. The tyre spheres overlap the tub volume by up to 0.23 m throughout (the spheres are wider than the intended cylinders), which is what the filter is exercised by; the fender probe (a test-only box, tests/fixtures/fender_probes.json, no longer in the car's spec) is not reached at this travel (-8 mm).
- 0.20 m ridge: at 6 m/s the stop is not reached (peak travel 0.078 m under the upper limit, checked on every wheel against its own axle's limit), the car is thrown up (hub 0.35 m), lean 9.8 degrees, joint separation 12 mm, fender overlap 72 mm, no contact with the chassis. At 15 m/s the travel passes the upper limit by 18.6 mm (bound 30 mm), the fender overlap is 169 mm, no chassis contact, lean 15 degrees, and the joint is pulled 158 mm off its line at 1/60 s. The same ridge at 1/240 s with 8 sub-steps: finite, crossed, the tyre sinks 5.4 mm (the design's 50 mm), joint separation 5.2 mm.
- Crossed ground, two slabs (the front left's and, a wheelbase back, the rear right's), a walk with a light throttle (a free-rolling car stops at the 0.15 m slab, itself a finding), starting well ahead of the car. The crossing is the longest unbroken run of samples in which the front left and rear right hubs are on their slabs' footprints and up, and the front right and rear left are off them and down (0.45 s at 0.08 m, 1.37 s at 0.15 m); the load is read only inside it, after 0.1 s. The lightest wheel carries 0.10 of its static load at 0.08 m (the static theory gives 0.36) and 0.0 at 0.15 m: at 0.08 m it is much reduced, at 0.15 m it is fully unloaded. The earlier figures (0.17, 1.0 and then 0.067) rested on a front wheel that started inside a slab, a contaminated baseline, and first and last hits taken as one interval.

W7 (grip change mid-corner), box car, 6.5 m/s and half a command; the patch is now x in [-4, 8], z in [6, 20] (it was [4, 8] by a swapped centre and half-width), with entry and exit taken from the wheel centres:
- Before the patch, in a window ending before any tyre touches it (the first tyre is on it at 0.67 s, the window is 0.40 to 0.65 s), the car's acceleration across its travel, from successive velocities, is 0.64 of the bicycle's at the speed it then has (still a finding, bound [0.6, 1.1]).
- All four wheels are on the patch from 1.23 s to 2.48 s (1.25 s); on it the acceleration across the travel is 0.84 of the patch's limit (bound [0.8, 1.2]) and 0.75 of the plain ground's control in the same window (3.43 m/s2 against the limit 3.06; bound [0.5, 0.88], so ignoring the patch fails); side-slip -6.3 degrees on it, 2.7 degrees 1 s after the last tyre leaves at 3.13 s; peak yaw 1.39 of the steady rate, roll 2.2 degrees, peak angular velocity 0.76 rad/s.
- Switching the ground's friction to 0.4 at 1.0 s: the run is identical to the unswitched one through the switch's sample (same velocities and positions), differs at the next step, gives 2.25 m/s2 across the travel in the 0.1 s after against 3.41 for the unswitched control (0.66, bound [0.4, 0.85]), and settles at 0.89 of the new limit and 0.78 of the control's while the control stays above 1.1x the limit. The C pins this too (contact.c refreshes the mixed friction every step).

W8 (landing), box car, drops of 0.1, 0.5, 2.0 m x constraint 30, 60, 120 Hz x sub-steps 2, 4, 8 (27 landings):
- Every run is finite, upright, never rises past 0.21 of the fall's speed, settles within 1.2 mm of static height and 0.003 m/s in 4 s, joint separation under 0.1 mm at the end.
- 0.1 and 0.5 m: tub clearance 0.23 to 0.30 m, travel 0.12 to 0.18 m under the stop, peak joint separation 0.3 mm. 2.0 m: tub clearance 0.10 to 0.13 m, travel 2 cm under the stop at 2 and 4 sub-steps.
- Constraint hertz 30, 60 and 120 give the same results to the digit in these landings. The design's 5 cm no-sink bound holds in 24 of 27 cells and fails in the three 2.0 m runs at 8 sub-steps (one per constraint frequency: 7.9 cm, tolerated to 10 cm and labelled a finding in the test, the exception confined to those cells); 4 sub-steps sink 0.8 cm and 2 sub-steps 2.5 cm there.
- The design's structural check, 2.0 m at 1/240 s with 8 sub-steps: finite, upright, the tyre sinks 7.3 mm (the design's 50 mm applies, with no exception), settles to 1.2 mm of static: no structural failure. This one run is all the 1/240 s evidence; it does not isolate the sub-step length from the sub-step count (at the fixed count of 8 the 1/60 s step sinks 7.9 cm and the 1/240 s step 7.3 mm, and the count's own effect shows at 1/60 s only). (The earlier 16 sub-step and contact-hertz sweeps were not part of the test and are withdrawn.)

W9 (stability), box car, steps 1/15 to 1/240 x sub-steps 1, 4, 8, plus 1/1000 with 1 sub-step, the 12 s drive then a 0.3 m drop:
- All 16 cells: every sampled component finite (chassis and wheels), speed under 11.6 m/s, rotation under 1.3 rad/s, the chassis' up within 11 degrees at worst and within 1.2 degrees at the end. Travel stays within 0.1 m of its limits in every cell but one: the 1/15 s, 1 sub-step cell goes 0.105 m past the upper stop (allowed 0.115 m on that side only; its lower side is 0.07 m past the lower stop, inside the 0.1 m).
- Ride height at the first settle against the 1/240 s, 4 sub-step reference: within 0.0035 m at 1/15 s and 1/30 s with 8 sub-steps, 1/30 s with 4 and 1/120 s and finer; 17.4 mm in two cells (1/15 s with 4 sub-steps and 1/60 s with 1), bounded at 0.05 and 0.02 m; the 1 sub-step cells at 1/15 s (0.298 m, margin 0.36) and 1/30 s (0.074 m, margin 0.09) are findings with their own margins. Speed after the throttle is within 2.4% of the independent `a t` for 1/60 s and finer. The 1/15 s, 1 sub-step cell is chaotic: attaching the probes after the wheels instead of before moved its upper-travel peak by about 5 mm.
- At 1/1000 s the car at rest moves 0.0004 m/s after 2 s. The same drive twice, and with 1 and with 4 workers, agrees in the raw bit pattern of every component of every chassis and wheel transform at every step (signed zeros would differ; a test checks that the comparison sees them); tested on this drive at 1/60 s with 4 sub-steps only.

W10 (wheel shape and rolling), box car, coast at 15 m/s for 10 s, no drag:
- Sphere: loses 0.11% of its ground speed, heading turns 0.08 degrees, vertical acceleration RMS 0.011 m/s2 (after the first second), steering at a standstill within 2e-5 degrees. 32-gon: loses 74% of its ground speed, heading turns -11.5 degrees, vertical RMS 2.7, steering error 4.5 degrees at 0.5 s. 16-gon: loses 99%, heading -0.9 degrees, RMS 3.0, steering error 4.6 degrees. The design's 3% bound for a hull fails by a factor of 25.
- rolling_resistance 0.015 on the sphere gives a deceleration of 0.1478 m/s2, 1.004 of the predicted 0.015 g. On a 32-gon the same field gives 1.19 m/s2, drowned by the facets.

W11 (thin obstacles), box car, spheres of radius R; every run requires the car to reach the obstacle and press on it (a contact impulse), and the step run to climb or stand:
- A 0.05 m wall at 25 m/s (near face at 19.975 m, far face at 20.025 m), with the chassis' reach the maximum over all eight corners of the tub and of every probe as the chassis turns them, and the tyres' reach each sphere's centre plus its radius, reported separately. Continuous on: the tyres reach 5.0 mm past the near face at most and stay 45.0 mm short of the far face, the tub 0.0 mm and the probes 204 mm short of the near face; the car then rolls back to 98 mm (chassis) and 379 mm (tyres) short of the near face, at 0.03 m/s. (The earlier -0.106 was the chassis, short of the near face at the end, and was misread as past it.) Continuous off: the tyres reach 28.5 mm past the near face and stay 21.5 mm short of the far face (28.5 + 21.5 = the wall's 50.0 mm), the probes 102.5 mm past the near face (52.5 mm past the far one) and the tub 313.8 mm past the near face (263.8 mm past the far one): the tub goes through the wall, a tyre does not, and the car ends 2.4 m back at -0.77 m/s. The earlier centre-based figures (0.42 and 0.40 m short) were not body clearances.
- A 0.02 m strip at 25 m/s is crossed, pressed on, finite, upright, leaving 82.6% of the speed.
- A 0.25 m step at 8 m/s: with continuous collision the car hangs on it (the front wheels on top, the rear wheels 2.1 m short of the face, heading within 15 degrees of the approach, standing at 0.33 m/s and rolling back, pitch 5.7 degrees) with the deepest tyre 6.6 mm in; without it the car climbs it entirely with the deepest tyre 82 mm in, over the design's 50 mm bound (a finding, tolerated to 120 mm). Each wheel's footprint (inside the step laterally and past its face, before its far edge) and its axle decide the outcome (climbed: all four on top; hung: the front axle on top and the rear axle short of the face; arrested: none on top and the chassis front within 0.5 m of the face); the standing outcomes also need the heading within 15 degrees of the approach.

W12 (tilt table), box car, ground banked in 5 degree steps with friction 10 (so mixed friction cannot slide the tyres), handbrake on, 3 s each:
- Static theory atan(half_track / centre height) is 48.8 degrees. The car is stable to 40 degrees (lean 2.8 degrees, drift 0.00004 m) and over by 45: the first angle over is 0.92 of the static figure, inside the design's [0.8, 1.0]. At 30 degrees the springs lean the body 2.3 degrees into the slope, drift 0.00002 m.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning: Box3D wheel joint axes: suspension along frame A's x, spin about frame B's z, steering about A's x, a positive steering angle turning the wheel about frame A's x (confirmed by W0 on a running world; Goose's WheelJointDef comment, which says a's z and b's x, is wrong)
- [x] learning: suspension hertz acts on the joint's reduced mass (about the wheel mass), so body frequency needs the m_eff conversion (confirmed by W1: with the conversion the car stands on the spring theory's sag to 6e-6 and rings at 1.87 Hz, damping 0.69, for 2 Hz and 0.7 asked)
- [x] learning: wheel bodies need allow_fast_rotation, else spin clamps at 0.25 pi / dt (17.7 m/s for the 0.375 m wheel at 60 Hz; confirmed by W2.2: without the flag the car tops out at 16.9 m/s against the 17.67 predicted, with it the car passes 26 m/s)
- [x] learning: constraint_force on a wheel joint looks stale in b3GetWheelJointForce; take wheel load from contact manifolds (the seam does, and W1.1 sums to the car's weight exactly)
- [x] decision: tyre friction 0.78 with MIX_MULTIPLY (W3.4: 3.13 m/s2 on a 0.4 patch against 3.06 predicted, where the default rule gives 4.84; W7: on a 0.4 patch the car's acceleration across its travel is 0.84 of the patch's limit and 0.75 of the plain ground's, without spinning)
- [x] decision: a wheel and the chassis it is joined to are kept apart by the joint's own filtering (collide_connected false): in W6 the tyre spheres overlap the tub by up to 0.23 m and a fender probe by 0.17 m with no wheel-chassis contact, so the filter works for bodies directly joint-connected. It does not establish filtering for a multipart 4x4 (parts not joined to the wheel); S4 needs its own check.
- [x] backlog: slip-angle sweep for a progressive grip curve (S5a)
- [x] backlog: tilted or three-wheel landings and rollover (S5b)
- [x] backlog: report the b3GetWheelJointForce bug upstream

- [x] learning: A Box3D wheel joint's linear separation includes the suspension's own travel, so it is no error measure; check the hub's distance off the joint's line instead. Wheel load is the sum of manifold normal impulses over the sub-step h, which reproduces the car's weight exactly.
- [x] learning: A faceted wheel hull rolls with energy loss that a sphere does not: 32 sides keep 74% of a free roll's distance on a 15 degree slope, 16 sides 62%, 8 sides 40%. Which wheel shape the 4x4 uses is a rolling-resistance decision.
- [x] learning: Box3D's wheel joint warm-starts the spin impulse twice when enable_steering is off (wheel_joint.c b3WarmStartWheelJoint: initialised, overwritten in the steering branch, added again in the non-steering one), so an unsteered wheel's motor at its limit gives 1.98 times its torque and a steered one 1.000 (W2.0, measured as the joint's own spin). The seam enables steering on all wheels with a zero limit on the unsteered ones: a soft constraint under which loaded rear wheels stay within 0.07 degrees. Report upstream.
- [x] learning: a 32-sided hull tyre follows the torque worse than the sphere: at 9 s it reaches 16.2 m/s of 25.5 predicted and wanders 7.5 degrees (W2); spheres follow it to 3%. The box car's tyres are spheres.
- [x] learning: wheel spin runs ahead of the road by about 9% at 60 Hz and 50 rad/s, 1.5% at 240 Hz; the force on the car is unaffected, so only a spin-reading display notices.
- [x] backlog: report the double warm start of the wheel joint's spin impulse upstream
- [x] learning: at its friction limit the box car on joint wheels slides at -20 degrees side-slip and loses 8.4 m/s in 4.5 s from a 12 m/s half-lock turn (W5.3): the slide is a heavy brake. A driving model that wants a car to carry speed through a slide needs more than Coulomb friction (S5a's slip-angle curve).
- [x] learning: Ackermann against parallel steering moves the gentle corner's curvature only 6.6 points (+1.2% against +7.8% of the bicycle's, W5.2): choose it for the look and for the limit, not for the gentle corner.
- [x] learning: independent 2 Hz corner springs on a rigid chassis do not hold four wheels loaded on crossed ground: with two diagonal wheels lifted 0.08 m the lightest wheel carries 0.10 of its static load (the static theory gives 0.36), and none at 0.15 m (W6.3). The real 4x4's solid axles articulate to 0.4 m instead, so S2/S3 should not size the 4x4's travel from the box car's corners.
- [x] learning: a wheel joint is pulled 0.16 m off its line when a wheel is struck at 15 m/s by a 0.2 m ridge at 1/60 s with 4 sub-steps, and 5 mm at 1/240 s with 8 sub-steps (W6.2): the one run does not separate the step's length from its sub-step count, and the constraint frequency was not varied in W6.
- [x] learning: a shape's friction can be changed while a car is on it (set_friction): the next step's contacts use the new value, so the proving ground may switch materials at run time.
- [x] learning: the box car corners at 0.64 of the bicycle's acceleration at 6.5 m/s with a half command (W7's pre-patch window), and its path curvature is within 1.2% of the bicycle's at 5 m/s with the same half command (W5.2). They are the same command at two speeds and two measures; whether it understeers progressively with load is not established. A sweep of command at fixed speed would show it (S5a).
- [x] learning: a joint's constraint hertz has no effect on the box car's landings between 30 and 120 Hz (27 landings, W8). In the 2.0 m drops at 8 sub-steps the tyre sinks 7.9 cm at 1/60 s and 7 mm at 1/240 s, so at a fixed count of 8 the step matters; at a fixed step of 1/60 s, 8 sub-steps sink more than 4 (0.8 cm). That does not separate the sub-step length from the step, which change together. Keep 4 sub-steps at 60 Hz.
- [x] learning: on the one drive tested (the W9 script at 1/60 s, 4 sub-steps, box car) Box3D with 4 workers is identical to 1 worker in every component of every chassis and wheel transform at every step, and a repeat is identical; one sub-step is stable but 0.07 to 0.3 m off in ride height at 30 and 15 Hz. Claims for other configurations, worker counts and worlds are untested.
- [x] decision (provisional): the wheel is a sphere for the box car (W10): a 32-gon hull loses 74% of 15 m/s in 10 s to its facets and a 16-gon 99%, where the sphere loses 0.1%. The real vehicle's width-sensitive obstacle and contact behaviour is untested with a sphere, and a cylinder or capsule pair may be the answer for S4; the flat patch is not available from a sphere.
- [x] learning: the tyre material's rolling_resistance is a usable drag knob on a sphere: 0.015 gives 1.004 of 0.015 g, so skelly's value carries over directly.
- [x] learning: continuous collision matters for the box car at a thin wall (W11): at 25 m/s into a 0.05 m wall in 0.10 m sub-steps nothing gets past the far face with it on, and with it off the tub goes 264 mm past the far face and the probes 53 mm while the tyres stay in the wall (28.5 mm in). On a 0.25 m step at 8 m/s it keeps the deepest tyre at 6.6 mm against 82 mm inside the step without it. Keep enable_continuous on.

- [x] learning: the steering lock is skelly's MAX_STEER_RADIANS = 0.5 on the centreline wheel, stored in content and turned into the inner (33.0 degrees) and outer wheel angles by Ackermann; neither 35 degrees nor 0.5 as the inner lock.
- [x] learning: lateral acceleration in a slide comes from successive world velocities; yaw rate times speed holds only for a steady side-slip (W5.3 and W7 first used it and overstated both).

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 DESIGN.md written: box car, scenarios W0 to W12, values from skelly's 4x4
- 2026-12-16 Lead on the design's open calls: driving values follow the owner's rule that skelly is the source (steering lock from skelly's vehicles.json, not skelly-assets' comment; ride and tyre stand-ins stay until S2's rework finds skelly's figures); gravity 9.81 m/s² for the real weight; the box car's spec is deleted after S4 and its tests rerun against the 4x4's spec.
- 2026-12-16 W0 axis probe passes: the solver's axes, not the Goose comment's
- 2026-12-16 W1 passes: the box car stands, rings down, sleeps and holds on a slope within its bounds; the faceted tyre loses a quarter of a free roll
- 2026-12-16 W2 passes: the car follows its torque; the finding is the wheel joint's doubled motor without steering, so every wheel is a steering one
- 2026-12-16 W3 passes: locked, pedal, handbrake and patch braking within their bounds; the mixing decision stands on W3.4
- 2026-12-16 W5 passes with two departures from DESIGN: the limit turn's window moves to [1, 2] s and its speed-loss bound is recorded as a finding
- 2026-12-16 W6 passes with its bounds revised where the design's predictions did not hold; findings recorded
- 2026-12-16 W7 passes: a patch takes the car wide by its limit with no spin; the material switch takes hold; the approach corner is a finding
- 2026-12-16 W8 passes at the default sub-steps; the 2 m drops at 8 sub-steps sink the tyre past 5 cm at 1/60 s, recorded as a finding
- 2026-12-16 W9 passes; 1 sub-step at 15 and 30 Hz is a finding; worker determinism holds
- 2026-12-16 W10 passes for the sphere; both hulls recorded as a finding; rolling_resistance means a share of weight
- 2026-12-16 W11 passes; with the chassis' and tyres' reach measured separately the wall control shows the tub and probes through the wall with continuous off, not the tyres
- 2026-12-16 W12 passes; W0 to W12 all implemented

- 2026-12-16 review fixes (astra FIX): W7 patch geometry, W6 baselines and slabs, lock from skelly's centreline 0.5 rad, accelerations from velocities, whole-state finiteness and uprightness, required approach and contact in W6 to W11, W8's full matrix and structural check, W9 against a t and by component, W2.0 on joint spin, a loaded rear-steering bound
- 2026-12-16 re-review fixes (astra FIX): per-step accelerations split on the instantaneous axes with W5.3 asserting the lateral part, W7's pre-patch window before first contact and the patch and switch asserted against their controls, W9 by raw bits, W6.2 per wheel and W6.3 a verified diagonal crossing, W11 with the real extents and wheel-position outcomes, the 50 mm sink at the fine steps, the fender probes moved out of the car's spec into the tests, Evidence and Harvest brought to agree
- 2026-12-16 third review fixes (astra FIX): W11's chassis reach over every transformed corner of the tub and probes and the tyres' reach reported apart, step outcomes from wheel footprints, axles and heading, W9's 1/15 s cell allowed 0.115 m past its upper stop only, STATE reconciled
- 2026-12-16 fourth review nits: W8 comparison at fixed count, wall figures that add up, CCD-off crossing and tyre clearance asserted apart
- 2026-12-16 harvested into L-7GPZS5R3EZML2HV3, L-4PMAVJAW3V3UP36J, L-ZKHGBSKAS25GP6BY, L-FPJ7IBNPAAUNB2AN, D-D6H3QNYNRVQ63EBN, D-L4XFPUD4MV7OZTA5, D-LSGJGT7RDXZBPSIH and three backlog items; removing the box car moved to S4 in the milestone plan, since it is W's only regression guard until its scenarios run on the 4x4
- 2026-12-16 phase execute → finalize
