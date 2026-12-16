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
W2 next: acceleration, top speed and the traction limit (src/tests/drive_tests.goose), then W3 braking, in DESIGN's order.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- W0 (src/tests/wheel_axis_tests.goose, on Goose's pinned physics 805ad869): the solver's reading holds and Goose's `WheelJointDef` comment is wrong. With identity frames the wheel slides 0.139 m along frame x (0.0007 m along y and z) and keeps all of a spin about frame z (0 about x and y). With the box car's frames (both rotated by (0.5, 0.5, 0.5, 0.5)) the suspension is world up (y), the spin axis is world x, and a steering target of +0.3 rad is reached to 1e-8 and turns the wheel's rolling direction towards +x, a left turn. So suspension is frame A's x, spin is frame B's z and steering is about A's x, as DESIGN.md reads from the solver.

W1 (rest, ring-down, sleep, slope), box car, 9.81 m/s2, 4 sub-steps at 60 Hz:
- Settled 5 s: chassis 0.7 mm from rest height, travel within 5e-6 of the spring theory's sag (0.0621 m), wheel loads sum to the car's weight (17510.85 N, exact) when the manifold normal impulses are divided by the sub-step h (not dt), front share 0.487, tyre penetration 0.7 mm, joint separations below 1e-5.
- Ring-down from 5 cm above rest: first undershoot 5.2% of the release, minimum at 0.367 s, giving damping ratio 0.686 (asked 0.7) and body frequency 1.87 Hz (asked 2.0).
- Asleep within 3 s of rest. The joint's motor setters (set_max_spin_torque, set_spin_motor_speed) do not wake the sleeping island; the seam wakes it itself.
- Handbrake on 15 degrees: 4 mm in 5 s. Free roll on spheres matches gravity along the slope less wheel inertia within 5%; on the 32-sided tyre the car keeps 0.74 of that (8.2 m against 11.1 m in 3 s): faceted rolling loses energy, and 16 sides keep 0.62, 8 sides 0.40.
- Box3D's joint linear separation counts the travel along the suspension, so the seam measures the hub's distance off the suspension line itself.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: Box3D wheel joint axes: suspension along frame A's x, spin about frame B's z, steering about A's x, a positive steering angle turning the wheel about frame A's x (confirmed by W0 on a running world; Goose's WheelJointDef comment, which says a's z and b's x, is wrong)
- [ ] learning: suspension hertz acts on the joint's reduced mass (about the wheel mass), so body frequency needs the m_eff conversion (confirm with W1 ring-down)
- [ ] learning: wheel bodies need allow_fast_rotation, else spin clamps at 0.25 pi / dt (17.7 m/s for the 0.375 m wheel at 60 Hz)
- [ ] learning: constraint_force on a wheel joint looks stale in b3GetWheelJointForce; take wheel load from contact manifolds
- [ ] decision: tyre friction 0.78 with MIX_MULTIPLY, conditional on W3.4 and W7
- [ ] decision: wheel and chassis separated by collide_connected = false, no group filter
- [ ] backlog: slip-angle sweep for a progressive grip curve (S5a)
- [ ] backlog: tilted or three-wheel landings and rollover (S5b)
- [ ] backlog: report the b3GetWheelJointForce bug upstream

- [ ] learning: A Box3D wheel joint's linear separation includes the suspension's own travel, so it is no error measure; check the hub's distance off the joint's line instead. Wheel load is the sum of manifold normal impulses over the sub-step h, which reproduces the car's weight exactly.
- [ ] learning: A faceted wheel hull rolls with energy loss that a sphere does not: 32 sides keep 74% of a free roll's distance on a 15 degree slope, 16 sides 62%, 8 sides 40%. Which wheel shape the 4x4 uses is a rolling-resistance decision.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 DESIGN.md written: box car, scenarios W0 to W12, values from skelly's 4x4
- 2026-12-16 Lead on the design's open calls: driving values follow the owner's rule that skelly is the source (steering lock from skelly's vehicles.json, not skelly-assets' comment; ride and tyre stand-ins stay until S2's rework finds skelly's figures); gravity 9.81 m/s² for the real weight; the box car's spec is deleted after S4 and its tests rerun against the 4x4's spec.
- 2026-12-16 W0 axis probe passes: the solver's axes, not the Goose comment's
- 2026-12-16 W1 passes: the box car stands, rings down, sleeps and holds on a slope within its bounds; the faceted tyre loses a quarter of a free roll
