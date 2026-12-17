---
date: 2026-12-17
read_if:
  - you consider cast-based wheels or a custom tyre model
  - you build the 4x4 on wheel joints
  - you ask which solver settings matter for a joint-wheeled car
refs:
  - src/sim/vehicle/wheel.c3#build
  - src/scenario/harness.c3
  - src/sources_tests/support.c3
---

# L-TEX4ZT457BV4FB7M Box3D's wheel joints carry the box car through every W gate on the C3 line; no failure argues for cast-based wheels

## Observation
Through C3's own binding, Box3D's wheel joints carried the golden-mass box car through every Goose W gate carried, W0 to W12, at its threshold and the rate the gate matrix fixes; W2.4 is S4's by the owner's ruling. No gate the box car fails at its threshold went to the owner unresolved: two brake gates failed on a uniform disc's wheel inertia and pass on the reference's fitted boxes, and W6.3's 0.15 m crossing failed at the box car's own throttle and passes at the torque the owner ruled.

What works: the joint's spring on its reduced mass, its spin motor and its zero-limit steering give the car Goose's rest, ring-down, drive, braking, steering, landings, tilt and obstacle behaviour, and every gated prediction that reads the tyre's friction is worked under the product rule and holds its gate (W3.4's control alone predicts Box3D's default mixing, and is measured only).

What misbehaves, each with its workaround: the spin warm-start is doubled with steering off (steer every wheel, hold the unsteered at zero); the constraint-force getter is faulty (read loads from the manifolds); a rolling wheel's last sub-step reads no load (count contact from the step's points); spin clamps at pi/4 a step without fast rotation; a spinning wheel sinks at road speed by the step; a ridge pulls a wheel off its joint line by the step.

Which settings matter: the step and the sub-steps decide sink, joint separation, ride height and a strip's loss; continuous collision decides the wall and the step; the wheel's inertia decides which rolling wheel stays above its spin gate under the full pedal; hold hertz from 30 to 120 does not matter; workers do not change a run.

No failure argues for cast-based wheels (D-NX224MMW3L42D7YP): no W gate fails at its threshold on the wheel joint, so no test stands as evidence for a switch. What the joint leaves to other slices is a tyre model (a slide is a heavy brake, S5a) and crossed-ground load (the 4x4's axle beams), neither a failure of the joint.

## Why it matters
S4 can build the 4x4 on the wheel joint and the seam W leaves, as the milestone planned, without a switch decision. The per-claim results are L-F5UDW75KMBPHCLHJ (the joint), L-GLTH33FTZOYUBRFZ (solver settings), L-YQN2FO75MEMOFLG6 (wheel shape) and L-MJPM7WHP2GNTEUGZ (driving), with the two claims this line contradicts in L-XN23I7UYPX336U6C and L-72ESYVBJNE5OYXOX.
