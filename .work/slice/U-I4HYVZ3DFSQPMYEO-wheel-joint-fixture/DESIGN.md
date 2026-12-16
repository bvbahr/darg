# Design

Research only, no Goose code. Sources read: Goose `docs/stdlib.md` (`## physics`), the physics package `goose_physics` at
the blessed commit `805ad8698593e2f7fb05d7b3f62d8cf75b6e435f` and the Box3D it pins (`f555ee42084e0b43cbffa863f40bff8117c08896`:
`src/wheel_joint.c`, `include/box3d/types.h`, `samples/sample_joint.cpp` class `Driving`), cloned to
`/scratch/agent2/darg/w-research/goose_physics/` (never into the repo). Car figures come from the S2 design
(`.work/slice/U-5JUORIEVP4L6RN6Z-4x4-assembly-import/DESIGN.md`). Frame throughout: glTF, +z forward, +y up, +x the car's left.
`g` is the world's gravity (Goose default 10 m/s2); every prediction below is stated in `g` and recomputed from the car
spec and world, never hard-coded.

## Problem
D-RVOUF5ERZNJVVNK6 starts the vehicles from Box3D wheel joints and switches only on a failed test. Nothing shows a
wheel-joint car driven through Goose yet, and the S4 4x4 needs to know before it is built: do the joint frames, the spring,
the motor and steering behave as the solver code says, what do the spring and damper numbers mean, how much of the
"grip" is real Coulomb friction, and does it survive large steps and hard landings. The fixture is a diagnostic, so it
must make every claim measurable and put every pass bound next to its reason.

## What the sources say, which shapes the whole design
These are read from the solver code, not assumed; W0 and W1 check each against a running world.

1. **Axes.** Box3D's solver (`b3PrepareWheelJoint`, `b3SolveWheelJoint`) slides the wheel along the x axis of frame A
   (`matrixA.cx`), spins it about the z axis of frame B (`matrixB.cz`), and steers as a rotation about frame A's x axis
   (`steeringAngle = atan2(-zB.yA, zB.zA)`; zero when B's z equals A's z). Box3D's own `docs/simulation.md` and the
   `Driving` sample agree. Goose's `WheelJointDef` comment says the reverse ("suspension along frame a's z axis, spinning
   about frame b's x axis"), and `b3GetWheelJointForce` (what `constraint_force` returns) is written for the old
   convention and adds `lowerSuspensionLimit` (a position) where it means `lowerSuspensionImpulse`. Both are stale; the
   solver is the authority and W0 proves it. `constraint_force` on a wheel joint is not used for measurement.
2. **The spring is a soft constraint on the joint's reduced mass, not a spring on the car.** The suspension impulse is
   scaled by `suspensionMass = 1 / (invMassA + invMassB + rA x n . IA^-1 . rA x n + rB x n . IB^-1 . rB x n)` with `n` the
   suspension axis. With a chassis of 1,679 kg and a wheel of 26.6 kg this is about 25 kg, almost the wheel mass. So the
   real stiffness is `k = m_eff (2 pi f_joint)^2`, and the damping ratio the car feels is
   `zeta_body = zeta_joint * sqrt(m_eff / m_sprung)`, about a quarter of the joint's. Setting `suspension_hertz = 2` would
   give a 40 Hz car, not a 2 Hz one. Spring and damper are therefore derived from the wanted body frequency and body
   damping ratio and the corner's sprung mass, and W1 checks the derivation by measuring the ring-down.
   `suspension_hertz = 0` makes the soft constraint all zero, which is no spring at all, not an infinitely soft one.
3. **The spring rest point is translation 0 and carries no preload.** The spring pulls the wheel to the anchor of frame A;
   under load the wheel sits `s = m_sprung g / k` above it (suspension axis up, positive translation is the wheel
   moving up into the car). The anchor of frame A is therefore at the spring-free hub position, `s` below where the hub
   rests, and the limits are `[s - droop, s + bump]`.
4. **Wheel bodies clamp their spin unless told not to.** `solver.c` limits angular speed to `0.25 pi / dt` (47 rad/s at
   60 Hz, which is 17.7 m/s for a 0.375 m wheel, 8.8 m/s at 30 Hz) for any body without `allow_fast_rotation`. Wheels must
   set it (Goose's `BodyDef` comment says "for wheels"). W2 runs past that speed to prove it.
5. **Motor torque is a real N m** (`maxImpulse = h * maxSpinTorque`, `h` the sub-step), measured relative to the chassis
   spin, about axis B z. A motor with speed 0 and a torque limit is a brake that also holds a stopped car; a motor with
   a high speed target and a torque limit is a constant-torque drive. Separate motors per wheel with equal torque behave as
   an open differential, which is what cornering needs (pinned speeds would fight in a turn).
6. **Chassis-wheel collision.** A joint's `collide_connected` defaults to false, which already stops each wheel colliding
   with its chassis, so no group filter is needed. W6 proves it with fender shapes the wheel must pass through.
7. **Friction mixing.** The default rule is the geometric mean, so a tyre of 1.0 on a surface of 0.3 grips at 0.55, not 0.3.
   `MIX_MULTIPLY` with tyre friction 1.0 would make the surface friction the effective one (the box car's tyre is 0.78, so the effective figure is 0.78 times the surface), which is what a grip patch in the
   proving ground wants. The decision is conditional on W4 and W7 showing it.
8. The wrapper has no joint translation getter, so the fixture computes travel from the two body transforms and the
   joint's local frames. Load per wheel comes from the wheel body's contact manifolds (`normal_impulse` over the step).

## The box car
A box car the size and weight class of the real 4x4 (S2 figures), kept as plain data in one removable file so the tests,
not the car, are what is kept: every expected value below is computed from the spec, so the same tests run on the 4x4's
spec in S4.

| item | value | reason |
|---|---|---|
| chassis mass | 1678.6 kg | S2's chassis with the spare kept as rigid kit; whole car 1785.0 kg |
| chassis centre (local, origin on the ground between the axles) | (0, 0.65, 0.034) | S2 aggregate with x zeroed: front share 48.7 % |
| chassis inertia about the centre | diag(Ixx 2994, Iyy 3101, Izz 581) kg m2 (x pitch, y yaw, z roll) | S2's box-method figures; a uniform 1.7 x 1.2 x 4.6 m cuboid gives 3160 / 3300 / 605, so the shape and the numbers agree to 6 % |
| wheel mass, inertia | 26.6 kg; axle (x) 2.0, the other two 1.0 kg m2 | S2: 1.96 to 2.19 spin inertia; a solid cylinder r 0.375, width 0.1875 gives 1.87 and 1.01 |
| wheel radius, width | 0.375 m, 0.1875 m | S2's derived tyre box |
| hubs (x, z) | FL (+0.743, +1.34), FR (-0.743, +1.34), RL (+0.743, -1.2), RR (-0.743, -1.2) | wheelbase L = 2.54, track t = 1.486 |
| hub height at rest | 0.375 | the chassis origin sits on the ground at rest; S2's 7 mm sag is a 4x4 import detail |
| gravity | world default | |

Mass and inertia are set explicitly with `set_mass_data` and the shapes carry `update_body_mass: false`, so the solver
sees exactly the S2 numbers; summing shape densities would not (the box car's shapes are not the 4x4's boxes).

**Chassis shapes** (one body, all in the chassis frame): a tub, box half extents (0.60, 0.30, 2.2) at (0, 0.62, -0.2), which
clears the tyres by 5 cm on each side and sits 0.32 m above the ground (S2's real clearance is 0.185 m); and four fender
probes, boxes (0.12, 0.04, 0.45) at (+-0.74, 0.84, hub z), 5.7 cm above a resting tyre top. At 10 cm of bump travel a tyre
reaches into a fender, so a wheel that collides with its chassis shows at once. Friction 0.5 on the chassis shapes.

**Wheel body and shape.** Identity rotation at spawn (so the wheel frame equals the chassis frame), `allow_fast_rotation`,
mass data as above, friction 0.78, restitution 0, rolling resistance 0 (W10 sets it to skelly's 0.015). Primary shape: a 32-sided cylinder hull
(`create_cylinder_hull(0.1875, 0.375, -0.09375, 32)`, which stands along y, turned to x with the hull transform;
32 is Box3D's maximum). The comparison shape (W10): a sphere of radius 0.375, which is what Box3D's own sample uses.

**Joint frames, all four wheels, in the chassis and wheel body frames.** Both frames carry the same rotation
`q = (x 0.5, y 0.5, z 0.5, w 0.5)`, a 120 degree turn about (1,1,1), which takes local x to world y, y to z and z to x.
So frame A's x (suspension) is chassis up, A's z is the axle direction chassis +x, A's y is forward; frame B's z (spin
axis) is the wheel body's x, which is the axle. Frame A's position is (hub x, 0.375 - s, hub z); frame B's position is the
origin of the wheel body. The same `q` is correct on the left and the right, because the axle is the x axis on both.
Spin sign: a positive spin speed turns the wheel about +x, which rolls the car forward (+z) on both sides
(`v = omega r`, checked by W2). Steering sign: a positive target steering angle turns about chassis up, which
is a left turn (W5 checks it). `collide_connected` stays false; constraint hertz and damping ratio start at Box3D's
60 Hz and 2 and are swept in W8.

**Suspension.** The ride is skelly's raycast model's: body frequency 2 Hz, damping ratio 0.7 (`RAYCAST_TUNING.suspensionHz`,
`dampingRatio`). The travel is the 4x4's `suspension.articulationMetres` = 0.4, taken as 0.2 m of droop and 0.2 m of bump from
static. The export has no spring rate (the spring parts carry no values), so the frequency is a stand-in. Per corner the
fixture computes: `omega_b = 2 pi 2 = 12.57 rad/s`; sprung mass `m_s` = front 407.9, rear 431.4 kg (the axle load less
two wheels, halved); `k = m_s omega_b^2` = 64.4 and 68.1 kN/m; static sag `s = g / omega_b^2 = 0.063 m` (the same at both
axles); `m_eff` from the reduced-mass formula in source 2 at the rest pose (25.2 kg at both axles, the chassis terms are
under 5 %); `suspension_hertz = sqrt(k / m_eff) / 2 pi` = 8.05 Hz front, 8.27 Hz rear; `suspension_damping_ratio =
zeta_body sqrt(m_s / m_eff)` = 2.82 front, 2.89 rear. Limits `[s - 0.2, s + 0.2] = [-0.137, +0.263]`.
These numbers are what the formulas give for the spec; the fixture computes them, they are not typed in.

**Steering.** Front joints only: `enable_steering`, `steering_hertz` 10, damping ratio 1.0, `max_steering_torque` 1500 N m
(the scrub of a flat 0.1875 m tyre at 4.3 kN is order 200 N m, so 1500 never limits; W5 measures the lag), steering limits
+-40 degrees. A steer command `s` in [-1, 1] maps through Ackermann: the car's equivalent bicycle angle is
`tan(delta_c) = s tan(delta_c,max)` with `tan(delta_c,max) = L / R_lock`, `R_lock = L cot(35 degrees) + t/2 = 4.37 m` (35 degrees
inner lock is upstream's figure, S2 gap table; skelly's spike uses 0.5 rad, 28.6 degrees, a smaller lock, flagged as an owner decision), then the inner wheel gets `atan(L / (L / tan(delta_c) - t/2))` and the outer
`atan(L / (L / tan(delta_c) + t/2))`; the left wheel is the inner one for a left turn. At s = 0.5: 17.6 and 15.0 degrees.

**Drive and brake**, from the 4x4's parts (see "Values taken from skelly"). All four wheels driven, front and rear split 0.5 / 0.5.
Drive: the engine's peak torque 400 N m through third gear, high range, and the final drive: ratio 1.4 x 3.5 = 4.9, so
`400 x 4.9 / 4 = 490 N m` per wheel at full throttle (no driveline loss, no torque curve, no gear change: constant torque
is what a joint motor takes, and the curve and shifting are S4's). That is `a = 2.84 m/s2` (W2). Spin target `+-40 m/s / r`, so
the motor always saturates on torque. The traction-limit run uses first gear in low range, `2.9 x 2.7213 x 3.5 = 27.6`, 2760 N m
per wheel, far above what a tyre holds. Brake: pedal torque 900 N m per front wheel (1800 per axle shared by its two wheels) and 850 per
rear wheel (1700 per axle), the handbrake 1700 per rear wheel (3400 per axle); the brake is a motor at speed 0 with that torque
limit. The pedal's total is 3.5 kN m, 5.1 m/s2, below the limit of the tyres (the rear does not lock at that
deceleration: its tyre holds 1.0 kN m against 0.85), so the pedal brakes by torque and not by friction; the friction limit
is probed with a test-only override of 3000 N m per wheel (named so wherever it is used). The brake command wins over the
throttle, and with neither the motor is enabled with torque 0 (free wheel, no state change needed to resume).

**World.** `friction_mixing = MIX_MULTIPLY`, tyre friction 0.78 (skelly's `wheel_205r16`: lateral 0.75, longitudinal 0.80; Box3D
has one isotropic figure, so the mean, and the difference is a W5 and W3 finding), ground friction 1.0 (so `mu_eff = 0.78` unless a
test says so, `a_max = 7.8 m/s2`), restitution 0, `enable_sleep` off for the car except in W1, workers 1, step `dt = 1/60`,
4 sub-steps (the values the physics docs call usual; S1 may fix its own, see below).

## Values taken from skelly (`origin/main`, read-only)
Taken as they are, from `packages/mods/skelly.ground-vehicles/vehicles.json` (the `classic_4x4_*` and `wheel_205r16` items):
engine torque curve peak 400 N m at 3000 rpm (idle 700, redline 5200, curve 280, 360, 400, 370, 290 N m), gearbox ratios
2.9 1.9 1.4 1.0 0.8, transfer case low range 2.7213 and split 0.5 / 0.5, final drive 3.5 at both axles, brakes 1800 N m front and
1700 N m rear per axle (handbrake 3400 rear), solid-axle `articulationMetres` 0.4 and `springTrackMetres` 1, anti-roll 20 kN/m
with 1 kN s/m damping per axle, tyre friction 0.75 lateral and 0.80 longitudinal with peak slip 0.18 and 0.14 and relaxation
length 0.35 m. From `packages/deadvox/src/debug/driveSpike/raycastModel.ts`: the 2 Hz and 0.7 ride and the rolling resistance
0.015 of the weight (`driveline.ts`), used in W10. From the spike's tests: crossed ground (W6.3), a tilt table (W12), a stop with the
pedal down (W3), and probes at a thin wall and a step at speed with and without swept collision (W11), all rebuilt on
Box3D. From `jointedModel.ts`: the wheel is a cylinder body on a joint with a motor whose target 0 is the brake, its contact
with its hull switched off by the joint, and continuous collision on the wheel body; the same here.

Not transferable, and each is a risk below: skelly's tyre is a slip-curve model (`peakSlip`, `relaxationMetres`) where Box3D
friction is Coulomb; the 4x4's axle is solid (a beam turning about a pivot, springs 1 m apart) where wheel joints are
independent with the spring at the wheel, which roughly doubles the roll stiffness; the anti-roll bar has no wheel-joint
equivalent; and the spike's own note that light wheels on a heavy hull gain energy at Rapier's default solver iterations
is the reason W8 asserts that a landing adds no energy.

## The wheel seam (D-RVOUF5ERZNJVVNK6)
The wheel model is one module with a small surface, so a cast-based replacement swaps the module, not the vehicle:

- `build(world, chassis, spec) -> Wheel` creates the wheel body, shape and joint from the spec and the derived suspension.
- `apply(wheel, wheel_command)` sets motor speed and torque and the steering target; the vehicle layer turns the
  drive command (throttle, brake, steer in [-1,1]) into the per-wheel commands, so the drive boundary of
  D-F3G7J4PTL2L7V7IN is untouched.
- `read(wheel) -> WheelState` returns travel, spin speed, steering angle, normal load, longitudinal and lateral friction
  impulse (from the manifolds), joint linear and angular separation, and whether the wheel touches anything but ground.

The tests see only the seam, the chassis body and the commands, so they apply unchanged to a cast-based wheel; that is
what lets a failed test stand as evidence. The box car file (the spec and the chassis shapes) is the only thing deleted at
the end; the seam is what S4 builds on and so is not "the box car".

## Test harness
A scenario is: a spec, a world configuration, a ground (static shapes), a command script (a list of `(time, command)`
pairs, held until the next), a duration, and a trace of one record per step (time, chassis transform and velocities,
per wheel `WheelState`). Assertions are plain functions over the trace; each scenario prints one `name = value` line per
measured quantity, pass or fail, so the findings are copied straight from a run. Pass bounds are written as
`prediction * (1 +- tolerance)` or a physical limit, never as "what the first run gave". Where a bound is marked (M) it is
provisional: the first run sets it at the measurement plus a stated margin, and that change is recorded as a finding.
Step length and sub-steps are scenario parameters, defaulting to `dt = 1/60`, 4.

## Scenarios

Common notation: `M` = 1785.0 kg whole car, `R` = 0.375, `I_w` = 2.0, `M_eff = M + 4 I_w / R^2 = 1841.9` kg (wheel spin
is part of the inertia the drive force accelerates), `h` = 0.65 m centre height, `L` = 2.54, `t` = 1.486,
`l_r` = 1.234 m (centre to rear axle), `s` = 0.063 m, `k` as above, `mu` = 0.78 (so `mu g` = 7.8 m/s2), `M h / L` = 457 kg
(the load moved between axles is this times the acceleration).

### W0 Axes and signs probe (the first test; others rest on it)
Setup: one wheel joint, chassis static, wheel dynamic, gravity zero, identity frames, spring at 2 Hz, no limits, motor off.
Script: three impulses on the wheel, along world x, y and z; then angular impulses about each axis.
Measured: displacement in 0.5 s along each axis; angular speed after 0.5 s about each axis.
Pass: the wheel slides along x (|dx| > 0.05 m) and is held along y and z (< 1 mm); it keeps its spin about z (> 95 % of the
initial) and loses it about x and y (< 5 %). This is the solver reading; if it fails the Goose comment is right, and the
frame rotation `q` of the box car changes to the matching one (everything else stands). A second part builds the real
box-car frames and checks the same: slides along chassis y, spins about chassis x, steers about chassis y with a positive
angle turning the wheel toward +x. Why first: a wrong axis makes every later failure look like a physics failure.

### W1 Settle, loads, ring-down, sleep
Setup: box car at the static pose (wheels just touching, springs at `s`), no commands. Four checks:
1. At rest, 5 s. Chassis height drift < 5 mm; each travel within +-20 % of `s` (the spring theory of source 2);
   each tyre penetration (hub height less 0.375, from the transforms) |.| < 5 mm (this is the contact softness at
   `contact_hertz = 30`: B3 linear slop is 5 mm); wheel loads sum to `M g` within 2 % and the front share is 48.7 +- 1 %
   (confirms the mass data and the centre, and the load readback); every joint linear separation < 1 mm and angular
   < 0.005 rad. Wheel-chassis contacts: none.
2. Ring-down. Spawn the chassis 5 cm too high (wheels on the ground, travel `s - 0.05`) and release. Measure the damped
   frequency and the overshoot of the chassis height. Pass: body frequency 2 Hz within +-20 %, and damping ratio
   0.7 within +-0.15 (from the log decrement of the first two peaks), and it comes to rest within 2 s at +-5 mm. This
   is the check of the `m_eff` derivation. If it fails by a factor, the factor is the finding and the derivation is
   corrected before the other scenarios use it.
3. Sleep. With sleep enabled and nothing happening the chassis falls asleep within 3 s (`is_awake` false), and a
   command that sets a motor wakes it (the fixture wakes the chassis whenever a command changes, and a test sends
   full throttle to a sleeping car: speed > 0.5 m/s within 0.5 s). If setters do not wake the island, that is a finding the
   seam hides by waking explicitly.
4. Slope. On a 15 degree ramp, handbrake on (1700 N m per rear wheel; the rear wheels need 0.43 kN m each to hold the car,
   a slope of 15 degrees being inside `mu`): displacement < 0.05 m in 5 s; brakes off, no motor torque: the car rolls, with distance at 3 s within 20 % of `g sin 15 deg t^2 / 2`
   (`M_eff` corrected). Why: it exposes friction that creeps at rest and a wheel that cannot roll freely.

### W2 Straight acceleration, top speed, traction limit
Setup: flat ground 400 m, full throttle from rest for 9 s (490 N m per wheel, `M_eff` gives `a = 4 T / (R M_eff) = 2.84 m/s2`;
speed reaches 25.5 m/s, past the 17.7 m/s spin clamp, distance about 115 m).
Measured: `v(t)`, heading, lateral position, pitch, per-wheel spin.
Pass:
- `|v(t) - a t| <= 0.08 a t` for t in [2, 9] s. Why: the torque to force map is exact apart from ground contact slop, rolling and
  friction; 8 % is the slop of a soft contact over 2 s plus speculative margin. A failure past 17.7 m/s names the missing
  `allow_fast_rotation` (run a negative control with it off: the speed must cap at `0.25 pi R / dt`; that proves the clamp and
  the flag, recorded as a finding, not a pass condition).
- Heading drift <= 0.5 degrees and lateral drift <= 1 m over the run (M): a symmetric car on symmetric frames only drifts by
  solver order, and 1 m in 115 m is 0.5 degrees, a visible pull.
- Squat: steady pitch (nose up, from t = 3 s) equals `(M h / L) a / 2` over `k` at each axle, `(10.1 + 9.5) mm / L = 0.44 degrees`,
  within +-0.25 degrees. Why: it ties the load transfer to the springs.
- Spin of each wheel within 3 % of `v / R` once traction holds (no slip while torque < `mu N R`).
Second run, traction limit: first gear in low range, 2760 N m per wheel (above `mu N R` = 1.3 kN m everywhere), 2 s from rest.
Pass: steady `a` in `[0.9, 1.02] mu_eff g` (all wheels slide, so the car gets `mu M g` whatever the transfer: 7.8 m/s2);
a result above 1.02 would be energy from nowhere (a friction solver error), below 0.9 means friction is not at its coefficient
(the same check at sub-steps 1 and 8 shows if it is a solver iteration limit). The front axle unloads by 3.6 kN of 8.7 kN, so
no wheelie: pitch < 6 degrees.

### W3 Braking
All with the car rolling at the start (chassis velocity set, each wheel spin set to `v / R`, so there is no slip transient).
1. Locked (the 3000 N m test override): 15 m/s, full brake. Prediction: `a = mu g = 7.8 m/s2`, distance `v^2 / 2a = 14.4 m`,
   time 1.9 s. Pass: distance in [0.9, 1.1] of 14.4 m; heading change < 2 degrees; lateral displacement < 0.15 m; dive pitch
   `(M h / L) a / 2` over `k` at each axle (1.2 degrees) +-50 %; then speed < 0.02 m/s and moved < 0.02 m over the next 2 s (it
   holds). Why 10 %: locked wheels slide at exact `mu N`, so the error is solver and contact slop.
2. The real pedal (900 front, 850 rear per wheel): 15 m/s, full brake. Prediction `a = 3500 / R / M_eff = 5.07 m/s2`
   (the rotating wheels included), no wheel locks (the rear tyre's hold is 1.0 kN m against 0.85). Pass: deceleration fitted over
   [0.3, 2.5] s within 8 %; every wheel spin within 0.1 of `v / R` of the rolling value, so none locks (a locked wheel here means
   the friction is lower than the tyre figure). Why: it separates the torque to force map from the friction limit, which test 1
   alone confounds, and it is the 4x4's own braking.
3. Handbrake alone (3400 N m on the rear axle): 15 m/s. The rear locks, the front rolls; with the load shifted forward
   the prediction is `a = mu (9160 - 457 a) / M` = 3.34 m/s2. Pass: within 12 %; heading change < 15 degrees (a rear lock may
   swing the tail: it is recorded and bounded, the bound is a stability limit, not a handling claim).
4. Patch: the real pedal from 10 m/s straight onto a 6 m ground patch of friction 0.4 (a static slab flush with the ground,
   `mu_eff = 0.31` under MIX_MULTIPLY, patch limit `0.31 g` = 3.1 m/s2, below the pedal's 5.07, so the wheels lock). Pass:
   deceleration with all wheels on the patch in `0.31 g` +-12 %; back on friction 1.0 it recovers to the pedal's 5.07 +-12 %
   within 0.3 s of the last wheel leaving the slab. If the mixing is the default geometric rule this is the measurement that
   shows 0.56 where 0.31 was meant, and the rule is the finding.
Control: the same with the default mixing rule, recorded, not asserted.

### W4 Traction and the friction rule
Folded into W2 (traction limit) and W3 (patch). Kept as its own line so the mixing decision has its evidence listed: the
decision "tyres at 0.78, `MIX_MULTIPLY`" is taken only if W3.4 passes, and is superseded by "use cast-based wheels"
only if it fails and no setting in the matrix below repairs it.

### W5 Steering and steady cornering
1. Standstill: full lock command from rest, chassis free, no drive. Pass: inner steering angle within 1 degree of target
   within 0.5 s, and chassis displacement < 2 cm (the steering torque does not push the car about). Why 0.5 s: the steering
   spring at 10 Hz is 0.1 s; the rest is the tyre scrub, which a 1.5 kN m limit should not be near; a lag past 0.5 s means
   `max_steering_torque` or `steering_hertz` is too low.
2. Kinematic corner: start at 5 m/s, coast (torque 0), steer 0.5 left, 5 s. Kinematic bicycle prediction
   `omega / v = cos(beta) tan(delta_c) / L` with `beta = atan(l_r tan(delta_c) / L)`: `tan(delta_c) = 0.5 L / R_lock = 0.2906`,
   `beta = 8.0 degrees`, `omega / v = 0.1133 /m`. Pass: the mean of `omega / v` over [1.5, 4] s within 8 % (it is a
   0.36 of the friction limit, well inside the friction circle, so the tyres should barely slip); the yaw rate is positive for a positive command
   (left); chassis roll leans outward. Run it again with parallel steering (the same angle on both) as a recorded control, to
   see that Ackermann is measurably the better prediction.
3. Limit: 12 m/s coast, steer 0.5 (`mu_eff` 0.78, so the car slides before it can tip: the static stability factor
   `t / 2h` = 1.14 is above `mu`). Pass: lateral acceleration `omega v` over [2.5, 4.5] s in
   `[0.8, 1.1] * 0.78 g = [6.2, 8.6] m/s2` (the understeer plateau at the friction limit); roll angle `M a h / (sum k (t/2)^2)` = 3.5 degrees
   within +-40 % (the real 4x4's solid axle, springs 1 m apart, rolls about twice as far: see risks), leaning outward; no
   rollover (< 20 degrees); speed loss from the turn at the limit < 4 m/s. Why: this is
   where Coulomb friction ("grip until it goes") is on show; a smooth onset is not expected from joint wheels, and the
   test records how abrupt (see risks).

### W6 Suspension over a bump
Ground: a static hull prism across the track (x +-3 m), 0.8 m long and 0.10 m high, 20 m ahead; a second, 0.20 m high.
Script: coast at 3 m/s over the 0.10 m bump.
Measured: travel of all four wheels, chassis height, pitch, speed, contacts with the chassis.
Pass:
- Peak travel increase over the static value, front left: in [0.07, 0.115] m. Why: a wheel passing the bump apex has its
  centre rise exactly 0.10 m; at 3 m/s the climb takes 0.13 s against a 0.5 s body period, so the chassis follows at most 30 %
  of the rise (lower bound 0.07) and a tyre cannot compress 0.115 m (upper: rise plus 15 mm contact slop).
- Left and right of an axle peak within 5 mm of each other; the rear peak within 0.03 m of the front's.
- No wheel-chassis contact at any time, and the fender probes have been entered by a tyre (the filter test:
  tyre reaches 0.84 - 0.375 - ... overlap in the geometry, so a failure to filter would show as a contact).
- Chassis tub clearance >= 0.10 m; pitch |.| < 4 degrees; speed after >= 0.9 of 3 m/s.
- Recovery: within 2 s of the rear wheel leaving, chassis height within 1 cm of static and travel rates < 0.02 m/s;
  the height crosses static at most 3 times (damping works).
Second run, 6 m/s over the 0.20 m bump. Peak travel reaches the upper limit (>= upper - 5 mm: the bump stop was hit) and
exceeds it by at most 0.03 m (limit softness); no NaN; linear separation of the joint < 0.03 m at its worst. Why the 30 mm:
the stops are a soft constraint (`constraint_hertz` 60, damping 2), not a rigid wall, and 3 cm is what we will accept
visually; more is the constraint-softness setting to be turned up (W8).
Third run, crossed ground (skelly's articulation probe): two static slabs, 0.15 m high, under the near front and far rear
wheels' path, 2 m/s, the car straddling the diagonal. The 4x4's 0.4 m of articulation is the budget: wheels up 0.15 and the others
down 0.075 are inside the +-0.2 m of travel. Pass: every wheel carries at least 10 % of its static load during the whole
crossing, and the chassis tilt stays under 6 degrees; at 0.25 m slabs (beyond the travel) a wheel lifting off is expected and
recorded, not asserted.

### W7 Grip change mid-corner
Setup: steer 0.5, 6.5 m/s coast on friction 1.0 (`a_req = omega v = 0.1133 x 6.5^2 = 4.79 m/s2`, 61 % of the 7.8 limit). The car
starts on the left turn; centre of the arc at `(R_c, z_c)`, `R_c = 8.8 m`. A 12 m wide static friction-0.4 slab (`mu_eff` 0.31,
limit 3.1 m/s2) is placed from `z_c + 6` upward (on the nominal path the car enters it at 1.0 s and leaves it at 3.2 s).
Measured: lateral acceleration `omega v` averaged over 0.25 s windows, side-slip angle `atan(v_x / v_z)` in the chassis frame,
peak yaw rate, roll.
Pass:
- Before the patch: `a_lat` within 12 % of 4.79 (W5 behaviour holds).
- On the patch, from 0.4 s after the front axle enters: `a_lat` in `[0.8, 1.2] * 3.1 = [2.5, 3.7]` (the patch can give
  3.1, the car wanted 4.79, so it slides outward: the radius grows); not above 1.2 (energy from nowhere).
- No spin: peak yaw rate < 1.5 x the steady value; roll < 12 degrees.
- After the car leaves the patch grip returns: side-slip < 5 degrees within 1.0 s (M); no NaN, no impulse spike (peak chassis
  angular velocity < 3 rad/s).
Control: the same corner without the patch (the path the patch run should deviate from), and a variant that switches the
tyre friction in the shapes at a fixed time instead of a patch; if touching contacts keep the friction they were made with,
that variant shows no change and is a finding for how the proving ground may change materials.

### W8 Landing from a drop
Setup: car level, wheels hanging at translation 0 (spring free, the position in flight; each wheel is 8 mm lower under its own
weight, inside the droop limit), zero velocity, the lowest
tyre point `h_d` above the ground: 0.1, 0.5 and 2.0 m (impact speed `sqrt(2 g h_d)` = 1.4, 3.2, 6.3 m/s). Brakes off. The same drop
is also run with the joint constraint at 30 and 120 Hz and with sub-steps 2, 4 and 8.
Pass, all heights:
- Every body state finite; no tyre centre below `R - 0.05 m` (no tunnelling); upward chassis speed never above
  `1.05 * sqrt(2 g h_d)` (a landing must not add energy, hence the rule, whatever the stops do).
- After 4 s: chassis height within 1 cm of static, speed < 0.02 m/s, |pitch| and |roll| < 0.5 degrees; joint linear
  separation < 5 mm.
Pass, 0.1 and 0.5 m: tub clearance never < 0.03 m (the travel and stops absorb it: at 1.4 m/s the undamped spring needs
0.19 m of the 0.263 above its free length, so the 0.1 m drop does not touch the stops; at 3.2 m/s it needs 0.32 m, so the stops
are hit and must hold; static tub clearance is 0.32 m, and a full bump takes 0.2 m of it); peak travel
at most 0.03 m over the upper limit; peak joint linear separation < 0.03 m.
2.0 m: survives (the above) but the tub may touch the ground; the energy after the landing is not asserted (the stops take it
as an impulse), only the 1.05 bound and the final state. Why the landing matters: it is where soft limits and sub-steps
fail first, and where a wheel body hits the ground at speed.

### W9 Stability across steps
Matrix: `dt` in {1/15, 1/30, 1/60, 1/120, 1/240} by sub-steps {1, 4, 8}, plus `dt` = 1/1000 with 1 sub-step; one scenario
per cell, a 12 s script: settle 2 s, full throttle 3 s, steer 0.5 for 2 s, full brake to a stop, then a 0.3 m drop.
Pass, every cell: every state finite at every step; chassis speed < 60 m/s; chassis angular speed < 30 rad/s;
travel within `[lower - 0.1, upper + 0.1]`; the car ends upright (|pitch| and |roll| < 30 degrees).
Pass, `dt <= 1/60`: ride height after the first settle within 0.02 m of the `dt = 1/240`, 4 sub-step reference; the W2 speed
at 3 s within 10 % of `a t`. `dt = 1/30` and `1/15`: height within 0.05 m and the final state upright only.
`dt = 1/1000`: after 2 s at rest, chassis speed < 0.005 m/s (no creep or jitter growing as the step shrinks).
Also: the same script twice on the same configuration gives bit-identical final transforms; 1 worker against 4 gives the
same (the physics docs promise it; a failure here is a finding, since replays rely on it, D-F3G7J4PTL2L7V7IN).
Why the bounds: finite and bounded is the stated stability criterion; ride height and `a t` at a fine step show the result
does not depend on the step, which is what a fixed-step design assumes.

### W10 Wheel shape and rolling
Coast at 15 m/s on flat ground for 10 s, no motor torque, no air drag, tyre rolling resistance 0, with the 32-gon hull and
with the sphere, plus a hull with 16 sides as a control. Pass: speed loss < 3 % over 10 s (M): a 32-gon's radius varies
0.5 % and facet impacts are the only loss; vertical chassis acceleration RMS < 0.5 m/s2 (M). A second run: standstill steering
with each shape; the hull needs scrub torque, the sphere none (W5.1). The result decides the wheel shape for S4 (a hull
rolling noise is the cost of a flat patch the sphere cannot give) and whether `rolling_resistance` on the tyre
material (a friction-material field) is a usable drag knob: a coast-down with skelly's 0.015 (a share of the weight, so
`a = 0.15 m/s2`) must give a deceleration within +-30 % of that, else the field means something else in Box3D and the factor
is the finding (rolling drag is then a motor-side torque instead).

### W11 Thin obstacles at speed
A static wall 0.05 m thick across the track, car driven at it at 25 m/s (the road speed this car reaches in W2).
Pass: no body ever beyond the wall's far face; speed after impact < 5 m/s forward. Control with `enable_continuous` off,
recorded: at 25 m/s a sub-step (1/240) is 0.10 m, twice the wall, so a loss of continuous collision should show here.
A 0.02 m-high strip placed across the track at 25 m/s: the car crosses it (does not stop) with no NaN.
A one-block step (0.25 m) at 8 m/s, with and without continuous collision (skelly's step probe): the car climbs it or is stopped,
with no NaN and no wheel inside the step's body by more than 0.05 m.

### W12 Tilt table and rollover
Skelly's rollover probe, rebuilt: the car stands on a ground that is tipped about the car's long axis in steps of 5 degrees
(a static slab, rebuilt per angle, friction 1.0 so it cannot slide). Static theory for a rigid car is `tan(theta) = t / 2h` =
48.8 degrees; the springs lean the body into the slope, so the real figure is lower. Pass: stable at 30 degrees (still after
3 s, drift < 0.05 m); tips over before 55 degrees; the angle at which it tips lies in `[0.8, 1.0]` of 48.8 degrees (the
suspension travel and the springs' roll). Why: it shows that the mass, centre and track agree with what the S2 numbers say, with no
tyre model involved, and it is the check of a rollover threshold the 4x4 will need in S5b.

## Settings that likely matter and what shows each
| setting | why it matters | shown by |
|---|---|---|
| `sub_steps` | joint and contact convergence; stiffness at limits | W9 matrix; W8 and W2 traction at 1, 4 and 8 |
| suspension hertz and damping ratio | act on a 25 kg reduced mass: body frequency and damping follow from the formula, not from the number | W1 ring-down, W8 |
| joint `constraint_hertz` and damping ratio | softness of the limits and of the rigid lateral hold: wheel drift, stop penetration | W6 stop run, W8 at 30, 60 and 120 Hz, joint separation in every scenario |
| `max_spin_torque` | torque to force map; locked or rolling | W2 (490 and 2760 N m), W3.1 to W3.3 (3000 override, the 4x4 pedal, the handbrake) |
| `max_steering_torque` and steering hertz | scrub against the steering spring, lag | W5.1 |
| `allow_fast_rotation` | spin clamp at 0.25 pi / dt | W2 negative control |
| tyre friction, mixing rule, rolling resistance | the effective grip, the patch result | W2 traction, W3.4, W7, W10 |
| wheel shape (hull sides, sphere) | rolling loss, steering scrub, contact patch | W10, W5.1 |
| `contact_hertz`, `contact_speed` | tyre penetration at rest, how hard the ground pushes a landing wheel out | W1 penetration, W8 |
| world continuous collision, `safety_factor`, `is_bullet` | tunnelling at speed | W11 |
| sleeping | a sleeping car does not drive | W1.3 |
| `collide_connected`, chassis shapes | wheel catching the car body | W6 |

Each setting has one scenario where a wrong value fails visibly, so a failure is traced to the knob and not to "the physics".

## Assumptions from S1 (not yet settled; its branch holds no commits)
- `import physics;` runs headless in the CPU-only test entry that S1 makes (the plan: no gfx, no window); a test is a
  function that returns pass or fail and prints, and the runner reports a non-zero exit on a failed assertion.
- The step rate and sub-steps are S1's; W passes `dt` and sub-steps as parameters and defaults them to 1/60 and 4, and
  takes S1's value as the default once it exists.
- The input-command boundary type is S1's. W's `throttle, brake, steer` follows it; if S1's command has other fields
  (handbrake, gear) the seam's translation to wheel commands absorbs them.
- Directory layout and file naming: not assumed here. The coder places the seam, the spec and the tests where S1's layout
  puts vehicle code and tests, and deletes only the box car spec and its chassis shapes at the end.
- A JSON reader exists in Goose; whether S1 sets a content loading convention decides if the spec is JSON or a struct
  literal. Tests do not depend on which.
- The Goose pin: the blessed `physics` commit above is used if S1 resolves it the same way; if S1 pins another, W0's
  frame probe is rerun on it before anything else.

## Alternatives considered
- **Spring hertz as typed numbers** (sweep until it looks right): rejected. The spring acts on the reduced mass, so a
  sweep would find a number that is right only for this wheel mass, and the 4x4's would differ. The derivation is
  testable (W1) and carries over.
- **Group filters for wheel and chassis**: rejected for now. `collide_connected = false` already separates joint
  partners and a negative group shared across a car would also stop two cars colliding (S5c). Reconsider only if W6 leaks.
- **Speed-pinned motors** for the cruise in a corner: rejected; four wheels forced to equal spin scrub in a turn. Torque motors
  behave as an open differential.
- **Explicit mass data against summing shape densities**: explicit, so the S2 inertia is what the solver uses.
- **Sphere wheels** (Box3D's own sample): kept as the W10 comparison, not the primary, because the 4x4 will have a flat tyre
  and the cost of that (facets, scrub) is what the fixture should find.
- **Tests that read the chassis constraint force for load**: not possible (source 1); loads come from manifolds.

## Risks & open questions
- **Coulomb friction has no slip curve.** Box3D friction holds until `mu N` then slides, so a corner has no progressive
  slide, which the milestone feel ("weighty and forgiving", S5a "progressive lean, grip and slide") may need. W5.3 and W7
  record how abrupt it is (the side-slip angle against lateral acceleration). Evidence for cast-based wheels is:
  that onset is a step of more than half the plateau within 1 degree of slip, and no setting in the matrix (sub-steps 8,
  `dt` 1/240, a tyre shape with fewer facets) makes it smoother, and the owner feels it. A backlog item is to run a
  slip-angle sweep (steady circles at increasing steer) to plot it.
- **The reduced-mass formula could be wrong in a way the unit test misses**: m_eff changes with steering and travel; the
  ring-down is at one pose. The formula is also rerun at full bump and full lock; if the frequency moves more than 25 %, the
  suspension needs a per-step retune or a different joint.
- **Bump stops are a soft limit**; heavy landings can push a wheel 3 cm past it and the chassis into the ground. If W8 fails at
  120 Hz and 8 sub-steps, the stops need their own spring and a prismatic joint pair, i.e. cast-based or a custom joint,
  and that is an argument for the switch.
- **Faceted wheels may sing**: 32 sides at 25 m/s is 130 hits per second per wheel, near the 4 sub-step 240 Hz rate. If W10
  shows it, round the shape (sphere plus width as two spheres, or a capsule pair) before blaming the joint.
- **The mass data tolerance** (S2 inertia is box-method, a few percent) is fine for these tests, which compare with
  predictions made from the same numbers.
- **Friction changes on live contacts** may not apply until the contact is remade (W7 variant); the proving ground's
  patches are static shapes so they are unaffected, but a runtime material change would.
- **Constraints I could not run**: nothing here is measured. All predictions are hand arithmetic from the source; the
  (M) bounds are the weakest. The first run may move some, and each move is a finding.
- **Cast-based switch evidence, stated for the record.** A test fails after the settings table was swept and the failure is
  structural: (a) the W2 traction run, W3.1 or W3.4 cannot reach their friction bounds at any sub-step count (friction solver, not a knob);
  (b) W8 at 2.0 m or W6 at 0.20 m produces a non-finite state or a tunnelled wheel at sub-steps 8, `dt` 1/240; (c) W9 explodes at
  `dt = 1/60` with any joint softness; (d) W5.3 and W7 cannot produce a recoverable slide. A pass on all of these makes the
  switch a feel question only, which the owner decides at the S4 drive.
- **Owner decisions needed:** (1) the 2 Hz, 0.7 ride (skelly's raycast model) and the 0.78 tyre friction (the mean of the 4x4's 0.75 and 0.80) are stand-ins, accepted as
  such, and is 35 degrees inner lock (upstream's figure) or skelly's 0.5 rad (28.6 degrees) the one to steer with? (2) tests run on the 4x4's spec in S4 as well: the box car file goes, the tests stay; confirm. (3) Gravity: Goose default
  10 m/s2, kept here so the predictions have round numbers, against 9.81 for the real 4x4's weight; no test depends on it.
