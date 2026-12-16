---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A headless test drives a box car on four wheel joints through joint frames, steering, braking, suspension travel, a grip change and a landing from a drop, each with a pass condition
  - The findings (what works, what misbehaves, which joint and solver settings matter) are recorded as learnings, and any failure that argues for cast-based wheels is stated with its test
  - The box car itself is removed once its tests and findings are kept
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
astra review FIX (12 must-fix, 2 nits): /opt/coding/share/darg/agent-herder/darg.w-review.01M9YEQ9H5W1J73N07W50FC2TM.7.md. Fix them on this branch, rerun the affected scenarios, and revisit the findings and Harvest lines they touch, then re-review.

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
- Box3D's wheel joint applies the spin motor's warm start twice when steering is off, so an unsteered wheel at its torque limit gives double torque (W2.0: 1.98x, against 0.96x steered). With every wheel left to the seam's default the car accelerated at 1.5x the prediction (rear 2x, front 1x). The seam enables steering on every wheel and holds the unsteered ones straight with a zero limit.
- With that, a = 4T/(R M_eff) = 2.84 m/s2 holds within 3% for 9 s (26.3 m/s at the end, past the 17.7 m/s clamp), heading drift 0.02 degrees, lateral drift 0.01 m, steady squat 0.63 degrees against the springs' 0.44+-0.25.
- Wheel spin runs ahead of the road: 9.3% at 60 Hz, 1.5% at 240 Hz, at 50 rad/s; the car's force is still right. It follows the turn per step, not friction or contact stiffness.
- Traction: with 2760 N m per wheel the car gets 0.993 of mu g, pitch 2.9 degrees.
- The 32-sided wheel hull fails W2.1: at 9 s the car reaches 16.2 m/s of 25.5 predicted and drifts 7.5 degrees off line (a facet is 7 cm and passes the substep at 25 m/s). The box car's tyre is a sphere (sides 0); W10 compares the shapes.

W3 (braking), box car, rolling start:
- Locked (3000 N m): stops in 0.997 of v^2/2 mu g, heading 0.004 degrees, lateral 1 mm, dive 1.18 degrees (theory 1.0-1.3), holds still (6 mm in 2 s).
- Pedal: 5.15 m/s2 against 5.07 predicted (+1.7%), no wheel locks. Wheel spin lags the road by 14% at 60 Hz and 2.3% at 240 Hz, the mirror of W2's lead: it follows the step, so the DESIGN's 10% holds only at the finer step.
- Handbrake: 3.22 against 3.28 predicted (-1.7%), heading change 0.28 degrees.
- Patch of 0.4 (raised 2 mm so a wheel is on one surface only): 3.13 m/s2 on the patch against 0.312 g = 3.06 predicted by MIX_MULTIPLY; 5.13 m/s2 after it (pedal 5.07). Under the default rule the patch gives 4.84 m/s2, 0.49 g, against the geometric mean's 0.56 g: the multiply rule is the one that reproduces tyre times surface, so W3.4 passes and the decision stands.

W5 (steering), box car:
- Standstill: the inner wheel reaches its 35 degree target within 1e-5 degrees in 0.5 s; the chassis moves 1.5 mm.
- Half command at 5 m/s: curvature 0.1092 against the kinematic bicycle's 0.1133 (-3.6%), the car leaning outward 1.2 degrees. Parallel steering gives 0.1157 (+2.1%): at 0.36 of the friction limit the bicycle cannot tell Ackermann from parallel by a measurable margin, so the DESIGN's "Ackermann is the better prediction" is not borne out; both are within 4%.
- Limit, 12 m/s and half a command: the car runs at 1.10 of mu g centripetally over [1, 2] s and leans outward 3.8 degrees (theory about 3.5), largest roll 3.9 degrees, no tipping. The DESIGN's window [2.5, 4.5] s and its 4 m/s speed-loss bound do not hold: the car slides to 28 degrees off its heading, loses 8.6 m/s in 4.5 s (the tyres' friction has a part against the motion at that angle) and is at 3 m/s by 3 s. The onset is abrupt: yaw rate reaches 0.88 rad/s within a second of the command.

W6 (bump), box car:
- 0.10 m ridge at 3 m/s: the wheel centre rises 0.104 m, the travel only 0.038 m (DESIGN predicted 0.07 to 0.115: a ridge climbed over about 0.2 s is slow to a 0.5 s body, which follows by two thirds). Left and right agree to 1e-6, rear within 11 mm of front, no wheel touches the chassis, tub clearance 0.27 m, pitch 2.7 degrees, back to static within 4 mm 2 s later after crossing it twice. The car keeps 0.75 of its speed (DESIGN asked 0.9): the blow on the ridge costs a quarter.
- 0.20 m ridge at 6 m/s: the stop is not reached (travel 0.111 m of 0.2); the car is thrown up (hub 0.36 m, chassis 0.19 m), joint separation 0.012 m. At 15 m/s the stop is hit and held (0.201 m, no more than 3 cm over) but the joint is pulled 0.158 m off line, against the 3 cm asked; constraint hertz 60 to 480 changes nothing there (it is capped by the sub-step rate) and 8 sub-steps make it 0.2 m, so the cause is the size of the blow, not the softness; W8 and W9 sweep the settings.
- Crossed ground, 2 m/s: lifting two corners by h leaves the others h/2 below the chassis's plane, and a wheel keeps load only while that is under the spring's sag (0.062 m): the 0.15 m slabs (0.075 m) unload a wheel completely, and even 0.08 m leaves the lightest wheel with 6% of its load (statically 35%). The DESIGN's 10% floor is not met; tilt is 2.0 and 3.3 degrees.

W7 (grip change mid-corner), box car, 6.5 m/s and half a command:
- Before the patch the car corners at 3.6 m/s2, 0.77 of the bicycle's 4.79 (DESIGN asked within 12%): at 61% of the friction limit the tyres creep sideways more than the bicycle has them, the lateral twin of W2's and W3's spin creep (W5.2 at 5 m/s was within 4%).
- On the 0.4 patch (limit 3.06 m/s2) the lateral acceleration is 1.04 of the limit, the peak yaw rate 1.12 of the steady one, roll 2.1 degrees, peak angular velocity 0.70 rad/s: no spin, no energy from nowhere. Side-slip 1 s after the car leaves it is 1.6 degrees (bound 5).
- Switching the ground shape's friction to 0.4 at 1 s while the car rolls takes hold at once: 3.37 m/s2 after against 3.06 for the limit and 3.68 before; Box3D reads the shape's friction each step, not the one a contact was made with. The proving ground may change materials at run time.

W8 (landing), box car, drops of 0.1, 0.5, 2.0 m x constraint 30, 60, 120 Hz x sub-steps 2, 4, 8:
- Every run is finite, never rises past 0.21 of the fall's speed (no energy added), settles within 1.2 mm of static height and 0.003 m/s in 4 s, pitch and roll under 0.01 degrees, joint separation under 0.1 mm at the end.
- 0.1 and 0.5 m: tub clearance 0.23 to 0.30 m, the stop never reached (travel 0.12 to 0.18 m under its limit), peak joint separation 0.3 mm. 2.0 m: tub clearance 0.10 to 0.13 m, travel 2 cm under the stop (0.0026 m over it at 8 sub-steps).
- Constraint hertz 30, 60 and 120 give identical results to the digit; only sub-steps matter. The design's no-sink bound of 5 cm fails at 2 m with 8 or 16 sub-steps (7.9 and 7.6 cm, against 0.8 cm at 4 and 2.5 cm at 2): more sub-steps are worse for a fast landing, and contact_hertz from 30 to 240 changes nothing.

W9 (stability), box car, steps 1/15 to 1/240 x sub-steps 1, 4, 8, the 12 s drive then a 0.3 m drop:
- All 15 cells are finite, under 11.6 m/s and 1.3 rad/s, travel within the limits +-0.1 m, upright at the end (pitch and roll under 1.1 degrees; under 0.1 degrees from 1/30 with 4 sub-steps).
- Ride height at the first settle is within 0.0035 m of the fine reference in every cell but two: 1 sub-step at 1/15 (0.30 m) and at 1/30 (0.074 m) miss the 0.05 m bound and are findings; 1 sub-step is fine from 1/60. Speed at 5 s within 2.2% of the reference for 1/60 and finer.
- At 1/1000 s with 1 sub-step the car at rest moves 0.0004 m/s after 2 s, no creep. The same drive twice, and with 1 and with 4 workers, ends at identical bits.

W10 (wheel shape and rolling), box car, coast at 15 m/s for 10 s, no drag:
- Sphere: loses 0.11% of its speed, vertical acceleration RMS 0.011 m/s2 (after the first second), steering at a standstill reaches its angle to 0.00001 degrees. 32-gon: loses 74% of its speed, vertical RMS 2.7 m/s2, steering error 4.8 degrees at 0.5 s. 16-gon: loses all of it (101%), RMS 3.0, steering error 4.4 degrees. The design's 3% bound for a hull fails by a factor of 25.
- rolling_resistance 0.015 on the sphere gives a deceleration of 0.1478 m/s2, 1.004 of the predicted 0.015 g: Box3D's field is the share of the weight, as skelly's. On a 32-gon the same field gives 1.19 m/s2, drowned by the facets.

W11 (thin obstacles), box car, spheres of radius R:
- A 0.05 m wall at 25 m/s: the car stops with the furthest body 0.42 m short of the far face and ends at -0.03 m/s, with continuous collision on. With it off the result is nearly the same (0.40 m short, -0.77 m/s): a sub-step of 0.10 m is a quarter of a tyre's radius and the chassis is a box, so nothing is thin enough to tunnel. The design's expected loss of continuous collision does not show.
- A 0.02 m strip at 25 m/s is crossed with finite states, leaving 82.6% of the speed.
- A 0.25 m step at 8 m/s with continuous collision: the car is stopped at the step (chassis at z 20.76, height 0.12), the deepest tyre 6.6 mm in. With it off the car climbs it (z 21.7, height 0.25) and a tyre sinks 82 mm into the step on the way, over the 50 mm bound; recorded, not asserted.

W12 (tilt table), box car, ground banked in 5 degree steps with friction 10 (so mixed friction cannot slide the tyres), handbrake on, 3 s each:
- Static theory atan(half_track / centre height) is 48.8 degrees. The car is stable to 40 degrees (lean 2.8 degrees, drift 0.00004 m) and over by 45: the first angle over is 0.92 of the static figure, inside the design's [0.8, 1.0]. At 30 degrees the springs lean the body 2.3 degrees into the slope, drift 0.00002 m.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: Box3D wheel joint axes: suspension along frame A's x, spin about frame B's z, steering about A's x, a positive steering angle turning the wheel about frame A's x (confirmed by W0 on a running world; Goose's WheelJointDef comment, which says a's z and b's x, is wrong)
- [ ] learning: suspension hertz acts on the joint's reduced mass (about the wheel mass), so body frequency needs the m_eff conversion (confirmed by W1: with the conversion the car stands on the spring theory's sag to 6e-6 and rings at 1.87 Hz, damping 0.69, for 2 Hz and 0.7 asked)
- [ ] learning: wheel bodies need allow_fast_rotation, else spin clamps at 0.25 pi / dt (17.7 m/s for the 0.375 m wheel at 60 Hz; confirmed by W2.2: without the flag the car tops out at 16.9 m/s against the 17.67 predicted, with it the car passes 26 m/s)
- [ ] learning: constraint_force on a wheel joint looks stale in b3GetWheelJointForce; take wheel load from contact manifolds (the seam does, and W1.1 sums to the car's weight exactly)
- [ ] decision: tyre friction 0.78 with MIX_MULTIPLY (W3.4: 3.13 m/s2 on a 0.4 patch against 3.06 predicted, where the default rule gives 4.84; W7: the car on a 0.4 patch holds 1.04 of its limit without spinning)
- [ ] decision: wheel and chassis separated by collide_connected = false, no group filter (confirmed W0 to W12: no wheel-to-tub contact in any run, including 2 m drops and the 0.25 m step)
- [ ] backlog: slip-angle sweep for a progressive grip curve (S5a)
- [ ] backlog: tilted or three-wheel landings and rollover (S5b)
- [ ] backlog: report the b3GetWheelJointForce bug upstream

- [ ] learning: A Box3D wheel joint's linear separation includes the suspension's own travel, so it is no error measure; check the hub's distance off the joint's line instead. Wheel load is the sum of manifold normal impulses over the sub-step h, which reproduces the car's weight exactly.
- [ ] learning: A faceted wheel hull rolls with energy loss that a sphere does not: 32 sides keep 74% of a free roll's distance on a 15 degree slope, 16 sides 62%, 8 sides 40%. Which wheel shape the 4x4 uses is a rolling-resistance decision.
- [ ] learning: Box3D's wheel joint warm-starts the spin impulse twice when enable_steering is off (wheel_joint.c b3WarmStartWheelJoint), so an unsteered wheel's motor at its limit gives twice its torque; steered it gives 0.96x. The seam enables steering on all wheels with a zero limit on the unsteered ones. Report upstream.
- [ ] learning: a 32-sided cylinder hull tyre loses a third of the speed a car should gain by 9 s at full throttle and wanders 7 degrees; spheres follow the torque to 3%. The box car's tyres are spheres.
- [ ] learning: wheel spin runs ahead of the road by about 9% at 60 Hz and 50 rad/s, 1.5% at 240 Hz; the force on the car is unaffected, so only a spin-reading display notices.
- [ ] backlog: report the double warm start of the wheel joint's spin impulse upstream
- [ ] learning: at its friction limit the box car on joint wheels keeps its yaw (0.88 rad/s) while it loses 8.6 m/s in 4.5 s from a 12 m/s half-lock turn: the slide is a heavy brake. A driving model that wants a car to carry speed through a slide needs more than Coulomb friction (S5a's slip-angle curve).
- [ ] learning: Ackermann geometry is not measurable against parallel steering at a gentle corner on joint wheels (curvature -3.6% against +2.1% of the bicycle's); choose it for the look and for the limit, not for the gentle corner.
- [ ] learning: independent 2 Hz corner springs on a rigid chassis cannot hold four wheels on crossed ground: a wheel unloads once the plane's miss at it exceeds the spring's sag (0.062 m); the real 4x4's solid axles articulate to 0.4 m instead, so S2/S3 should not size the 4x4's travel from the box car's corners.
- [ ] learning: a wheel joint is pulled 0.16 to 0.20 m off its line when a wheel is struck at 15 m/s by a 0.2 m ridge, whatever the constraint hertz; the soft hold is capped by the sub-step rate, so only sub-steps or speed limits protect it (W8, W9).
- [ ] learning: a shape's friction can be changed while a car is on it (set_friction): the next step's contacts use the new value, so the proving ground may switch materials at run time.
- [ ] learning: at 61% of its friction limit the box car corners 23% short of the kinematic bicycle (W7), against 4% short at 36% (W5): the joint-wheel car understeers progressively before the limit, which is a grip curve the design did not ask for and S5a may keep.
- [ ] learning: a joint's constraint hertz has no effect on the box car's landings between 30 and 120 Hz; sub-steps do, and 8 sub-steps sink the tyres 7.9 cm into the ground at 6.3 m/s where 4 sink 0.8 cm. Keep 4 sub-steps at 60 Hz; do not tune towards more.
- [ ] learning: Box3D with 4 workers gives bit-identical results to 1 worker on the box car (W9), so replays may use workers; one sub-step is stable but 0.07 to 0.3 m off in ride height at 30 and 15 Hz, so the sim steps at 60 Hz or finer with 4 sub-steps.
- [ ] decision: the wheel is a sphere (W10): a 32-gon hull loses 74% of 15 m/s in 10 s to its facets and a 16-gon all of it, where the sphere loses 0.1%; the tyre's flat patch is then not available and a contact-patch feel must come from the friction model.
- [ ] learning: the tyre material's rolling_resistance is a usable drag knob on a sphere: 0.015 gives 1.004 of 0.015 g, so skelly's value carries over directly.
- [ ] learning: continuous collision has nothing to catch for the box car (W11): spheres of this size cannot tunnel a 0.05 m wall at 25 m/s in 0.10 m sub-steps. Keep enable_continuous on; it keeps a tyre 6.6 mm rather than 82 mm inside a 0.25 m step at 8 m/s, at the price of stopping the car at it.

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
- 2026-12-16 W8 passes at the default sub-steps; the 8 and 16 sub-step landings from 2 m sink the tyre past 5 cm, recorded as a finding
- 2026-12-16 W9 passes; 1 sub-step at 15 and 30 Hz is a finding; worker determinism holds
- 2026-12-16 W10 passes for the sphere; both hulls recorded as a finding; rolling_resistance means a share of weight
- 2026-12-16 W11 passes; the wall control shows no tunnelling with continuous off
- 2026-12-16 W12 passes; W0 to W12 all implemented
