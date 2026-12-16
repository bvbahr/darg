---
phase: finalize
parent: U-OMJTIPX336RZR5EK
owner:
  - agent (Sonnet coder)
  - lead review
created: 2026-12-16
success_criteria:
  - a steered, a leaning and a kerb-crossing scenario measured for both shapes on the wheel_contact rig
  - On the wheel contact rig (physics/wheel_contact_test.pmr), the sphere and the capsule are each measured steered, leaning and crossing a kerb, with the figures that tell them apart (contact count and position, lateral force, swing, unloaded steps) in one table, every figure measured, none typed
  - Each scenario's geometry and inputs are stated from the rig's own spec, and a finding is a Harvest line for W's wheel contact shape decision
  - The pull request into pomar is merged after an astra review
---

# task/capsule-vs-sphere

## Purpose
W's choice of a round wheel contact is between a sphere and a capsule along the axle, and flat ground cannot tell them apart.
This unit measures where they differ, so the choice rests on figures and not on the geometry's expectation.

## Scope
In: three scenarios (steered, leaning, kerb crossing) on the wheel contact rig, each for both shapes, measured by code into
one table; each finding as a Harvest line for W's wheel contact shape decision.
Out: the wheel shape the simulation uses (unchanged); seams and a sideways-loaded wheel off these three (B-JETGA72UN3PLAQKL
names them, they stay in the backlog); durable records (finalize writes them).

## Context & constraints
The rig is physics/wheel_contact_test.pmr: one corner of the 4x4 (chassis point 1580.6/4 kg on a Box3D wheel joint, wheel 26.6
kg, radius 0.375, width 0.1875, tyre friction 0.775 on ground friction 1.0, 2 Hz body frequency, damping 0.7, travel +-0.2 m),
60 Hz and 4 sub-steps. The sphere has the wheel's radius; the capsule has its axis along the axle, ends at +-width/2, and the
wheel's radius. Mass data is overridden identically, so only the contact shape differs. The binding follows D-PQ5SAHZVM73KPKU7.

### Where each input comes from (DESIGN.md of U-OMJTIPX336RZR5EK, the wheel seam)
- Speeds: W5.2's kinematic corner, 5 m/s; W5.3's limit corner, 12 m/s. For kerbs, W6's ridges (0.10 m at 3 m/s, 0.20 m at 15
  m/s) and W11's step (0.25 m at 8 m/s), each below the 0.375 m radius.
- Steer: full lock is skelly's bicycle angle of 0.5 rad; the rig steers each wheel to the angle the Ackermann geometry (L =
  2.54 m, track 1.486 m) gives the inner wheel for the command, computed in the test: command 1.0 is 33.0 degrees, 0.5 is 16.5
  degrees. The joint's steering is DESIGN's: limits +-40 degrees, 10 Hz, damping 1.0, torque cap 1500 N m, target held.
- Lean: 3.4 degrees is W5.3's body roll at the limit; 30 degrees is where W12's tilt table starts, where the car still holds.
  The whole corner leans, suspension axis with it, about the road's heading, the axle's +x end the lower.
- Load: the corner's share of the car, so the weight on the ground is (395.15 + 26.6) kg x g = 4137.4 N.

### Origin
Promoted from backlog: B-JETGA72UN3PLAQKL Measure the capsule against the sphere where they differ: steered, leaning, kerbs and seams

### Why
Flat ground cannot tell a sphere from a capsule: a sphere touches at a point and a capsule along a line, which differ when the wheel is steered, leans, is loaded sideways or meets a kerb or a seam. The choice of a round wheel needs that measured before it is final.

### Done-when
- a steered, a leaning and a kerb-crossing scenario measured for both shapes on the wheel_contact rig

### Notes
Method, and what it does not show:
- The rig is constrained, and the figures are the corner's under those constraints, not a vehicle's. The chassis point is
  locked against turning but not locked sideways: before every step the velocities of the chassis point and of the wheel
  along x are set to zero and the chassis point's speed along the road is set back to the roll's speed (held). The ground's
  force on the corner is its change of momentum over the step less gravity's impulse, which excludes those resets.
  Only velocities are reset, not positions: within a step the bodies still move, so the corner can drift sideways and change
  its forward speed inside a step, and each step begins with no sideways velocity and the roll's speed. Consequences: a
  steered or leaning wheel's sideways force is what holding the line costs, not a car's path; and a kerb's loss of forward
  speed is given back at the next step, so the hub-rise peaks are launches of this rig with energy supplied from outside,
  not predictions for a vehicle. Compare the two shapes with each other, not the rises with a car.
- Box3D's manifold impulses are not used for the force: the last sub-step's read 0 in most steps, and the total normal
  impulses, as Box3D's own estimate (half the step's impulse over its length), are the "manifold N mean" column, 10.4 to
  26.5 percent above the 4137.4 N weight on the flat scenes (4567 to 5233 N), while the momentum method reads the weight
  exactly, which is its check. L-4SYBZW43ILVQBVHL says the total sums two passes.
- The kerb is perpendicular to the road and its face is met by the whole width at once; a kerb met at an angle is not run.
- Only 60 Hz. The vertical force peaks over a kerb are a step's impulse over its length, so they say that the wheel was hit,
  not what a tyre would carry.
- Contact positions are weighted by normal impulse over the points that took one, against the hub, in the wheel's frame at
  the start of the step, the frame Box3D computes the anchors in before it solves (a contact kept from the last step
  recycles its older anchors and updates only their separation, so some anchors are older; a first run read them in the
  frame after the step, which moved the capsule's kerb fore, axial and range figures only). Slip at the contact is not
  measured.
- Two axial columns. "Axial range over window" is the least and the greatest axial offset of any loaded point in any step,
  the ground's and the kerb's pooled (each box its own manifold), so it is not a simultaneous contact width and its two ends
  can come from different steps. "Axial step span" is the most, over the steps, that the loaded points of one step were
  apart along the axle.
- A steered scene holds the target angle; the swing is the steering angle's range over the window, the offset its mean
  from the target.


## Next
Astra review of the pull request into pomar, then W's wheel contact shape decision reads the Harvest.

## Evidence
Reproduce (the rows below are its output, in the order the tests run):

    physics/box3d.sh build && tools/pomar test physics --run wheel_contact_ -v | grep -E '^ +\| (steered|leaning|kerb)'

Input is degrees of the inner wheel (steered), degrees of lean (leaning) or millimetres of kerb height (kerb). Offsets are
from the hub: fore along the heading, down below it, axial along the axle toward the lower shoulder. The "most" columns are
the largest over the window's steps. Sideways N is the ground's force along x on the corner (signed mean); negative x is to
the right, as the commanded turn is a right turn, so the ground pushes the corner toward the inside of the turn. Manifold N
mean is Box3D's own force estimate from the manifolds' total normal impulses, shown to check the method of the vertical
column against, not to be read as a force. Heading offset is the steering angle's mean from its target, swing its range over
the window. Every row is one run, one sample.

| scenario | input | wheel | m/s | loaded points mean | loaded points most | touching points most | fore mm | down mm | axial mm | axial range over window mm | axial step span mm | unloaded steps | sideways N mean | sideways N most | vertical N mean | vertical N most | manifold N mean | heading offset deg | heading swing deg | steering torque N m | hub rise peak mm | hub rise last mm |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| steered | 16.5 | sphere | 5 | 1.00 | 1 | 1 | 0.0 | 372.6 | 2.5 | 0.0 | 0.0 | 0 of 180 | -2085.9 | 2087.5 | 4137.4 | 4140.3 | 4624.7 | 0.02 | 0.00 | 3.8 | 0.0 | 0.0 |
| steered | 33.0 | sphere | 5 | 1.00 | 1 | 1 | -0.0 | 373.2 | 3.0 | 0.0 | 0.0 | 0 of 180 | -2383.5 | 2386.2 | 4137.4 | 4143.8 | 4567.0 | 0.01 | 0.00 | 0.4 | 0.0 | -0.0 |
| steered | 16.5 | sphere | 12 | 1.00 | 1 | 1 | -0.0 | 366.3 | 1.6 | 0.0 | 0.0 | 0 of 180 | -2523.8 | 2525.9 | 4137.4 | 4143.5 | 5025.8 | -0.02 | 0.00 | 70.4 | 0.0 | 0.0 |
| steered | 33.0 | sphere | 12 | 1.00 | 1 | 1 | 0.0 | 366.9 | 1.9 | 0.0 | 0.0 | 0 of 180 | -2683.2 | 2686.7 | 4137.4 | 4142.6 | 5055.3 | -0.03 | 0.00 | 72.5 | 0.0 | -0.0 |
| steered | 16.5 | capsule along the axle | 5 | 2.00 | 2 | 2 | 0.0 | 372.7 | -14.5 | 187.5 | 187.5 | 0 of 180 | -1805.8 | 1805.9 | 4137.4 | 4137.4 | 4743.8 | 0.62 | 0.00 | 29.2 | 0.0 | -0.0 |
| steered | 33.0 | capsule along the axle | 5 | 2.00 | 2 | 2 | 0.0 | 373.4 | 10.3 | 187.5 | 187.5 | 0 of 180 | -2403.1 | 2403.2 | 4137.4 | 4137.4 | 4604.8 | 1.49 | 0.00 | 98.3 | 0.0 | -0.0 |
| steered | 16.5 | capsule along the axle | 12 | 2.00 | 2 | 2 | 0.0 | 367.1 | -6.9 | 187.5 | 187.5 | 0 of 180 | -2371.4 | 2371.4 | 4137.4 | 4137.4 | 5104.9 | 0.19 | 0.00 | 56.4 | 0.0 | 0.0 |
| steered | 33.0 | capsule along the axle | 12 | 2.00 | 2 | 2 | 0.0 | 368.2 | -10.3 | 187.5 | 187.5 | 0 of 180 | -2687.2 | 2687.2 | 4137.4 | 4137.4 | 5071.5 | 0.05 | 0.00 | 72.2 | 0.0 | -0.0 |
| leaning | 3.4 | sphere | 5 | 1.00 | 1 | 1 | 0.0 | 372.4 | 22.1 | 0.0 | 0.0 | 0 of 180 | 11.0 | 11.1 | 4137.4 | 4140.0 | 4639.7 | -0.00 | 0.00 | 0.0 | 0.0 | -0.0 |
| leaning | 30.0 | sphere | 5 | 1.00 | 1 | 1 | 0.0 | 372.4 | 186.1 | 0.0 | 0.0 | 0 of 180 | 100.8 | 101.2 | 4137.4 | 4140.5 | 4669.2 | -0.00 | 0.00 | 0.4 | 0.0 | -0.0 |
| leaning | 3.4 | sphere | 12 | 1.00 | 1 | 1 | 0.0 | 366.1 | 21.7 | 0.0 | 0.0 | 0 of 180 | 0.1 | 0.2 | 4137.4 | 4142.6 | 5015.4 | 0.00 | 0.00 | 0.0 | 0.0 | -0.0 |
| leaning | 30.0 | sphere | 12 | 1.00 | 1 | 1 | 0.0 | 366.3 | 183.1 | 0.0 | 0.0 | 0 of 180 | 11.0 | 11.7 | 4137.4 | 4147.1 | 5093.8 | 0.00 | 0.00 | 0.2 | 0.0 | -0.0 |
| leaning | 3.4 | capsule along the axle | 5 | 1.00 | 1 | 2 | 0.0 | 377.2 | 112.8 | 0.0 | 0.0 | 0 of 180 | 624.0 | 624.0 | 4137.4 | 4137.4 | 4613.6 | 4.54 | 0.00 | 325.8 | 0.0 | 0.0 |
| leaning | 30.0 | capsule along the axle | 5 | 1.00 | 1 | 2 | -0.0 | 418.8 | 278.2 | 0.0 | 0.0 | 0 of 180 | 7.2 | 7.3 | 4137.4 | 4137.5 | 4658.0 | 0.07 | 0.00 | 8.0 | 0.0 | -0.0 |
| leaning | 3.4 | capsule along the axle | 12 | 2.00 | 2 | 2 | -0.0 | 368.5 | 41.7 | 187.2 | 187.2 | 0 of 180 | 671.7 | 671.7 | 4137.4 | 4137.4 | 5233.4 | 4.34 | 0.00 | 134.0 | 0.0 | 0.0 |
| leaning | 30.0 | capsule along the axle | 12 | 1.00 | 1 | 2 | 0.0 | 411.6 | 274.0 | 0.0 | 0.0 | 0 of 180 | 55.4 | 55.4 | 4137.4 | 4137.4 | 5142.2 | 0.36 | 0.00 | 60.9 | 0.0 | -0.0 |
| kerb | 100 | sphere | 3 | 1.01 | 2 | 2 | 8.1 | 371.7 | -0.0 | 0.0 | 0.0 | 6 of 120 | -0.0 | 0.0 | 4137.4 | 15708.2 | 4416.0 | -0.00 | 0.00 | 0.0 | 108.1 | 100.0 |
| kerb | 200 | sphere | 15 | 1.00 | 1 | 2 | 5.8 | 357.3 | 0.0 | 0.0 | 0.0 | 61 of 120 | -0.0 | 0.1 | 4152.1 | 138697.9 | 6302.7 | -0.00 | 0.00 | 0.0 | 1367.7 | 200.7 |
| kerb | 250 | sphere | 8 | 1.00 | 1 | 2 | 11.7 | 361.4 | 0.0 | 0.0 | 0.0 | 64 of 120 | -0.0 | 0.1 | 4178.5 | 90724.3 | 6148.2 | -0.00 | 0.00 | 0.0 | 1528.9 | 253.0 |
| kerb | 100 | capsule along the axle | 3 | 1.97 | 3 | 3 | 8.0 | 371.7 | -7.3 | 207.7 | 192.3 | 7 of 120 | 158.8 | 3591.2 | 4137.5 | 14770.1 | 4442.8 | 0.63 | 5.45 | 889.3 | 109.8 | 100.0 |
| kerb | 200 | capsule along the axle | 15 | 1.97 | 2 | 3 | 6.7 | 357.4 | -25.9 | 269.8 | 187.5 | 60 of 120 | 496.6 | 42509.0 | 4146.4 | 84168.9 | 6020.6 | -0.03 | 37.24 | 1500.0 | 1338.9 | 201.0 |
| kerb | 250 | capsule along the axle | 8 | 1.97 | 3 | 3 | 12.7 | 360.6 | -37.5 | 313.5 | 190.5 | 42 of 120 | 132.6 | 20735.8 | 4133.8 | 43456.8 | 5947.3 | 0.55 | 31.79 | 1500.0 | 765.6 | 249.8 |

Checks at the commit: the 12 wheel_contact tests pass (the original 6 rows are identical to the run before this change);
`physics/box3d.sh test`, `tools/pomar test src`, `tools/check`, `tools/pomar fmt src` and `dp check` clean (counts in the
pull request).

Against the criteria:
- Steered, leaning and kerb scenes measured for both shapes: 11 scenes x 2 shapes = 22 rows above.
- The figures that tell them apart (contact count and position, lateral force, swing, unloaded steps) are columns of the one
  table, each printed by the test from the run; the tests assert only what the geometry and friction require (the ground
  carries the weight within 1 percent, sideways force within Coulomb's limit, the sphere has one point at R sin(lean), the
  capsule two spanning its axis when steered and the lower end's centre at 30 degrees, a kerb leaves the hub its height higher).
- Inputs and geometry are stated from the rig's spec and DESIGN above, with the source of each.
- The Harvest holds a line for each finding. The pull request's merge is the astra review's.
- Merged as 627f52d (PR #30) after astra review and re-review 2; CI green

## Harvest
- [x] learning (L-WVU5KX7JYKP4RVSK): The figures are of a constrained rig (sideways and forward velocity reset every step, see Notes) and each is one run: they compare the shapes with each other, and the hub-rise peaks over a kerb are launches of this rig, not predictions for a vehicle.
- [x] learning (L-WVU5KX7JYKP4RVSK): Steered on flat ground the sphere bears on 1 point on the centre line (axial 2 to 3 mm) and the capsule on 2, spanning the whole 187.5 mm axis, 0 unloaded steps for both; the lateral force is the friction limit's neighbourhood for both (2086 to 2683 N against mu N = 3206 N), the capsule's 13 percent lower at 16.5 degrees and 5 m/s (1806 N against 2086 N), 6 percent lower at 16.5 degrees and 12 m/s, and equal at 33 degrees and 12 m/s.
- [x] learning (L-WVU5KX7JYKP4RVSK): A steered capsule's steering angle sits off its target (0.62 and 1.49 degrees at 5 m/s, 0.19 and 0.05 at 12; up to 98 N m of torque) where the sphere's does not (0.01 to 0.03 degrees, at most 72 N m); neither swings (0.00 degrees) over 3 s. What the capsule's two points do to slip is not measured.
- [x] learning (L-WVU5KX7JYKP4RVSK): Leaning, the sphere's contact moves along the axle as R sin(lean) (22 mm at 3.4 degrees, 183 to 186 mm at 30) and stays one point. The capsule's depends on speed at 3.4 degrees: at 5 m/s one loaded point at the lower end, 113 mm; at 12 m/s two points, mean 42 mm over a 187 mm span. At 30 degrees it is one point on the lower end at both speeds, 278 and 274 mm (the half axis plus R sin(lean) is 281 mm). So at W5.3's body roll the capsule sits on the edge between a point and a line.
- [x] learning (L-WVU5KX7JYKP4RVSK): At W5.3's body roll of 3.4 degrees a capsule rolling straight pushes the corner sideways with 624 N at 5 m/s and 672 N at 12 m/s (15 to 16 percent of the 4137 N weight) and its steering angle sits 4.3 to 4.5 degrees off its target (134 to 326 N m); the sphere pushes 11 and 0.1 N and does not move it. At 30 degrees the order depends on speed: at 5 m/s the capsule pushes 7 N and the sphere 101 N, at 12 m/s the capsule 55 N and the sphere 11 N. A capsule leaned a few degrees is a source of sideways force and steering offset that a sphere is not.
- [x] learning (L-WVU5KX7JYKP4RVSK): Across a perpendicular kerb both shapes end on it (the hub ends the kerb's height higher) and are unloaded for about the same share of the window at 3 and 15 m/s (6 and 7 of 120, 61 and 60 of 120). At 8 m/s over 0.25 m they differ: the capsule's hub peaks at 766 mm and it is unloaded for 42 steps, the sphere's at 1529 mm and 64 steps. At 15 m/s the peaks are 1339 mm (capsule) and 1368 mm (sphere), at 3 m/s 110 and 108 mm. One run each, rig launches, a sample (L-WFOG3RBA623MJPET): the capsule's shorter launch at 8 m/s is a measured difference whose cause is not found.
- [x] learning (L-WVU5KX7JYKP4RVSK): Over a kerb the capsule bears on up to 3 points, its axial range over the window 208 to 314 mm (the extrema across all loaded contacts and all steps, ground and kerb pooled, which the caps' 375 mm radius allows beyond the 187.5 mm axis, so not a simultaneous contact width; the most that one step's loaded points were apart is 187.5 to 192.3 mm, the axis's length), and it is yawed by the kerb (steering swing 5.5 degrees at 3 m/s, 37.2 at 15 m/s, 31.8 at 8 m/s) with its steering spring at the 1500 N m cap at 8 and 15 m/s, taking 3.6 to 42.5 kN sideways at most; the sphere takes none (0.0 to 0.1 N, no swing). A kerb the sphere crosses straight turns a capsule wheel, unless the steering holds it.
- [x] learning (L-F272W4QSGCMJO3ZU): Box3D's manifold impulses are not a force reading on this rig: the last sub-step's normal and friction impulses read 0 in most steps, and Box3D's own estimate from the total normal impulses is the table's "manifold N mean", 10.4 to 26.5 percent over the weight on the flat scenes (4567 to 5233 N against 4137 N; L-4SYBZW43ILVQBVHL says the total sums two passes). The corner's change of momentum less gravity's impulse reads the weight exactly (4137.4 N) and is the method for a later force figure.
- [x] backlog (B-TVNLGQYJ7FBJJFPU): A perpendicular kerb shows the shapes differ in yaw, launch and unloading at 8 m/s; it cannot say more, and the seam, the angled kerb and a sideways load stay unmeasured (B-JETGA72UN3PLAQKL).
- [x] decision (D-LLHROFU57NHCBAB3, lead's call: the sphere stays): W's wheel contact shape between sphere and capsule: the capsule's costs in these runs are a sideways force and steering offset at 3.4 degrees of roll, yaw over a kerb and a steering offset when steered; its differences that may be gains or costs are a contact line along the axle (2 points when steered) and, at 8 m/s over 0.25 m, a lower hub peak and fewer unloaded steps than the sphere (single runs, rig launches); the sphere's figures are the ones DESIGN justified from W10's coast. Owner and W decide; this unit changed no wheel shape.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 rig extended with a layout (lean, kerb, free sideways); 11 scenes measured for both shapes; Purpose, Scope, Context, Evidence and Harvest filled
- 2026-12-16 astra review: contacts read in the frame at the step's start, table regenerated (capsule kerb fore, axial, span moved), manifold column added, Notes and Harvest corrected
- 2026-12-16 astra re-review 2: velocity-reset wording exact, axial range over window and axial step span as two columns, anchor recycling noted
- 2026-12-16 merged as 627f52d; harvested; sphere stays (D-LLHROFU57NHCBAB3)
- 2026-12-16 phase execute → finalize
