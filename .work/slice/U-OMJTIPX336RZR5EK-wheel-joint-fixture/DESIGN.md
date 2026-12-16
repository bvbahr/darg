# Design

Adapted for pomar from the Goose line's W design (U-I4HYVZ3DFSQPMYEO, retired here; `dp dig U-I4HYVZ3DFSQPMYEO`), with the lead's calls on it (skelly is the source of driving values, the lock is skelly's, gravity 9.81, the box car's spec is deleted after S4 and its tests rerun on the 4x4's). The Goose line has since run W0 to W12 on the same Box3D revision (f555ee42) on its branch `slice/wheel-joint-fixture` (738cfd9, its STATE.md Evidence). That run is not this slice's authority, but it is evidence about Box3D, which both lines share, so its findings are adopted here where they are about the solver, and its failed bounds are restated with their reason. Every figure below is recomputed for skelly's dry 4x4 (S2's golden), 9.81 m/s2, a 0.5 rad lock and the milestone's tyre friction rule; the fixture computes them from the spec, none is typed in. The arithmetic is checked in a throwaway script (`/scratch/agent2/darg/wave-a-designs/w_figures.py`).

## Problem
D-RVOUF5ERZNJVVNK6 starts the vehicles on Box3D wheel joints and switches to cast-based wheels only on a failed test. S4's 4x4 needs to know first: do the joint frames, spring, motor and steering behave as the solver says, what do the spring and damper numbers mean, how much grip is Coulomb friction, and does it survive large steps and hard landings. The fixture is a diagnostic, so every claim is measurable and every pass bound sits next to its reason. On this line it is also the first real exercise of pomar calling Box3D at volume (the binding, a pomar callback inside the solver, struct mirrors read every step), which is evidence for the pomar evaluation in its own right.

## What the solver says, which shapes the design
Read from Box3D's source; items marked "Goose run" were measured on the same revision and are adopted as starting facts that W0 to W2 recheck through pomar's binding.

1. **Axes.** The solver slides the wheel along frame A's x, spins it about frame B's z, and steers by a rotation about frame A's x (`steeringAngle = atan2(-zB.yA, zB.zA)`). Box3D's docs and `Driving` sample agree; Goose run W0 confirmed it. `b3GetWheelJointForce` (behind `b3Joint_GetConstraintForce`) is written for an older convention and adds a limit position where it means an impulse; it is not used for measurement.
2. **The spring is a soft constraint on the joint's reduced mass**, `1 / (invMassA + invMassB + the two angular terms about the suspension axis)`: about 25 kg here, almost the wheel's mass. So the stiffness is `k = m_eff (2 pi f_joint)^2`, and the damping ratio the body feels is `zeta_joint sqrt(m_eff / m_sprung)`. Spring and damper are derived from the wanted body frequency and damping and the corner's sprung mass; `suspension_hertz` 2 would give a 40 Hz car. Hertz 0 is no spring at all. Goose run W1: sag within 5e-6 of theory, ring-down 1.87 Hz at damping 0.686 for 2 Hz and 0.7 asked.
3. **The spring's rest point is translation 0 and carries no preload.** Under load the wheel sits `s = m_sprung g / k` above frame A's anchor (positive translation is the wheel moving up into the car), so the anchor is placed at the spring-free hub position, `s` below the resting hub, and the limits are `[s - droop, s + bump]`.
4. **Spin clamp.** Bodies without `allowFastRotation` are held to `0.25 pi / dt` rad/s: 47.1 rad/s at 60 Hz, 17.67 m/s on a 0.375 m wheel. Wheels set it.
5. **Motor torque is N m** (`maxImpulse = h * maxSpinTorque`, h the sub-step), relative to the chassis. A motor at speed 0 with a torque limit is a brake that also holds a stopped car; a high target with a limit is a constant-torque drive; per-wheel motors of equal torque act as an open differential.
6. **The spin motor is warm-started twice when steering is off** (`wheel_joint.c` 555 to 583: `angularImpulse` already includes the spin impulse when `enableSteering` is false, and the spin impulse is added again). An unsteered wheel at its torque limit gives twice its torque (Goose run W2.0: 1.98x unsteered, 0.96x steered). So the seam enables steering on every wheel and holds the unsteered ones straight with steering limits of zero; W0's second part checks both. A bug report upstream is backlog.
7. **Chassis and wheel do not collide** while `collideConnected` is false (the default), so no filter is needed; W6 checks it with fender probes a tyre must pass through.
8. **Friction mixing** is a world callback; Box3D's default is the geometric mean. The milestone's rule (PLAN.md "Tyre friction rule") is the product, installed through the shared world settings below. Goose run W3.4: a 0.4 patch gave 3.13 m/s2 under the product against 3.06 predicted and 4.84 under the default.
9. **Measurements Box3D gives** (Goose run, rechecked here): wheel load is the sum of the wheel's manifold normal impulses divided by the sub-step h, not by dt (it then sums to the car's weight exactly); a joint's linear separation includes the travel along the suspension, so the off-line error is the hub's distance from frame A's suspension line, computed from the transforms and local frames; travel likewise comes from transforms and frames.
10. **The motor setters do not wake a sleeping island** (Goose run W1.3; B's proof records the same through pomar). The seam wakes the chassis whenever a wheel command changes.
11. **Wheel shape** (Goose run W2, W10): a 32-sided cylinder hull loses 74 % of a 15 m/s coast in 10 s to its facets and a 16-gon all of it, where a sphere loses 0.1 %; at full throttle the 32-gon reaches 16 of 25 m/s and wanders 7 degrees. The box car's wheel is a sphere of the tyre's radius; the hull runs only in W10, as the comparison.

## The world settings (W's first pull request, shared with S3 and S4)
One module that creates every world darg builds: gravity (0, -9.81, 0), step rate and sub-steps (4), workers by count, sleep on, continuous collision on, and the friction callback. The callback is a plain pomar function that multiplies the two shapes' frictions (B: a pomar `fn` widens to a C callback); it reads nothing but its arguments, so it is safe on Box3D's worker threads, which W9 checks (1 and 4 workers, bit-identical). Gravity, sub-steps and workers are tuning values in S1's validated `content/tuning.json` beside S1's step rate; the rule is code. This lands first and alone, because S3's build stage and every W scenario stand on it and must create their worlds the same way.

## The box car
The size and weight of skelly's dry 4x4 (S2's golden), kept as plain data in one removable file, so the tests, not the car, are what is kept: every expected value below is computed from the spec, so the same tests run on the 4x4's spec in S4. W does not wait for S2: the figures are typed in the box car file, each citing S2's golden or skelly's file and constant, and S4 replaces the file with the typed vehicle S2 reads.

| item | value | reason |
|---|---|---|
| chassis mass | 1580.6 kg | S2's chassis body (71 fittings plus the stowed spare, less the four road wheels); whole car 1687.0 kg |
| chassis centre (origin on the ground between the axles) | (0, 0.659, 0.084) | S2's golden with x zeroed, so the car is symmetric; whole-car front share 50.5 % |
| chassis inertia about the centre | diag(2879, 2972, 582) kg m2 (x pitch, y yaw, z roll) | S2's golden (skelly's rule) |
| wheel mass, inertia | 26.6 kg; spin 1.870, transverse 1.013 kg m2 | S2: a disc of the tyre, `m r^2 / 2` and `m (3 r^2 + w^2) / 12` |
| wheel radius, width | 0.375 m, 0.1875 m | S2's rolling radius |
| hubs (x, z) | FL (+0.743, +1.34), FR (-0.743, +1.34), RL (+0.743, -1.2), RR (-0.743, -1.2) | wheelbase L = 2.54, track t = 1.486 |
| hub height at rest | 0.375 | the chassis origin sits on the ground at rest; S2's 7 mm sag is an import detail |

Mass data is set explicitly after the shapes (`b3Body_SetMassData` last; S2 and B: Box3D drops an override when a shape is added), so the solver sees exactly these numbers.

**Chassis shapes** (one body, chassis frame): a tub, box half extents (0.60, 0.30, 2.2) at (0, 0.62, -0.2), clearing the tyres by 5 cm a side and 0.32 m above the ground; four fender probes, boxes (0.12, 0.04, 0.45) at (+-0.74, 0.84, hub z), 5.7 cm above a resting tyre top, so a tyre reaches into one at 10 cm of bump and a wheel that collides with its chassis shows at once. Chassis friction 0.5.

**Wheel body and shape.** Identity rotation at spawn, `allowFastRotation`, mass data as above, a sphere of radius 0.375, the tyre's friction 0.775 (the mean of skelly's `wheel_205r16` lateral 0.75 and longitudinal 0.80, computed from those two in code: PLAN.md), restitution 0, rolling resistance 0 (W10 sets skelly's 0.015).

**Joint frames**, all four wheels: both frames carry `q = (0.5, 0.5, 0.5, 0.5)`, a 120 degree turn about (1, 1, 1) taking local x to chassis y, y to z and z to x. So frame A's x (suspension) is chassis up and frame B's z (spin) is the wheel's x, the axle; the same q holds on both sides. Frame A's position is (hub x, 0.375 - s, hub z); frame B's is the wheel body's origin. A positive spin rolls the car forward (+z) on both sides; a positive steering angle turns about chassis up, a left turn (W0 checks both). Constraint hertz and damping stay at Box3D's 60 Hz and 2 (Goose run W8: they change nothing in the range that matters).

**Suspension.** Skelly's ride: body frequency 2 Hz, damping ratio 0.7 (`RAYCAST_TUNING`); travel from `articulationMetres` 0.4 as 0.2 m droop and 0.2 m bump from static. The export has no spring rate, so the frequency is a cited stand-in. Per corner the fixture computes:

| | front | rear |
|---|---|---|
| sprung mass (axle load less two wheels, halved) | 399.5 kg | 390.8 kg |
| k = m_s (2 pi 2)^2 | 63.1 kN/m | 61.7 kN/m |
| static sag s = g / (2 pi 2)^2 | 0.0621 m | 0.0621 m |
| m_eff at the rest pose | 25.17 kg | 25.16 kg |
| suspension hertz | 7.97 | 7.88 |
| suspension damping ratio | 2.79 | 2.76 |
| limits [s - 0.2, s + 0.2] | [-0.138, +0.262] | same |

**Steering.** Every wheel has steering enabled (source 6). Front: `steeringHertz` 10, damping 1.0, `maxSteeringTorque` 1500 N m (a sphere tyre scrubs almost nothing; W5.1 measures the lag), limits +-40 degrees. Rear: limits 0 and 0. A command `c` in [-1, 1] gives the bicycle angle `tan(delta) = c tan(0.5 rad)` (skelly's `MAX_STEER_RADIANS` on the centreline wheel); then Ackermann about the rear axle: the turn radius at the rear axle's centre is `R = L / tan(delta)`, the inner wheel gets `atan(L / (R - t/2))` and the outer `atan(L / (R + t/2))`. Full lock: R 4.65 m, inner 33.0, outer 25.2 degrees. Half: R 9.30 m, 16.5 and 14.2 degrees.

**Drive and brake**, from skelly's parts. All four wheels driven, split 0.5 / 0.5. Drive: peak torque 400 N m through third gear (1.4), high range and final drive 3.5, `400 x 4.9 / 4 = 490 N m` per wheel at full throttle (constant torque is what a joint motor takes; the curve and shifting are S4's). Spin target `+-40 m/s / r`, so the motor always saturates on torque. The traction run uses first gear in low range, `2.9 x 2.7213 x 3.5 / 4` of 400, 2762 N m per wheel. Brake: pedal 900 N m per front wheel and 850 per rear wheel (1800 and 1700 per axle), handbrake 1700 per rear wheel (3400 per axle), each a motor at speed 0 with that limit; a test-only override of 3000 N m per wheel probes the friction limit, named so wherever used. Brake wins over throttle; with neither, the motor stays enabled at torque 0.

**World**: the shared settings; ground friction 1.0 (so mu = 0.775 unless a test says otherwise; `mu g` = 7.60 m/s2), restitution 0, sleep left on and the seam waking the car (W1.3 tests it).

## The wheel seam (D-RVOUF5ERZNJVVNK6)
One module with a small surface, so a cast-based replacement swaps the module, not the vehicle:
- **build** (world, chassis, wheel spec) returns a wheel: body, sphere shape, joint, from the spec and the derived suspension.
- **apply** (wheel, wheel command) sets the motor's speed and torque and the steering target, and wakes the chassis when anything changed. The vehicle layer turns S1's command (throttle, brake, steer, handbrake) into the per-wheel commands, so D-F3G7J4PTL2L7V7IN's boundary is untouched.
- **read** (wheel) returns the state: travel, spin speed, steering angle, normal load (manifold normal impulses over h), longitudinal and lateral friction impulse, the hub's distance off the suspension line, the joint's angular separation, and whether the wheel touches anything but ground.

The tests see only the seam, the chassis body and the commands, so they apply unchanged to a cast-based wheel; that is what lets a failed test stand as evidence. The box car file (spec and chassis shapes) is the only thing deleted at the end; the seam and the world settings are what S4 builds on.

## Test harness
A scenario is a spec, a world configuration, a ground (static shapes), a command script (`(time, command)` pairs held until the next), a duration, and a trace of one record per step (time, chassis transform and velocities, per-wheel state). Assertions are plain functions over the trace; each scenario prints one `name = value` line per measured quantity, pass or fail, so findings are copied straight from a run. Bounds are `prediction * (1 +- tolerance)` or a physical limit, never "what the first run gave". A bound marked (M) is provisional: the first run sets it at the measurement plus a stated margin, and the move is a finding. Step length and sub-steps are scenario parameters, defaulting to the world settings. `pomar test` runs each test in its own process with a 10 s default timeout (S1); long scenarios (W9's matrix) set their own timeout, and their wall time goes into the learning's performance dimension.

## Scenarios
Notation: M = 1687.0 kg whole car, R = 0.375, I_w = 1.870, `M_eff = M + 4 I_w / R^2` = 1740.2 kg (wheel spin is part of the inertia the drive accelerates), h = 0.641 m centre height, L = 2.54, t = 1.486, l_r = 1.283 m (centre to rear axle), s = 0.0621 m, mu = 0.775, `M h / L` = 425.8 kg (the load moved between axles per m/s2).

### W0 Axes, signs and the warm start (first; the rest rest on it)
Setup: one wheel joint, chassis static, wheel dynamic, gravity zero, identity frames, spring at 2 Hz, no limits, motor off. Impulses on the wheel along x, y and z, then angular impulses about each.
Pass: the wheel slides along x (> 0.05 m in 0.5 s) and is held along y and z (< 1 mm); it keeps its spin about z (> 95 %) and loses it about x and y (< 5 %). Then the box car's frames: suspension along chassis y, spin about chassis x, a positive steering target turning the wheel toward +x. Then the warm start: one wheel at its torque limit, steering off and on, its spin acceleration against `T / I_w`: steering on within 5 %; steering off recorded (Box3D's source predicts 2x). Why first: a wrong axis or a doubled torque makes every later failure look like a physics failure.

### W1 Settle, loads, ring-down, sleep
1. At rest, 5 s. Chassis height drift < 5 mm; each travel within +-20 % of s; tyre penetration |.| < 5 mm; loads sum to `M g` = 16,550 N within 2 %, front share 50.5 +- 1 %; hub off-line < 1 mm, angular separation < 0.005 rad; no wheel-chassis contact.
2. Ring-down: the chassis 5 cm high, released. Body frequency 2 Hz +-20 %, damping ratio 0.7 +-0.15 (log decrement of the first two peaks), at rest within 2 s to +-5 mm. This checks the m_eff derivation; a factor off is the finding, and the derivation is corrected before anything else uses it.
3. Sleep: asleep within 3 s; full throttle on a sleeping car reaches 0.5 m/s within 0.5 s (the seam wakes it). A control sets the joint's motor directly without waking and records that the car stays asleep.
4. Slope 15 degrees (inside mu: tan 15 = 0.27): handbrake on (needs 803 N m per rear wheel of 1700), drift < 0.05 m in 5 s; brakes off, no torque, the car rolls `g sin 15 M / M_eff` = 2.46 m/s2, 11.1 m at 3 s within 20 %.

### W2 Straight acceleration, top speed, traction
Flat ground 400 m, full throttle from rest 9 s: `a = 4 T / (R M_eff)` = 3.00 m/s2, 27.0 m/s at 9 s (past the 17.67 m/s clamp), 122 m.
Pass:
- `|v(t) - a t| <= 0.08 a t` for t in [2, 9] s; a negative control with `allowFastRotation` off caps at `0.25 pi R / dt` (recorded).
- Heading drift <= 0.5 degrees, lateral <= 1 m (M).
- Squat: steady pitch from t = 3 s equals `(M h / L) a / 2` over each axle's k, 0.46 degrees, +-0.25.
- Spin within 3 % of v / R at dt 1/240. At 1/60 spin runs ahead of the road by about 9 % at 50 rad/s (Goose run W2: it follows the per-step rotation, and the force on the car is right), so at 1/60 it is recorded, not asserted.

Traction run: 2762 N m per wheel (above `mu N R`, 1215 N m at the front), 2 s from rest. Steady `a` in [0.9, 1.02] of `mu g` = 7.60 m/s2: above 1.02 is energy from nowhere, below 0.9 is friction short of its coefficient (rerun at 1 and 8 sub-steps to tell a solver iteration limit). The front unloads by 3.2 kN of 8.4 kN, so no wheelie: pitch < 6 degrees.

### W3 Braking
The car rolling at the start (chassis velocity set, each spin set to v / R).
1. Locked (3000 N m override), 15 m/s: `mu g` gives 14.8 m in 1.97 s. Distance within 10 %; heading < 2 degrees; lateral < 0.15 m; dive 1.17 degrees +-50 %; then it holds (< 0.02 m in 2 s).
2. Pedal (900 front, 850 rear), 15 m/s: `a = 3500 / R / M_eff` = 5.36 m/s2, deceleration over [0.3, 2.5] s within 8 %. Whether a wheel locks is recorded, not asserted: the rear tyre then carries 2.95 kN and holds 858 N m against the 823 N m the road must supply, a 4 % margin that the tyre figure (0.775, not 0.78) and the lighter car have eaten; either way the deceleration is the pedal's. Spin against v / R is compared at 1/240 only (Goose run W3: it lags 14 % at 1/60, the mirror of W2).
3. Handbrake alone, 15 m/s: the rear locks (its tyre holds 995 N m per wheel against the brake's 1700), the front rolls; with load transfer `a = mu (rear static load - (M h / L) a) / M` = 3.15 m/s2 within 12 %; heading change < 15 degrees.
4. Patch: the pedal from 10 m/s onto a 6 m slab of friction 0.4, raised 2 mm so a tyre is on one surface only (Goose run): effective 0.310, limit 3.04 m/s2, below the pedal's 5.36, so the wheels lock. On the patch within 12 % of 3.04; back on 1.0 it recovers to 5.36 +-12 % within 0.3 s of the last wheel leaving. Control with Box3D's default mixing, recorded.

### W4 The friction rule
Folded into W2 (traction) and W3.4 (patch); listed so the rule's evidence is in one place. The milestone rule becomes a decision on W3.4 and W7 passing; it is superseded by cast-based wheels only if they fail and no setting below repairs it.

### W5 Steering and cornering
1. Standstill, full lock from rest: the inner wheel within 1 degree of 33.0 within 0.5 s; chassis displacement < 2 cm.
2. Kinematic corner, 5 m/s coast, steer 0.5, 5 s. Bicycle: `omega / v = cos(beta) tan(delta) / L`, `beta = atan(l_r tan(delta) / L)`; tan(delta) = 0.273, beta 7.9 degrees, 0.1065 /m (0.35 of the friction limit). Pass: mean `omega / v` over [1.5, 4] s within 8 %, positive (left) for a positive command, roll outward. Parallel steering is run as a recorded control; the Goose run could not tell it from Ackermann at this load (-3.6 % against +2.1 %), so no ranking is asserted.
3. Limit, 12 m/s coast, steer 0.5 (asks 15.3 m/s2, twice the limit; the static stability factor `t / 2h` = 1.16 is above mu, so it slides before it tips). With no drive and flat ground only friction acts horizontally, so the bound is physical: the chassis's horizontal acceleration never exceeds 1.05 `mu g` (8.0 m/s2) at any step, and its acceleration normal to the velocity over the first 1.5 s after the command reaches [0.8, 1.05] `mu g`. Roll `M a h / (sum k (t/2)^2)` = 3.4 degrees +-40 %, outward; no rollover (< 20 degrees). The retired window [2.5, 4.5] s and the 4 m/s speed-loss bound are dropped: on joint wheels the slide is a heavy brake (Goose run: 28 degrees of slip, 8.6 m/s lost in 4.5 s, 3 m/s by 3 s), so the speed lost and the yaw onset are recorded as the finding the owner's feel judgement needs.

### W6 Suspension over a bump
Ground: a static hull ridge across the track (x +-3 m), 0.8 m long, 0.10 m high, 20 m ahead; a second of 0.20 m.
Run 1, 3 m/s over 0.10 m:
- The wheel centre rises 0.10 m within +-0.015 (geometry plus contact slop). Travel is recorded and bounded only above (<= 0.115 m): the retired lower bound (0.07, from a chassis that follows at most 30 %) fails because a ridge climbed in about 0.2 s against a 0.5 s body period is followed by about two thirds (Goose run: 0.038 m).
- Left and right of an axle within 5 mm; rear peak within 0.03 m of the front's.
- No wheel-chassis contact, while a tyre has entered a fender probe's space (the filter is shown working).
- Tub clearance >= 0.10 m; |pitch| < 4 degrees; no energy gained (speed after <= 1.01 of before); the speed lost is recorded (Goose run kept 0.75, against the retired 0.9 bound, which had no physical basis).
- Recovery: within 2 s of the rear wheel leaving, height within 1 cm of static, travel rates < 0.02 m/s, at most 3 crossings of static.
Run 2, the 0.20 m ridge at 15 m/s (at 6 m/s the stop is not reached: Goose run 0.111 m of 0.2): the stop is reached (>= upper - 5 mm) and overshot by at most 0.03 m; every state finite; the hub's distance off its line is recorded and must return under 5 mm within 2 s. Its peak is not bounded: the Goose run found 0.16 m whatever the constraint hertz (it is capped by the sub-step rate), which is a finding for S5b's kerbs at speed, and an argument for cast-based wheels only if it does not recover.
Run 3, crossed ground (skelly's articulation probe), 2 m/s, two slabs under the near-front and far-rear paths. A rigid chassis on four corner springs takes the mean, so lifting two diagonal corners by H leaves each corner H/2 off its static compression, and a wheel keeps `1 - H / (2 s)` of its static load. With 0.06 m slabs that is 52 %; pass: every wheel keeps >= 10 % throughout (M), tilt < 6 degrees. A 0.15 m run (H/2 = 0.075 m exceeds s: a wheel lifts) is recorded, not asserted. The retired 0.15 m bound asked of independent corners what only the 4x4's solid axles give (0.4 m articulation), which S4's model must answer, not the box car.

### W7 Grip change mid-corner
Steer 0.5, 6.5 m/s coast on friction 1.0: `a_req = 0.1065 x 6.5^2` = 4.50 m/s2, 0.59 of the limit, arc radius 9.39 m. A 12 m wide slab of friction 0.4 (effective 0.310, limit 3.04 m/s2) from the arc's centre + 6 m onward.
Pass:
- Before the patch: lateral acceleration in [0.7, 1.05] of the bicycle (M). The retired 12 % fails at this load: the joint-wheel car understeers progressively before its limit (Goose run 0.77 at 0.61 of the limit, against 0.96 at 0.36 in W5.2).
- On the patch, from 0.4 s after the front axle enters: [0.8, 1.2] of 3.04 m/s2 (it wanted 4.50, so it slides outward); not above 1.2.
- No spin: peak yaw rate < 1.5 x steady; roll < 12 degrees; side-slip < 5 degrees within 1 s of leaving; peak angular velocity < 3 rad/s.
- Variant: the ground's friction switched to 0.4 at a fixed time with `b3Shape_SetFriction` instead of a patch; the next step's contacts use it (Goose run), so S3 and later slices may change materials at run time.

### W8 Landing from a drop
The car level, wheels hanging at translation 0, the lowest tyre point at 0.1, 0.5 and 2.0 m (impact 1.40, 3.13, 6.26 m/s), brakes off; each at sub-steps 2 and 4, and 8 as a recorded control; constraint hertz 30, 60 and 120 recorded once at 4 sub-steps (Goose run: no effect).
Pass, every run: every state finite; upward chassis speed never above 1.05 of the impact speed (a landing adds no energy); after 4 s height within 1 cm of static, speed < 0.02 m/s, |pitch| and |roll| < 0.5 degrees, hub off-line < 5 mm.
Pass at 2 and 4 sub-steps: no tyre centre below R - 0.05 m. At 8 sub-steps the Goose run sank 7.9 cm at 2 m: more sub-steps are worse for a fast landing, recorded as the reason the world keeps 4.
Pass at 0.1 and 0.5 m: tub clearance never < 0.03 m; peak travel at most 0.03 m over the upper limit; peak hub off-line < 0.03 m. 2.0 m: the tub may touch; only the bounds above for every run.

### W9 Stability across steps
Matrix: dt in {1/15, 1/30, 1/60, 1/120, 1/240} by sub-steps {1, 4, 8}, plus 1/1000 at 1; a 12 s script (settle 2 s, full throttle 3 s, steer 0.5 for 2 s, full brake, a 0.3 m drop).
Pass, every cell: finite; chassis speed < 60 m/s, angular < 30 rad/s; travel within limits +-0.1 m; upright at the end (|pitch|, |roll| < 30 degrees).
Pass, dt <= 1/60: ride height after the settle within 0.02 m of the 1/240, 4 sub-step reference; speed at 5 s within 10 % of `a t`. dt 1/30 and 1/15 with 4 or 8 sub-steps: height within 0.05 m; with 1 sub-step recorded only (Goose run: 0.07 and 0.30 m off). 1/1000: at rest after 2 s, speed < 0.005 m/s.
Also: the same script twice gives bit-identical final transforms, and 1 against 4 workers gives the same bits; with the friction callback in pomar on Box3D's worker threads, this is the test that the callback is safe there (D-F3G7J4PTL2L7V7IN relies on it).

### W10 Wheel shape and rolling
Coast at 15 m/s on flat ground for 10 s, no torque, rolling resistance 0. The sphere: speed loss < 3 %, vertical chassis acceleration RMS < 0.5 m/s2. A 32-sided cylinder hull (`b3CreateCylinder`, Box3D's maximum sides) and a 16-sided one: recorded, the comparison that justifies the sphere. Standstill steering with each shape, recorded. Then the sphere with skelly's rolling resistance 0.015: deceleration within 30 % of 0.015 g = 0.147 m/s2 (Goose run: 1.004); if not, the field means something else and the factor is the finding.

### W11 Thin obstacles at speed
A static wall 0.05 m thick across the track at 25 m/s: no body ever beyond its far face. A 0.02 m strip at 25 m/s: crossed, finite. A 0.25 m step at 8 m/s: climbed or stopped, finite, no tyre more than 0.05 m inside the step. Continuous collision off as a recorded control for each (Goose run: nothing tunnels at these sizes; without it a tyre sank 82 mm into the step).

### W12 Tilt table
Skelly's rollover probe: ground tilted about the car's long axis in 5 degree steps, friction 10 on the ground (so the product, 7.75, cannot slide the tyres), handbrake on, 3 s per angle. Rigid theory `atan(t / 2h)` = 49.2 degrees; the springs lean the body into the slope, so lower. Pass: still at 30 degrees (drift < 0.05 m); the first angle over lies in [0.8, 1.0] of 49.2 (39.4 to 49.2 degrees). It checks mass, centre and track with no tyre model involved.

## Settings that matter and what shows each
| setting | why | shown by |
|---|---|---|
| sub-steps | joint and contact convergence; landing sink | W9, W8, W2 traction at 1, 4 and 8 |
| suspension hertz and damping ratio | act on the reduced mass | W1 ring-down, W8 |
| joint constraint hertz and damping | stop softness, off-line hold | W8 control, W6 run 2 |
| spin torque | torque to force; rolling or locked; the warm start | W0, W2, W3 |
| steering torque and hertz; steering on every wheel | lag; the doubled spin torque | W5.1, W0 |
| `allowFastRotation` | spin clamp | W2 control |
| tyre friction, the friction callback, rolling resistance | effective grip, patch, drag | W2 traction, W3.4, W7, W10 |
| wheel shape | rolling loss, scrub | W10 |
| contact hertz and speed | tyre penetration, landing push-out | W1, W8 |
| continuous collision | tunnelling | W11 |
| sleep | a sleeping car does not drive | W1.3 |
| `collideConnected`, chassis shapes | wheel catching the body | W6 |
| workers | determinism, the callback on threads | W9 |

## What W needs from S1 and B (stated, so a change there is seen)
- **S1:** `pomar test` as the headless runner, the tuning content and its module (gravity, sub-steps and workers join the step rate there), the command struct (throttle, brake, steer, handbrake) the vehicle layer translates. W is headless only; no window.
- **B, binding:** world, bodies, hull and sphere shapes, mass data, wheel joint with its definition, spring, motor and spin getters and setters, local frames, `b3Body_SetAwake` and `b3Body_IsAwake`. W adds to B's module, with B's layout test for every new struct: the wheel joint's steering, limit and motor setters (`b3WheelJoint_*`), `b3Body_GetContactData` and the manifold's normal and tangent impulses, linear and angular velocity setters and `b3Body_SetTransform`, `b3CreateCylinder` (W10), `b3Shape_SetFriction` and `b3Shape_SetSurfaceMaterial`, and the friction callback field of `b3WorldDef` (or `b3World_SetFrictionCallback`).
- **The safe layer** over the binding, which B leaves to W, is the wheel seam and the world settings; nothing else in W calls the binding directly, so its `#unsafe` calls sit in two modules.

## Comparison with the Goose run
Every learning W records states pomar's figure beside the Goose run's on the same Box3D (its STATE.md Evidence on branch `slice/wheel-joint-fixture`). A difference beyond f32 rounding at the same inputs points at the binding (a mirrored field, an enum, a callback) or at a spec difference, and is chased before it is reported. Because the specs differ (Goose's box car weighed 1785 kg on a 35 degree lock with a 0.78 tyre), a like-for-like comparison needs one run of W1 to W3 on the Goose spec: owner question 1.

## Alternatives considered
- **Spring hertz as typed numbers:** rejected; the spring acts on the reduced mass, so a sweep finds a number right for this wheel only. The derivation is testable (W1) and carries.
- **Group filters for wheel and chassis:** rejected while W6 shows `collideConnected = false` suffices; a shared negative group would also stop two cars colliding (S5c).
- **Speed-pinned motors:** rejected; equal spin scrubs in a turn. Torque motors act as an open differential.
- **A cylinder hull as the primary tyre** (the retired design): replaced by the sphere on the Goose run's W2 and W10 evidence; the hull stays as W10's comparison.
- **Steering enabled only on the front wheels** (the retired design): rejected for the double warm start (source 6).
- **Copying the retired bounds that the Goose run disproved:** rejected; a bound with a wrong reason is noise. Each is restated above with its physics, or made a recorded measurement where no physics bounds it.

## Risks & open questions
- **Coulomb friction has no slip curve.** Grip holds to `mu N`, then slides; W5.3 and W7 record how abrupt. Evidence for cast-based wheels would be: an onset of more than half the plateau within 1 degree of slip, no setting in the matrix smoothing it, and the owner feeling it. A slip-angle sweep is backlog for S5a.
- **The reduced mass moves with steering and travel;** the formula is rerun at full bump and full lock, and a frequency move past 25 % means a per-step retune or another joint.
- **Bump stops are soft;** W6 run 2 and W8 bound them. If they fail at 4 sub-steps and 1/120, the stops need their own spring or a custom joint, an argument for the switch.
- **The callback on worker threads** is pomar code called from C threads; W9 is its test, and if pomar's runtime is not safe there, darg runs one worker and the finding goes to the evaluation's FFI dimension.
- **W3.2's 4 % margin:** the rear may lock under the pedal; recorded, not asserted.
- **Cast-based switch evidence**, stated for the record: after the settings table is swept, (a) W2 traction, W3.1 or W3.4 cannot reach their friction bounds at any sub-step count; (b) W8 at 2.0 m or W6 run 2 produces a non-finite state or a tunnelled wheel; (c) W9 explodes at dt 1/60; (d) W5.3 and W7 cannot produce a recoverable slide. A pass on all makes the switch a feel question for the owner at S4.

Owner questions (DESIGN's recommendation in each):
1. **A parity run on the Goose spec.** One extra run of W1 to W3 on the Goose box car (1785 kg, 35 degree lock, tyre 0.78) gives a like-for-like comparison of pomar against Goose on the same Box3D. Recommended, as recorded data only, deleted with the box car.
2. **Bounds restated after the Goose run** (W5.3, W6, W7, W8, W9, W10): adopted here as the design's; confirm that a bound disproved on the other line is restated, not kept to fail again.

## Carried harvest (to promote at this slice's finalize, each confirmed here first)
- learning: the axes; the spring on the reduced mass; `allowFastRotation`; `b3GetWheelJointForce` stale; load from manifold impulses over h; linear separation includes travel; the motor setters do not wake.
- learning: the double warm start of an unsteered wheel's spin motor; backlog: report it upstream with the `b3GetWheelJointForce` bug.
- decision: the milestone's tyre friction rule, on W3.4 and W7; the wheel is a sphere (W10); `collideConnected = false`, no filter; 4 sub-steps at 60 Hz.
- backlog: slip-angle sweep (S5a); tilted or three-wheel landings and rollover (S5b).
