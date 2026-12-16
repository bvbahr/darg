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
| chassis contact hull | HULL | HULL, WHEEL |
| wheels | WHEEL | WORLD, HULL, WHEEL |

- Box3D's default category is every bit. So every course shape must carry WORLD explicitly, the paved mesh included; otherwise the hull meets the ground. With the course left on the default, the hull met the ground 1,255 times in a side hit at 10 m/s.
- **The chassis is a bullet.** It sweeps against the props, which are dynamic non-bullets, so a prop cannot tunnel a 4 mm box. Bullet against bullet has no sweep, which is why two cars need the hull.
- **The contact hull** is the only part of a chassis that another vehicle meets.
  - It is one convex hull of the chassis boxes' corners.
  - Box3D caps a hull at 128 faces. The full hull has 133, so it is reduced to 40 vertices.
  - The reduction cuts corners: the worst box corner lies 24.9 mm outside it. So the hull is grown by 1.03 about its box centre, which leaves the worst corner 0.95 mm outside.
  - It is massless: density 0 and `update_body_mass` false. The chassis's mass, local centre and inertia were checked unchanged, bit for bit.
  - Its friction is the chassis's own, from tuning (`vehicle.chassis_friction`, 0.5).
  - The world mixes friction by multiplying (`sim::FRICTION_MIXING`). So two hulls grip at 0.25, and a hull on the yard at 0.45.
- The whole configuration is checked on a paved crossing at 30 m/s across the arena. The end speed was identical with and without it (29.486 m/s), all four wheels stayed grounded, and the hull touched nothing. It doubles the step's cost, which is the bullet's sweep against the ground (see Cost).

### Props under the car
No new mechanism: the props exist, and S5c adds the bullet chassis and the gates.

What running over a cone does:
- centred, it is pushed ahead and carried under the front overhang;
- on the wheel line at 10 to 20 m/s, it is knocked ahead and aside;
- at 30 m/s, the wheel climbs it, and it is thrown aside, with no launch.

### More than one vehicle
- **The list.** `sim::Vehicle { car, start, chassis_pose, wheel_poses, reverse_latch }` replaces `sim::Sim`'s `car`, `start` and pose fields. This is `sim::Sim.car`; the test rig's `scenario::Scenario.car` is a different thing and stays as it is. S5a's reverse latch (S5a PLAN step 6) and S5b's range and gearbox state are per-vehicle state, so they live on `Vehicle`. `Sim` holds `vehicles: Vehicle[..MAX_VEHICLES]`, vehicle 0 is the player's, and `sim::player(s)` names it. `MAX_VEHICLES = 4` is a mechanism limit; the capacity is fixed because the list cannot be the struct's last field, which is `bodies`.
- **Construction.** `sim::create` takes the start indices, player first, and builds every vehicle before the course bodies. A one-vehicle world therefore keeps today's body order and trajectories. It refuses:
  - zero vehicles, or more than `MAX_VEHICLES`;
  - a start index out of range;
  - a duplicate start;
  - two starts whose envelopes (`course.envelope`, placed at each start) overlap.
- **Stepping.** `sim::step(s, cmds: const command::Command[:])` takes one command per vehicle and aborts on a count mismatch. The single-command form goes, so no call can leave a vehicle undriven by accident. Each vehicle's controls read its own command and its own latch. S5b's range and gearbox checks run per vehicle.
- **Reset is the world's.** Any command with `reset` set restores, in that step:
  - every vehicle to its start, with its latch and gearbox state cleared;
  - every prop to its place;
  - every pose history, settled.

  It keeps the course tick and the targets, which move on their paths as today. Scripts never set `reset`, so only the player's input resets. A per-vehicle reset only matters with several players.
- **Body identity.** `sim::owner(s, body) -> Owner { kind: Vehicle | Element | Target | Prop, index, part }` looks a body up by id. A vehicle's part is its chassis or wheel i. A paved region's shared mesh body answers with its first member element, the one `course_world` names it after, so that body has one identity. Body `user_data` would be a second record of what sim already knows. `wheel::read` keeps counting any contact other than its own chassis as ground; a wheel resting on a prop or on another car's hull is being supported.
- All vehicles share the player's rig and chassis. A rival with a blueprint of its own is B-XEEGLPHZWN2XK66L.

### The rival's input
The rival is driven from the input side, like a scripted player. The simulation sees only commands.
- **The counter.** `darg` holds one step counter, shared by every rival. It counts from the last reset and restarts on the step that carries the reset. So in a frame of several steps, only the steps after the reset count from zero.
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
  - Each loop ends at rest, so the path is one rigid motion repeated: a 139.1° turn and a 13.454 m move per loop, both repeating to within 0.04° and 1 mm over 60 loops. That makes it a rotation about a fixed point, so the rival orbits on a circle of 7.18 m radius instead of drifting.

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

Every measured run engaged. The smallest speed change was the struck car in a side hit at 5 m/s, 1.81 m/s.

### Props
The car coasts at 10, 20 and 30 m/s into one prop at rest. It strikes on the centre line and on the wheel line (x = half track 0.743, or 0.8 for the block), for the cone, the crate and the block: 18 runs of 3 s each.

| gate | bound | source | measured |
|---|---|---|---|
| P1 finite | every body finite every step: positions, orientations, linear and angular velocities, and the wheels' spin | the standing finiteness rule | all finite |
| P2 no tunnelling | no prop vertex sweeps through a chassis box shrunk by 10 mm in one step, and no chassis box corner lies inside a prop | the bullet's purpose. 10 mm is 2 × Box3D's linear slop, the overlap contact allows at rest | bullet on: no crossing at 10 mm, no corner inside. Bullet off: the cone crossed 50 times at 20 m/s and 4 at 30 m/s, the thinnest box crossed being 31 mm; the crate at 30 m/s left a corner inside |
| P3 no throw | the prop's normal speed after the first contact step ≤ (1 + e) times the contact-point closing speed, with e = 0.1 | one impact with restitution e, the largest restitution in the prop materials, under Box3D's max mixing | ≤ 0.985 of the bound (crate, 20 m/s, centred). Peak prop speed over car speed is reported, behavioural: up to 1.131 (cone, 20 m/s, wheel line), where the tyre's tread moves faster than the car |
| P4 no launch | the prop's `world_center` never rises more than 1.22 m above its rest height | the bonnet's top, from the chassis boxes ahead of the front axle | 0.483 m (block, 30 m/s, centred) |
| P5 Coulomb | over each contact pulse, the car and prop together change horizontal momentum by at most μ (M g Δt + ΔP_y). μ = 0.9 × 0.775, ΔP_y is their vertical momentum change, and an episode still open at the run's end is closed there | the ground is the only outside body, and its friction is at most μ times its normal impulse. 0.9 × 0.775 is the largest product of the yard's friction with any material touching it (tyre 0.775, chassis 0.5, props up to 0.6) | worst 0.681 of the bound (block, 30 m/s, wheel line). First-pulse exchange, prop gain over the car's loss against a run without the prop, 0.567 to 0.944: reported |
| P6 struck | contact impulse > 0, and the prop ends ahead of its start along the car's travel | a prop the car meets is moved along | all; the smallest move was 14.66 m |
| P7 energy | the car and prop's mechanical energy, the suspension springs' stored energy included, never above its value at first touch | coasting; contacts only dissipate | never rose. Smallest drop after touch 94.8 J |

### Car pairs
Both cars coast on the arena, ground friction 0.9. Each run has a 3 s impact window, 3 s of settling, then 3 s of recovery, in which the striker reverses at full throttle and the struck car coasts. There are 15 scenarios:
- head-on: 10 + 10 and 20 + 20;
- rear: 15 into 0, and 30 into 5;
- side, at 90°, into a stopped car: centred at 5, 7, 8, 10 and 15 m/s struck on its left; centred at 8 and 10 m/s struck on its right; and 10 m/s on its front axle;
- glancing: 15 against 15 overlapping 0.2 m; 20 into 0 at 15° overlapping 0.5 m; 20 into 0 at 20°, offset 1.2 m.

| gate | bound | source | measured (hull 40 × 1.03) |
|---|---|---|---|
| C1 finite | every body of both cars finite every step: positions, orientations, velocities, the wheels' spin | the standing finiteness rule | all finite |
| C2 Coulomb | over each contact pulse, the pair changes horizontal momentum by at most μ (M g Δt + ΔP_y), μ = 0.9 × 0.775; episodes still open at the end are closed there. S5a's drag is disabled in these worlds, or its impulse subtracted | as P5. Hull against hull is internal to the pair | worst 0.945 of the bound (glancing 20° offset 1.2), then 0.868 (side 15). Head-on 10 + 10: ΔP 893 N s in 49.4 kN s of contact impulse |
| C3 energy | the pair's mechanical energy, springs included, never above its value at first touch, on every step through settling | coasting; chassis restitution 0 | always fell. Smallest drop 7.0 kJ (side 5) |
| C4a first overlap | in the first 3 steps of each contact pulse, the deepest separation ≥ −(v · Δt − d_spec + slop). v is that pulse's largest contact-point closing speed, Δt the 240 Hz step, d_spec 20 mm, slop 5 mm | collision runs once per step, and a pair farther apart than Box3D's speculative distance (4 × 5 mm) has no contact point. So it can close by one step's travel less that distance before the solver sees it | first pulses within the bound: head-on 10 + 10, −40.7 mm (bound −67.7); glancing 15°, −57.6 (bound −63.3); rear 15 into 0, −40.0 (bound −45.7). Two later pulses went deeper than the first touch's speed allows: side 7, −27.3, and front axle, −43.5. Their speeds are not yet measured (Risks) |
| C4b persistent overlap | from step 12 of a pulse on, separation ≥ −35 mm | the solver's push-out. Below zero, Box3D drives the overlap out at massScale × biasRate (contact_solver.c:453): 0.664 × 9.38 s⁻¹ at 30 Hz, ζ 10, h = 1/1920 s, a 160 ms time constant. So 12 steps keep 73 % of the first overlap: 0.73 × 40.7 mm predicts head-on 10 + 10's measured 28.9 mm. 35 mm is that, plus slop | worst −28.9 mm (head-on 10 + 10, hull on hull). Side hits deepen within a pulse while the struck car leans: side 5, from 0 to −21.7 mm; side 7, −20.2; side 8 struck on its right, −17.5. That is inside the bound but not explained by the decay |
| C5 joints | hub error ≤ 5 mm at the settle boundary. The impact's peak is reported | the landing gates' settled joint bound (landing_tests) | settled ≤ 1.53 mm. Peak 41.5 mm (glancing 15 against 15, wheel on hull), 21.6 mm (front axle), otherwise ≤ 16.6 mm |
| C6 separation | at the end of recovery, the cars are not touching | no locked or wedged pair | every scenario separated |
| C7 upright | every struck car settles with lean < 5°, except centred side hits at 8 m/s and up, which are recorded per the owner's answer to question 3 | the owner's call on side-impact rollover | upright: head-on, rear, glancing, side 5 and 7, front axle (3.7°), side 8 struck on its right (0.03°). Rolled onto its side (93.7°): side 8 and 10 struck on the left, 10 struck on the right, 15 |
| C8 hull meets no course shape | zero hull contacts with WORLD shapes in every run | the filter matrix | 0 in every run |

### Why side hits roll the struck car
The impact alone does not roll the struck car. Measured in each centred side hit:
- **The contact.** The impulse acts 0.27 to 0.40 m above the struck car's centre of mass, with a normal 0.07 to 0.21 off horizontal.
- **Roll from the impact.** The roll energy it gives is 1.9 kJ at 7 m/s, 2.5 at 8 and 3.9 at 10. Tipping the car onto its side takes 5.5 kJ.
- **The rest comes from the slide.** After the impact, the struck car slides sideways with 6.5 to 16 kJ of kinetic energy. Its far-side tyres carry 2.5 to 5 times the near side's support impulse, so they trip it, while the striker's hull keeps pressing for about 0.25 s.
- **The evidence:**
  - With tyre friction 0.4, the same 10 m/s hit peaks at 21.5° and settles upright.
  - With hull friction 0, it still rolls.
  - At 8 m/s the outcome depends on the struck side: struck on its left the car rolls, struck on its right it peaks at 42.7° and settles. So 8 m/s is the threshold.
  - At 15 m/s the impact alone gives 10.4 kJ, which is enough on its own.
- **No recovery after a roll.** S5b's recovery is a manual reset.

A rigid hull has no crush, so nothing absorbs the slide.

### Mutations
Each is run against the finished gates. The table gives the gate that kills it, and the design probe's measured evidence for it.

| mutation | killed by | evidence |
|---|---|---|
| bullet off | P2 | cone at 20 and 30 m/s crossed; crate at 30 m/s left a corner inside |
| detail boxes meet each other | the filter-matrix test | no pair gate sees it: rear 30 into 5 gave the same numbers, as the hull keeps the boxes apart |
| course shapes, or the paved mesh, on the default category | the filter-matrix test and C8 | the hull met the ground 1,255 times (side 10) |
| HULL disabled | C4a and C4b | head-on 10 + 10: wheels overlapped −101.7 mm in the first steps and −122 mm persistently |
| no hull, no filters, no bullet (today) | C6 | rear 30 into 5: the cars stayed locked together after recovery, with 34,191 detail-box contacts |
| one reverse latch shared by the vehicles | the latch test (S2) | — |
| two vehicles' commands swapped | S2 | — |
| the rival's counter not restarted on a reset | the reset test (S3) | — |
| props not reset | S3 | — |

### The rest
- S1: a one-vehicle world steps exactly as before, and the existing suite stays green with its bounds unchanged.
- S2: each vehicle obeys only its own command, and keeps its own latch.
- S3: a reset restores every vehicle, every prop, the pose histories and the rival's counter, and keeps the tick and the targets. It is tested mid-script, mid-shift, on the first step of a multi-step frame, and with different commands per vehicle.
- Y1: the undisturbed loop.
  - The suite runs 4 loops and checks that each loop repeats one rigid motion (turn and move within 0.1° and 5 mm of the first). It also checks the orbit radius that rigid motion implies, so the rival stays inside the prop yard less 3 m and at least 5 m from any prop.
  - Recorded, not in the suite, over 60 loops (115,200 steps):
    - x −204.1 to −189.7 and z −25.1 to −10.7, against a yard of x −220 to −160 and z −40 to 40;
    - nearest prop 28.7 m; peak speed 6.04 m/s; all finite.
  - Kicked sideways at 6 m/s in loop 10 (reported separately): the orbit's centre moved, and the rival reached x −185.3, with the nearest prop at 28.0 m.

### Cost
Measured on this host, one run at a time, in ms per 240 Hz step. The step's budget is 4.17 ms.

| case | mean | p99 | max |
|---|---|---|---|
| paved crossing 30 m/s, shipped configuration | 1.19 | 1.62 | 1.74 |
| the same today (no bullet, no hull) | 0.60 | 0.87 | 1.09 |
| Y1 on the yard, 60 loops | 1.05 | 1.83 | 8.0 |
| props in contact | 1.0 to 1.77 | ≤ 2.36 | 5.9 |
| car pairs in contact | 0.81 to 3.05 | ≤ 4.20 | 9.1 |

- `stepper`'s MAX_STEPS_PER_FRAME (8) drops the time a frame cannot catch up. It does not absorb spikes: a 9 ms step costs that frame's display time.
- Car pairs' p99 sits at the budget (4.20 ms, glancing 20°), with two cars on the arena's mesh.
- Wall time of the new tests: props, 18 × 720 steps, under 25 s; pairs, 15 × 2,160 steps, under 100 s; Y1, 4 loops, 8.2 s.

## Alternatives considered
- **Box-against-box car contact** (no hull). The thin boxes interlock: rear 30 into 5 stayed locked, and side 9 wedged. It is also the costliest pair test. Rejected.
- **The 40-vertex hull unscaled.** It leaves box corners up to 24.9 mm outside, so detail could show through it. Rejected for 1.03.
- **The 48-vertex hull.** It encloses at a scale of 1.02, but its side faces give deep manifolds: persistent overlap of −116 to −379 mm in side hits. Rejected.
- **Other enclosing growths of the 40-vertex hull** (× 1.04, or 25 or 35 mm per axis) and **a 32-vertex hull**. Their worst persistent overlaps were −42, −38, −84 and −53 mm, against −28.9 for × 1.03. Rejected.
- **A hull cut at 1.0 m.** It overlapped up to −250 mm persistently in a side hit at 8 m/s. Rejected.
- **A second `car`-like field, `rival`**, instead of a list. Every per-vehicle loop (reset, poses, view, overlay) would be written twice. Rejected.
- **Rival commands made inside sim from a script.** That puts input content inside the simulation, which breaks D-F3G7J4PTL2L7V7IN. Rejected.
- **A steady circle, or a wide arc,** for the rival. The circle never comes to rest: it wanders 59 m in 60 s. The arc's orbit is about 90 m across. Rejected.

## Risks & open questions
- **C4a's later pulses.** The probe measured the closing speed only at first touch. In side 7 and on the front axle, a later pulse went deeper than that speed allows. The gate computes each pulse's own speed; if one still fails, the finding goes to the owner before any bound moves.
- **C4b's deepening.** In side hits the overlap grows within a pulse while the struck car leans, without fresh approach. It stays inside 35 mm, but the solver's decay does not explain it. A Box3D bump, or a hull change, could move it.
- **The hull is a Box3D reduction.** Its faces depend on the reducer, which a pin bump could change. The enclosure test and C4 would catch that.
- **The hull is convex.** It closes over the pickup bed and the gap under the bumpers, so another car stops at the hull, not at the boxes.
- **Pair runs' step cost** reaches the budget at p99. Two cars in contact on the paved mesh is the worst case, and the bullet's sweep doubles the step's cost.
- **Sequencing.** S5a is changing car internals, tuning and sim's controls in parallel, and S5b adds range and gearbox state. Step 1 touches every `s.car`, so S5c's code steps start after S5a has merged; the seam is coordinated with S5b.

## For the owner
1. **Where the rival drives.** (a) Recommended: on the prop yard, south of the props. It runs a 5 s arc, then a 3 s handbrake stop, so it orbits a fixed point at up to 6 m/s, 28 m or more from the props. This holds only if Y1 still passes under S5a's tuning. (b) In the arena, from starts s5c_arena_a, b and c: more room, but no props.
2. **How it looks.** (a) Recommended: the same 4x4, tinted one colour (`rival_tint` in look.json, e.g. a warm red). (b) Untinted. A blueprint of its own is out of this slice (B-XEEGLPHZWN2XK66L).
3. **Side hits roll the struck car** (Why side hits roll the struck car). At 8 m/s and above it is tripped by its far-side tyres while it slides, and ends on its side; recovery is a manual reset. This is a feel call: drive it in the windowed build first. (a) Recommended: accept it, and record it in C7. (b) Less rollover, as follow-up work after S5. Crush compliance in car contact, or less tyre grip while sliding sideways, are the levers the measurements point to.
4. **Is the rival always there?** (a) Recommended: only with `--tuning-override content/yard.tuning.json`, so the default launch and every test keep one car. (b) In the shipped tuning, always.
