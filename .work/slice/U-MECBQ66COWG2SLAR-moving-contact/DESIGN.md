# Design

## Problem
Everything the 4x4 has met so far is static or kinematic. S5c proves contact with things that move back:
- the loose props on the prop yard: 12 cones of 3 kg, 5 crates of 25 kg and 3 blocks of 150 kg (D-YSJDWFH3TAOY6YOA);
- a second 4x4 that hits and is hit, on scripted input through the same `command::Command` boundary as the player's (D-F3G7J4PTL2L7V7IN, D-ZAA42NSQAI672DDV).

Two facts set most of the risk:
- Box3D runs collision once per step (240 Hz here). Between steps it sweeps only two cases: a body against static ones, and a bullet against non-bullet bodies, dynamic and kinematic included (solver.c:543–548). Two cars can therefore close by a whole step's travel before either sees the other.
- The chassis is 742 boxes, some only 4 mm thick.

## Approach

### The shipped contact configuration
A sim-level module sets this up on each vehicle after `car::create`, and on the course after `course_world` has built it. car.goose stays as it is.

| shape | category | meets |
|---|---|---|
| course shapes: elements, the paved regions' shared mesh (built with the default `ShapeDef {}` at course_world.goose:152), targets, props, and the tests' grounds | WORLD | WORLD, DETAIL, WHEEL |
| chassis detail boxes | DETAIL | WORLD |
| chassis contact hull | HULL | HULL |
| wheels | WHEEL | WORLD |

- Box3D's default category is every bit. So every course shape must carry WORLD explicitly, the paved mesh included; otherwise the hull meets the ground. With the course left on the default, the hull met the ground 1,300 times in a side hit at 10 m/s.
- **The chassis is a bullet.** It sweeps against the props, which are dynamic non-bullets, so it stops at a prop instead of advancing a step into it. Without it, 10 of 18 prop runs left a chassis box corner inside the prop (P2b). Bullet against bullet has no sweep, which is why two cars need the hull.
- **Two vehicles meet only hull against hull.** Wheels meet the world, props included, and nothing of another car.
  - When wheels also met hulls and wheels, a glancing pass at 15 against 15 m/s stopped a front wheel against the other car's hull, and the wheel joint let its hub 41.5 mm off its line: past the joints' 30 mm peak bound (C5). With wheels meeting only the world, the same pass peaks at 1.3 mm.
  - The cost is visual. A tyre reaches 30 mm past its own hull's widest point at the sides, and below the hull's floor (0.19 m above the ground). Another car can therefore show inside that part of a tyre, and a car cannot climb onto another on its wheels; it rides on its hull.
- **The contact hull** is the only part of a chassis that another vehicle meets.
  - It is one convex hull of the chassis boxes' corners.
  - Box3D caps a hull at 128 faces. The full hull has 133, so it is reduced to 40 vertices.
  - The reduction cuts corners: the worst box corner lies 24.9 mm outside it. So the hull is grown by 1.03 about its box centre, which leaves the worst corner 0.95 mm outside.
  - It is massless: density 0 and `update_body_mass` false. The chassis's mass, local centre and inertia were checked unchanged, bit for bit.
  - Its friction is the chassis's own, from tuning (`vehicle.chassis_friction`, 0.5).
  - The world mixes friction by multiplying (`sim::FRICTION_MIXING`). So two hulls grip at 0.25. The hull meets no course shape; a car on its side or roof rests on its detail chassis.
- The whole configuration is checked on a paved crossing at 30 m/s across the arena. The end speed was identical with and without it (29.486 m/s), all four wheels stayed grounded, and the hull touched nothing. Bullet, hull and filters together double the step's cost there; the probe did not separate their shares (see Cost).

### A Box3D fix comes first
Box3D's hull collider can lose a deep contact between two hulls, and with it the hull's purpose.
- **The defect.** `b3CollideHulls` (convex_manifold.c, the cached face-axis branches near lines 1863–1937) reuses last step's reference face when the clipped points' separation has moved less than the linear slop. It has already found the deepest vertex along that face's normal, but it never compares it. So while the clipped points stay near zero, another vertex can sink, and the solver never sees it.
- **What it did.** In the side hit at 10 m/s on the front axle, the manifold held 4 points at about 0 mm for 15 steps while the hulls' overlap along its normal grew from 0.9 to 72.5 mm. The manifold then re-formed at 71.9 mm. In the centred side hit at 5 m/s struck on its left, the manifold reported about 2 mm while the hulls overlapped 12 to 18.6 mm.
- **The fix.** Both cached face branches also require the deepest vertex to be no more than the slop below the clipped points. Otherwise they fall through to the full separating-axis search. The edge-pair branches were given the same check in the scratch build; that made no measured difference.
- **Measured with the fix.** The front-axle hit's worst overlap fell to 4.3 mm (manifold 6.9 mm). The side hit at 5 m/s fell to 0 mm.
- **How it lands.** The change goes to goose_physics. darg's pin then moves to its full commit hash as a change of its own, with the suite green (D-23IZ7YJAH4XQ4H5O), before any S5c code step. C4 below kills its absence.

### Props under the car
No new mechanism: the props exist, and S5c adds the bullet chassis and the gates.

What running over a cone does:
- centred, it is pushed ahead and carried under the front overhang;
- on the wheel line at 10 to 20 m/s, it is knocked ahead and aside;
- at 30 m/s, the wheel climbs it, and it is thrown aside, with no launch.

### More than one vehicle
- **The list.** `sim::Vehicle { car, start, chassis_pose, wheel_poses, reverse_latch }` replaces `sim::Sim`'s `car`, `start` and pose fields. This is `sim::Sim.car`; the test rig's `scenario::Scenario.car` is a different thing and stays as it is. S5a's reverse latch is sim's state (S5a PLAN step 6), so it moves onto `Vehicle`. The gearbox (S5a step 5) and the transfer case's range (S5b R10) are the car's own state and stay in each `car::Car`; `Vehicle` holds no second copy. `Sim` holds `vehicles: Vehicle[..MAX_VEHICLES]`, vehicle 0 is the player's, and `sim::player(s)` names it. `MAX_VEHICLES = 4` is a mechanism limit; the capacity is fixed because the list cannot be the struct's last field, which is `bodies`.
- **Construction.** `sim::create` takes the start indices, player first, and builds every vehicle before the course bodies. A one-vehicle world therefore keeps today's body order and trajectories. It refuses:
  - zero vehicles, or more than `MAX_VEHICLES`;
  - a start index out of range;
  - a duplicate start;
  - two starts whose envelopes (`course.envelope`, placed at each start) overlap.
- **Stepping.** `sim::step(s, cmds: const command::Command[:])` takes one command per vehicle and aborts on a count mismatch. The single-command form goes, so no call can leave a vehicle undriven by accident. Each vehicle's controls read its own command, its own latch and its own car's speed. S5b's per-step checks run per car:
  - the airborne inhibit, from that car's own wheel contact, freezes that car's shift countdown only (S5b R8);
  - S5a's explicit inhibit stays a separate reason from the airborne one, and a landing clears only the airborne one;
  - a range request is accepted or refused per car (S5b R10: crawling below 0.995 m/s, not shifting, not inhibited), and the refusal is published per car.
- **Reset is the world's.** Any command with `reset` set restores, in that step, before that step's controls:
  - every vehicle to its start, its car's gearbox in 1st with no shift and the inhibits cleared, and its range high (S5a step 5, S5b R7 and R10), with a refused range request's indication published as S5b does for one car;
  - every vehicle's reverse latch cleared, so a vehicle whose command holds the brake on the reset step re-enters reverse from rest in that same step, as S5a step 6 has it for one car;
  - every prop to its place;
  - every pose history, settled.

  It keeps the course tick and the targets, which move on their paths as today. A multi-step frame's reset reaches only its first step (S5a step 6), so a reset is always the first step of a frame. Scripts never set `reset`, so only the player's input resets. A per-vehicle reset only matters with several players.
- **Body identity.** `sim::owner(s, body) -> Owner { kind: Vehicle | Element | Target | Prop, index, part }` looks a body up by id. A vehicle's part is its chassis or wheel i. A paved region's shared mesh body answers with its first member element, the one `course_world` names it after, so that body has one identity. Body `user_data` would be a second record of what sim already knows. `wheel::read` keeps counting any contact other than its own chassis as ground; a wheel resting on a prop or on another car's hull is being supported.
- All vehicles share the player's rig and chassis. A rival with a blueprint of its own is B-XEEGLPHZWN2XK66L.

### The rival's input
The rival is driven from the input side, like a scripted player. The simulation sees only commands.
- **The counter.** `darg` holds one step counter, shared by every rival, counted from the last reset. The step that carries the reset is step 0: on it, each rival gets its script's frame-0 command, exactly as on a fresh start's first step. Since a reset is always a frame's first step, the steps after it in that frame are 1, 2, and so on. So a rival's commands after a reset are the same sequence as after a fresh start.
- **One-shot requests.** A script holds a command for whole segments, so a range request (S5b's `change_range`) held over a segment would ask on every step. The rival driver keeps, per rival, the same edge S5b R10 keeps for the player, through the helper S5b shares with reset. A request is raised when the script's value turns on. It is carried over display frames that run no step, and over script frames that get no step of their own. It is spent on the first step that delivers it, so a multi-step frame delivers it once. A reset clears a pending request.
- **Step to frame.** A rival's frame for step k is the one `stepper::paced` would be on at its script's own `frame_hz`: the largest f with `steps_by(f) ≤ k`, which equals ((k + 1) · frame_hz − 1) / step_hz in whole numbers. This agrees with `stepper::paced` over 1,000 frames at 240/60, 240/100, 240/144 and 240/50. At 240/100, frame 0 covers 2 steps.
- **The script.** `script::looped_command_at` wraps the frame modulo the script's length.
- **Tuning.** `tuning.json` gains `"rivals": []`, a list of `{ "start", "script" }`. The shipped file lists none, so every existing test, screenshot and S5a measurement keeps one vehicle. At load, tuning refuses:
  - a start that names no course start, or that is the player's or another rival's;
  - a script that cannot be read, or whose length is under one frame (`script::parse` accepts an empty segment list today);
  - more than `MAX_VEHICLES − 1` rivals.
- **Reloads.** A refused F5 reload keeps the running world and shows why. A scripted player run keeps ignoring F5 and the reset key, as today.
- **Content.**
  - The override `content/yard.tuning.json` puts the player on `s5c_yard`, and one rival on a new start `s5c_yard_rival` at (−190, 0.02, −20), south of the props, with `content/scripts/yard_rival.json`.
  - The script runs throttle 0.3 and steer 0.7 for 5 s, then handbrake with steer 0.7 for 3 s. It stops with the handbrake because the brake pedal reverses below 1 m/s (D-FPHPJDPBSYO2GXX2).
  - Each loop ends at rest, so the path is one rigid motion repeated: a 139.1° turn and a 13.454 m move per loop. From loop 2 on, measured against loop 2, both repeat to within 0.03° and 1.2 mm over 60 loops. That makes it a rotation about a fixed point, so the rival orbits on a circle of 7.18 m radius instead of drifting. Loop 1 starts from the spawn's settling and differs from loop 2 by up to 60.5 mm.

### View, overlay, camera
- The vehicle library is uploaded once per drive. Each vehicle adds its parts, and each part keeps its vehicle's index.
- The rival's parts are tinted by `look.json`'s new `rival_tint`, which multiplies their colours.
- The follow camera stays on the player.
- The overlay gains one line per rival, with its speed and its distance from the player.
- `render_check` follows the same rule.

## Gates
Every gate runs at the game's step: `scenario::the_games()`, 240 Hz with 8 sub-steps. Sleep and continuous collision are on, as `sim::world_def` sets them, with friction mixed by multiplying. The props, the materials and the vehicles come from the shipped content, built by `sim::create` in the shipped configuration above. Every gate is checked on every step of every run it lists.

### Engagement
A gate counts only on a run that engaged:
- the contact impulse is positive;
- the prop, or in a pair each car, changed speed by at least 0.5 m/s;
- every sample is finite;
- the control or baseline it is compared with is finite.

Every measured run engaged. The smallest speed change was the struck car in a side hit at 5 m/s, 1.81 m/s. The run with the hull disabled did not engage, so the suite fails it.

Measurements below were taken with the Box3D fix in a scratch build, except where a row says stock.

### Props
The car coasts at 10, 20 and 30 m/s into one prop at rest. It strikes on the centre line and on the wheel line (x = half track 0.743, or 0.8 for the block), for the cone, the crate and the block: 18 runs of 3 s each.

| gate | bound | source | measured |
|---|---|---|---|
| P1 finite | every body finite every step: positions, orientations, linear and angular velocities, and the wheels' spin | the standing finiteness rule | all finite |
| P2a no tunnelling | no prop passes through a chassis box. Per step, with the prop's vertices in each box's frame: apart before and after, a prop wholly beyond one face before and wholly beyond the opposite face after, whose swept hull meets the box, has tunnelled. Overlapping, the face the prop would leave by least is recorded on entry; if it flips to the opposite face, the prop has tunnelled. Boxes are taken at full size, each half extent clamped at 0.05 mm, so a 4 mm box keeps a mid-plane | a prop that crosses a box has gone through the car's skin. Crossing is a change of side, not a depth, so it holds for boxes of any thickness | 0 in all 18 runs. A fixture proves the detector on 12 cases, each as expected: a cube sweeping through a 4 mm box in one step, and 10 mm from its end; a bar crossing it edge on edge with no vertex inside; a flat 4 mm plate pushed 4.5 mm in, past the pair's mid-plane. Not counted: a 4 mm plate 3 mm in; a cube 1.5, 1.9 and 2.1 mm into a 4 mm box; a cube 60 and 300 mm into a 0.5 m box, nearer its entry face; a cube sliding along a box's top 1 mm in |
| P2b no chassis corner in a prop | on every step, no corner of any chassis box lies inside the prop, by the prop shape's closest point: from geometry, not from reported contact | the bullet's purpose. Without a sweep, the chassis advances a whole step into a prop at rest before contact acts | bullet on: 0 in all 18 runs. Bullet off: 10 of the 18 runs fail, up to 149 corner-steps (crate, 10 m/s, wheel line). Reported, not gated: the deepest contact the solver saw was 65.7 mm (crate, 30 m/s, centred, a corner of the crate under the front lip); without the bullet, cones reached 109.8 mm |
| P3 no throw | along the first contact step's manifold normal, the prop's speed after that step ≤ (1 + e) times the contact-point closing speed, plus 3 m/s. e is the larger of the chassis's and the prop's restitution (Box3D mixes by max): 0.1 for the cone, 0.05 for the crate and block | one impact with restitution e. Box3D also pushes an overlap out at up to its contact speed, 3 m/s (`b3WorldDef.contactSpeed`, the world default) | every run within it. Against (1 + e) × closing alone, the worst is 1.015 (crate, 20 m/s, centred), which only the push-out allows; cones 0.35. Peak prop speed over car speed is reported, behavioural: up to 1.131 (cone, 20 m/s, wheel line), where the tyre's tread moves faster than the car |
| P4 no launch | the prop's `world_center` never rises more than 1.22 m above its rest height | the bonnet's top, from the chassis boxes ahead of the front axle | 0.483 m (block, 30 m/s, centred) |
| P5 Coulomb | over each contact pulse, the car and prop together change horizontal momentum by at most μ (M g Δt + ΔP_y). ΔP_y is their vertical momentum change; an episode still open at the run's end is closed there. μ is the largest product of the ground's friction with the friction of a shape touching it in that run, read from the active materials. As in C2, S5a's drag is disabled in these worlds, or its impulse subtracted | the ground is the only outside body, and its friction is at most μ times its normal impulse. The fixture asserts that: every run counts contacts with any non-static body other than the car and prop, and ground contacts whose normal is off vertical, and needs both 0 | both fixture counts 0 in every run; μ = 0.6975 (yard 0.9 × tyre 0.775). Worst 0.681 of the bound (block, 30 m/s, wheel line). First-pulse exchange, prop gain over the car's loss against a run without the prop, 0.567 to 0.944: reported |
| P6 struck | contact impulse > 0, and the prop ends ahead of its start along the car's travel | a prop the car meets is moved along | all; the smallest move was 14.66 m |
| P7 energy | the car and prop's mechanical energy, the suspension springs' stored energy included, never above its value at first touch | coasting; contacts only dissipate | never rose. Smallest drop after touch 94.8 J |

### Car pairs
Both cars coast on the arena, ground friction 0.9. Each run has a 3 s impact window, 3 s of settling, then 3 s of recovery, in which the striker holds the brake (reverse engages below 1 m/s, D-FPHPJDPBSYO2GXX2) and the struck car coasts. There are 19 scenarios:
- head-on: 10 + 10 and 20 + 20;
- rear: 15 into 0, and 30 into 5;
- side, at 90°, into a stopped car: centred at 5, 6, 7, 8, 10 and 15 m/s struck on its left; centred at 5, 6, 7, 8 and 10 m/s struck on its right; and 10 m/s on its front axle;
- glancing: 15 against 15 overlapping 0.2 m; 20 into 0 at 15° overlapping 0.5 m; 20 into 0 at 20°, offset 1.2 m.

A **pulse** is a maximal run of consecutive steps on which the two hulls share a manifold point that is touching: a positive normal impulse, or a negative separation. A step without one ends it.

| gate | bound | source | measured (hull 40 × 1.03) |
|---|---|---|---|
| C1 finite | every body of both cars finite every step: positions, orientations, velocities, the wheels' spin | the standing finiteness rule | all finite |
| C2 Coulomb | over each contact pulse, the pair changes horizontal momentum by at most μ (M g Δt + ΔP_y), μ = 0.9 × 0.775; episodes still open at the end are closed there. S5a's drag is disabled in these worlds, or its impulse subtracted | as P5. Hull against hull is internal to the pair | worst 0.945 of the bound (glancing 20° offset 1.2), then 0.882 (side 15). Head-on 10 + 10: ΔP 893 N s in 49.4 kN s of contact impulse |
| C3 energy | the pair's mechanical energy, springs included, never above its value at first touch, on every step through settling | coasting; chassis restitution 0 | always fell. Smallest drop 7.0 kJ (side 5) |
| C4 overlap | on every step of every pulse, the hulls' deepest manifold overlap ≤ V · Δt + slop. V = \|v_a − v_b\| + \|ω_a\| r_a + \|ω_b\| r_b, from both chassis's velocities at the start and at the end of the pulse's first step, whichever is larger; r is a chassis's reach, its farthest box corner from its centre of mass. V is fixed when the pulse opens, so a later impact inside the pulse cannot enlarge it. Δt is the 240 Hz step; slop is Box3D's linear slop, 5 mm | collision runs once per step, so between two looks no point of one hull can move toward the other by more than V · Δt. No credit is taken for Box3D's 20 mm speculative margin: it acts only at the manifold's at most 4 points, clipped from one reference face, and a feature off them has no constraint. In side 7 struck on its left, pulse 7 opened at 6.17 mm after 10 steps of 4 speculative points at or above 0 mm, at V = 1.10 m/s, which allows 4.6 mm in that step; that is consistent with a corner the manifold did not hold | with the fix: every pulse of all 19 scenarios and the variants within it. Smallest margins: 3.4 mm (side 7 struck on its left, 6.17 against 9.58 mm), 4.8 mm (side 10 struck on its right). Every first pulse passes. Deepest first pulses: glancing 15°, 57.6 mm against 88.2; rear 30 into 5, 48.9 against 109.1; head-on 10 + 10, 40.7 against 87.8. Stock Box3D fails it in 4 scenarios, always in a later pulse: front axle 71.9 mm against 47.9; side 10 struck on its left 30.1 against 28.8; side 5 struck on its left 20.5 against 17.2; side 6 struck on its right 27.6 against 9.0. The overlap along the manifold normal, from the hulls' own vertices, is reported beside it: an upper bound on the depth, and the evidence for the defect |
| C5 joints | every hub's error from its joint line ≤ 30 mm on every step, and ≤ 5 mm at the settle boundary | the landing gates' peak and settled joint bounds (landing_tests) | peak 18.0 mm (side 15), otherwise ≤ 9.2 mm; settled ≤ 1.49 mm |
| C6 separation | at the end of recovery, the cars are not touching | no locked or wedged pair | every scenario separated |
| C7 upright | every struck car settles with lean < 5°, except the scenarios the owner's answer to question 3 lists | the owner's call on side-impact rollover | upright: head-on, rear, glancing (≤ 0.6°); centred side hits at 5 and 6 m/s from both sides, and at 7 m/s struck on its right. Rolled onto its side (93.7°): centred at 7 m/s struck on its left, 8 and 10 from both sides; front axle (93.6°); 15 onto its roof (179.3°) |
| C8 hull meets no course shape | zero hull contacts with WORLD shapes in every run | the filter matrix | 0 in every run |

Not gated, reported: overlap persisting from step 12 of a pulse on. A solver-decay bound for it does not hold here, since the cars keep pressing through a pulse. The worst was 28.9 mm (head-on 10 + 10), well inside that pulse's C4 bound of 87.7 mm.

### Why side hits roll the struck car
Measured in each centred side hit:
- **The contact.** It acts 0.21 to 0.39 m above the struck car's centre of mass.
- **Measured peak roll energies.** The struck chassis's measured peak roll kinetic energy was 0.90 kJ at 5 m/s, 1.46 at 6, 1.95 at 7 struck on its left and 1.98 on its right, 2.50 and 2.58 at 8, 3.87 and 3.97 at 10, and 10.4 at 15; 2.88 kJ on the front axle. Tipping it from rest onto its side takes 5.5 kJ of potential energy, so in every hit below 15 m/s the impact alone did not carry the energy to tip it.
- **The contact keeps pushing.** The roll impulse from the car-to-car contact keeps growing after first touch: at 8 m/s struck on its left, from 3.0 to 5.1 kN m s while the lean reaches about 45°.
- **The rest.** The struck car's roll momentum change less the car-to-car contact's part is what its wheels, tyres and suspension did. It opposes the roll, by 1.5 to 4.3 kN m s. The probe did not separate tyre friction within it; wheel support comes from each step's last sub-step force.
- **What that is consistent with.** The striker's hull pressing high on the struck car while the car slides on its tyres. With tyre friction 0.4 the 10 m/s hit stays upright (peak lean 0.02°), so tyre grip matters to the outcome; with hull friction 0 it still rolls.
- **Where it changes.** At 7 m/s it rolled when struck on its left and not on its right; at 8 and 10 m/s from both sides; at 5 and 6 m/s from neither.
- **No recovery after a roll.** S5b's recovery is a manual reset.

### Mutations
Each is run against the finished gates. The table gives the gate that kills it, and the design probe's measured evidence for it.

| mutation | killed by | evidence |
|---|---|---|
| bullet off | P2b | 10 of 18 prop runs left a chassis corner inside the prop, up to 149 corner-steps. P2a does not see it: nothing tunnelled without the bullet either |
| the Box3D fix absent (stock pin) | C4 | 4 scenarios fail, front axle by 24 mm |
| wheels meet hulls and wheels | C5 | glancing 15 against 15: a hub 41.5 mm off its line (C2 also failed, 6.8 of its bound) |
| detail boxes meet each other | the filter-matrix test | no pair gate sees it: rear 30 into 5 gave the same numbers, as the hull keeps the boxes apart |
| course shapes, or the paved mesh, on the default category | the filter-matrix test and C8 | the hull met the ground 1,300 times (side 10) |
| HULL disabled | engagement | head-on 10 + 10 never engaged: wheels meet only the world, and detail boxes meet no other car |
| no hull, no filters, no bullet (today) | C6 | rear 30 into 5: the cars stayed locked together after recovery, with 34,191 detail-box contacts |
| one reverse latch shared by the vehicles | the latch test (S2) | — |
| two vehicles' commands swapped | S2 | — |
| the rival's counter not restarted on a reset | the reset test (S3) | — |
| props not reset | S3 | — |

### The rest
- S1: a one-vehicle world steps exactly as before, and the existing suite stays green with its bounds unchanged.
- S2: each vehicle obeys only its own command, and keeps its own latch.
- S2b, per car, with two cars stepping in one world:
  - one car airborne and one grounded, both mid-shift: the airborne car's countdown freezes while the grounded one's advances;
  - a range request accepted for one car and refused for the other (one crawling, one too fast), each car's refusal published as its own;
  - S5a's explicit inhibit set on one car while the other is airborne: the landing clears only the airborne reason.
- S3: a reset restores every vehicle, every prop, the pose histories and the rival's counter, and keeps the tick and the targets. Every car comes back in high range with its refused request's indication published, and in 1st with no shift. A brake held on the reset step re-enters reverse from rest for each car that holds it. It is tested mid-script, mid-shift, on the first step of a multi-step frame, and with different commands per vehicle.
- S4, the rival's commands, on the actual sequence through `darg`'s driver:
  - after a reset, the reset step is step 0 and gets frame 0's command; the sequence matches a fresh start's, step for step;
  - a range request in a held script segment is delivered once, on a frame with several steps and across frames with no step;
  - a reset clears a pending request.
- Y1: the undisturbed loop.
  - Each loop's motion is the rival's relative planar transform from that loop's start to its end: the move in the start's own frame, and the turn. The suite compares every loop from loop 2 on with loop 2, and the loop's swept path, every step's position in the loop's start frame, with loop 2's.
  - The tolerances are empirical, set at about four times the spread measured over 60 loops: 5 mm in the move and the path, 0.1° in the turn. Measured from loop 2 on: move ≤ 0.67 mm in x and 1.03 mm in z, turn 0.024°, path 1.13 mm. That the orbit stays bounded is empirical, not proven: a loop that repeats one rigid motion orbits a fixed point.
  - Every step, the suite checks that every body is finite and that the rival stays at least 5 m from the nearest prop and inside the yard less 3 m.
  - It runs 4 loops from each of the yard's two authored starts, `s5c_yard_rival` and `s5c_yard`, after S5a's drivetrain has merged. Loop 1 is excluded from the comparison: it starts from the spawn's settling (60.5 mm off loop 2).
  - Recorded, not in the suite, over 60 loops (115,200 steps): x −204.1 to −189.7 and z −25.1 to −10.7, against a yard of x −220 to −160 and z −40 to 40; nearest prop 28.67 m and nearest player 12.06 m; finite on every step.
  - Kicked sideways at 6 m/s in loop 10 (reported separately): the orbit's centre moved, and the rival reached x −185.35, with the nearest prop at 27.98 m.

### Cost
Each step's cost is timed around the rival's `car::apply` and `sim::step` together, in ms. The step's budget at 240 Hz is 4.17 ms, and a 60 Hz frame runs 4 steps.

- **Acceptance.**
  - Sustained: the worst 1 s mean (240 steps) ≤ 4.17 ms, so the simulation keeps up with real time over any second.
  - Frame loss: no 60 Hz frame whose 4 steps take over 16.67 ms. Frames over 8.33 ms, which a 120 Hz display would drop, are reported.
  - Measured in plan step 6 on an idle host. If either fails there, the step stops and reports it to the owner.
- **Whole run against contact.** Each pair run is timed whole: the impact window, settling, and the recovery, in which the striker drives itself in reverse. Its contact steps are timed apart.

Measured three times each, host load 2.6 to 3.7 on 16 cores:

| case | mean | p99 | max | worst 1 s mean | frames over 8.33 ms | frames over 16.67 ms |
|---|---|---|---|---|---|---|
| head-on 20 + 20, whole run | 0.88 to 1.17 | 2.11 to 2.81 | 3.39 | 1.93 to 2.17 | 9 to 49 of 540 | 0 |
| glancing 20°, whole run | 1.99 to 2.22 | 2.27 to 3.24 | 3.58 | 2.10 to 3.01 | 95 to 181 of 540 | 0 |
| side 10, whole run | 0.83 to 0.86 | 2.00 to 2.09 | 2.39 | 1.91 to 1.95 | 0 to 6 of 540 | 0 |
| side 10, contact steps (370) | 1.52 to 1.54 | 2.01 to 2.10 | 2.19 | 1.83 to 1.85 | — | 0 |
| glancing 20°, contact steps (18) | 2.00 to 2.96 | 2.24 to 3.15 | 3.15 | — | — | 0 |

- Every case meets both acceptance limits on this host.
- Under load (12 to 19 on 16 cores), the same pair runs reached p99 6.24 ms and up to 6 frames over 16.67 ms (rear 15, glancing). That is why acceptance is measured idle.
- Other cases, ms per step under that load: the paved crossing at 30 m/s, 0.99 mean and 1.34 p99 shipped, against 0.54 and 0.65 today; Y1 over 60 loops, mean 0.85, p99 1.34, worst 1 s 1.31, no frame over 16.67 ms and one of 28,800 over 8.33 ms; props in contact, mean 1.0 to 1.8.
- `stepper`'s MAX_STEPS_PER_FRAME (8) drops the time a frame cannot catch up, so a slow second does not snowball. A slow step still delays the frame it falls in.
- **Wall time** of the new tests stays within the suite's budget: props, 18 × 720 steps, under 45 s; pairs, 19 × 2,160 steps, under 100 s; Y1, 2 starts × 4 loops, under 25 s. Measured under load: the 25 pair runs of the probe in about 75 s, the props with their mutations in about 45 s, Y1's 4 loops in 6.6 to 10.4 s.

## Alternatives considered
- **Box-against-box car contact** (no hull). The thin boxes interlock: rear 30 into 5 stayed locked, and side 9 wedged. It is also the costliest pair test. Rejected.
- **The 40-vertex hull unscaled.** It leaves box corners up to 24.9 mm outside, so detail could show through it. Rejected for 1.03.
- **The 48-vertex hull.** It encloses at a scale of 1.02, but its side faces give deep manifolds: persistent overlap of −116 to −379 mm in side hits. Rejected.
- **Other enclosing growths of the 40-vertex hull** (× 1.04, or 25 or 35 mm per axis) and **a 32-vertex hull**. Their worst persistent overlaps were −42, −38, −84 and −53 mm, against −28.9 for × 1.03. Rejected. These hull comparisons, and the 48-vertex hull's, were measured on stock Box3D, before the defect was found; the fix may narrow them, but × 1.03 also passes every gate.
- **A hull cut at 1.0 m.** With the Box3D fix it passes every pair gate. But above the cut nothing of one car meets another, so a car rolled or thrown onto another passes through its cab. Rejected.
- **A second `car`-like field, `rival`**, instead of a list. Every per-vehicle loop (reset, poses, view, overlay) would be written twice. Rejected.
- **Rival commands made inside sim from a script.** That puts input content inside the simulation, which breaks D-F3G7J4PTL2L7V7IN. Rejected.
- **A steady circle, or a wide arc,** for the rival. The circle never comes to rest: it wanders 59 m in 60 s. The arc's orbit is about 90 m across. Rejected.
- **Wheels meeting other cars' hulls and wheels.** A wheel caught on another car's hull pulled its hub 41.5 mm off its joint line, past C5. Rejected for the visual cost above.
- **Keeping stock Box3D and loosening C4.** The defect lets hulls sink 72 mm without the solver seeing it, which is the interlock the hull exists to prevent. Rejected.

## Risks & open questions
- **The Box3D fix is a dependency.** S5c's code waits on it: goose_physics takes the change, then darg's pin moves as a change of its own. The fix was measured in a scratch build only. If upstream takes a different fix, C4 decides whether it serves.
- **C4's margin is thin in sustained contact.** The smallest margin is 3.4 mm, and in the hull-friction-0 variant 0.48 mm: that pulse deepened over 14 steps of pressing contact at V = 1.39 m/s. The deepening is not explained. It stays inside a bound derived independently, so it is an implementation risk: if a shipped scenario fails C4 in the suite, the step stops and reports it to the owner; the bound does not move.
- **The manifold can miss a corner even with the fix**, as side 7's pulse 7 suggests. C4 bounds the result, but the manifold's 4 points from one reference face are Box3D's design, not something S5c changes.
- **The hull is a Box3D reduction.** Its faces depend on the reducer, which a pin bump could change. The enclosure test and C4 would catch that.
- **The hull is convex.** It closes over the pickup bed and the gap under the bumpers, so another car stops at the hull, not at the boxes.
- **Step cost under load.** On a loaded host, pair runs dropped up to 6 frames at 60 Hz. Acceptance is on an idle host; the windowed drive (question 3) is the check on a player's machine.
- **Sequencing.** S5a is changing car internals, tuning and sim's controls in parallel, and S5b adds range and gearbox state. Step 1 touches every `s.car`, so S5c's code steps start after S5a has merged; the seam is coordinated with S5b. Y1's final numbers come from S5a's merged drivetrain.

## For the owner
Questions 1, 2 and 4 are needed before implementation starts. Question 3 is asked after the windowed drive.

1. **Where the rival drives.** (a) Recommended: on the prop yard, south of the props. It runs a 5 s arc, then a 3 s handbrake stop, so it orbits a fixed point at up to 6 m/s, 28 m or more from the props. This holds only if Y1 still passes under S5a's merged drivetrain. (b) In the arena, from starts s5c_arena_a, b and c: more room, but no props.
2. **How it looks.** (a) Recommended: the same 4x4, tinted one colour (`rival_tint` in look.json, e.g. a warm red). (b) Untinted. A blueprint of its own is out of this slice (B-XEEGLPHZWN2XK66L).
3. **Side hits roll the struck car** (Why side hits roll the struck car). Centred side hits at 7 m/s rolled it from one side (struck on its left), and at 8 and 10 m/s from both; at 5 and 6 m/s it stayed upright. A rolled car ends on its side, and recovery is a manual reset. After driving it in the windowed build: does that feel acceptable? (a) Recommended: accept it, and record those scenarios in C7. (b) Less rollover, as follow-up work after S5. Lower tyre grip while sliding sideways is the lever the measurements point to: with tyre friction 0.4, the 10 m/s hit stayed upright.
4. **Is the rival always there?** (a) Recommended: only with `--tuning-override content/yard.tuning.json`, so the default launch and every test keep one car. (b) In the shipped tuning, always.
