# Design

## Problem
Everything the 4x4 has met so far is static or kinematic. S5c proves contact with things that move back. That means the loose props on the prop yard (12 cones of 3 kg, 5 crates of 25 kg, 3 blocks of 150 kg; D-YSJDWFH3TAOY6YOA) and a second 4x4 that hits and is hit. The second car runs on scripted input through the same `command::Command` boundary as the player's (D-F3G7J4PTL2L7V7IN, D-ZAA42NSQAI672DDV). Box3D sweeps continuously only a dynamic body against static ones, or a bullet against non-bullet dynamics, so two dynamic bodies can overlap by up to one step's travel. The chassis is 742 boxes, some only 4 mm thick (22 are under 2 cm). Those two facts set most of the risk.

## Approach

### Props under the car
No new mechanism. The props already exist; what S5c adds is the gates, plus one change: **the chassis is a bullet** (`physics::set_bullet`, set in sim after `car::create`, so car.goose stays as it is). Without it, a prop's vertex reached 24 mm into the chassis boxes at 30 m/s, and at 20 m/s a cone's centre ended up inside a box. That is how a thin box gets tunnelled. With the bullet flag the depth was 0 mm at 30 m/s for cones and crates, at the same step cost. The chassis already counts as "fast" for Box3D on almost every moving step, because a 4 mm box sets its minimum extent. So it already pays for a sweep against the ground, and the bullet flag only adds the props and targets to that sweep. Bullet against bullet still has no continuous collision, which is why cars need the contact hull below.

What running over a cone does, measured at the game's step. Centred on the car, the cone is pushed ahead and ends under the front overhang, between the front axle and the bumper, carried along. On the wheel line at 10 to 20 m/s it is knocked ahead and aside. At 30 m/s the wheel climbs it: the car loses 509 to 604 N s (about 0.3 m/s), the contact lasts 2.8 s and the cone is thrown aside. It stays finite, with no launch.

### More than one vehicle
- `sim::Vehicle { car, start, chassis_pose, wheel_poses }` replaces the `car`, `start`, `chassis_pose` and `wheel_poses` fields. `Sim` holds `vehicles: Vehicle[..MAX_VEHICLES]`. Vehicle 0 is the player's, and `sim::player(s)` names it. The list has a fixed capacity because it cannot be the struct's last field, which is `bodies`. `MAX_VEHICLES = 4` is a mechanism limit, and tuning refuses more rivals than fit.
- `sim::create` takes a list of start indices, player first. Vehicles are built in that order, before the course bodies, so a one-vehicle world keeps today's body order and trajectories.
- `sim::step(s, cmds: const command::Command[:])` takes one command per vehicle and aborts on a count mismatch. The single-command form goes, so no call can leave a vehicle undriven by accident.
- **Reset is the world's.** Any command with `reset` set puts every vehicle back on its start and every prop in its place. Scripts never set `reset`, so only the player's input resets. A per-vehicle reset only matters with several players, so it is left to multiplayer.
- All vehicles share the player's rig and chassis boxes. A rival with a blueprint of its own is B-XEEGLPHZWN2XK66L.
- Contact identity: `sim::owner(s, body) -> Owner { kind: Vehicle|Element|Target|Prop, index }` looks a body up by id, using the vehicles' chassis and wheel ids, then `bodies` by range. Body `user_data` would be a second source of truth for the same facts. `wheel::read` keeps counting any contact other than its own chassis as ground. A wheel resting on a prop or on the other car's hull is being supported, so that is the right answer.

### Car meets car: a contact hull
Two cars' detail boxes never touch. Each chassis gains one massless convex hull built from the corners of its boxes. Box3D caps a hull at 128 faces and refused the full hull (133), so it is reduced to 40 vertices. That hull is the only part of a chassis another vehicle meets. Collision filters, set by sim on the shapes `car::create` and `wheel` made (`physics::shapes`, `set_shape_filter`), so car.goose is unchanged:

| shape | category | meets |
|---|---|---|
| course shapes (ground, elements, targets, props) | WORLD | everything |
| chassis detail boxes | DETAIL | WORLD |
| chassis contact hull | HULL | HULL, WHEEL |
| wheels | WHEEL | WORLD, HULL, WHEEL |

Course shapes must carry WORLD explicitly. The default category is every bit, so with it the hull would meet the ground and the props. The hull exists because box against box fails at speed. A rear hit at 30 m/s into a car moving at 5 m/s pushed the thin boxes through each other, and the two cars locked together and moved as one: still touching at 17.7 m/s after 3 s, and reversing could not part them. A side hit at 9 m/s left the struck car leaning 35° on the striker. With the hull, every scenario separated. A hull is also far cheaper than 742 × 742 box pairs. Because the hull encloses every box, the detail boxes of two cars never overlap unless the hulls do.

### The rival's input
The rival is driven from the input side, like a scripted player. `darg` holds a step counter per rival, zeroed whenever a reset goes in. It turns the counter into a script frame (`frame = step * frame_hz / step_hz`, whole frames) and reads `script::looped_command_at`, which wraps the frame modulo the script's length and refuses an empty script. The simulation sees only commands. Content:

- `tuning.json` gains `"rivals": []`: a list of `{ "start": <course start name>, "script": <script path> }`. The shipped tuning lists none, so every existing test, screenshot and S5a measurement keeps one vehicle.
- `content/yard.tuning.json` is an override. It puts the player on `s5c_yard` and one rival on a new start `s5c_yard_rival` at (-190, 0.02, -20), south of the props, with `content/scripts/yard_rival.json`.
- `yard_rival.json` runs throttle 0.3 and steer 0.7 for 5 s, then handbrake with steer 0.7 for 3 s. Each loop ends at rest, so the path is one rigid motion repeated. It turns 139.1° (± 0.03°) and moves 13.45 m per loop, which makes a rotation about a fixed point, so the rival orbits instead of drifting. Over 12 loops it stayed within 14.4 m of its start, peaking at 6.0 m/s. A hit only moves the orbit's centre. The script stops with the handbrake because the brake pedal reverses below 1 m/s (D-FPHPJDPBSYO2GXX2).

### View, overlay, camera
The vehicle library is uploaded once per drive, and each vehicle adds its parts, each part keeping its vehicle's index. The rival's parts are tinted by `look.json`'s new `rival_tint`, which multiplies their colours. The follow camera stays on the player. The overlay gains a rival line with speed and distance. `render_check` follows the same rule.

## Gates
Every gate runs at the game's step (`scenario::the_games()`: 240 Hz, 8 sub-steps, sleep and continuous collision on, ground friction 0.9). Each gate is checked on every step of its run, and every gate is checked in every scenario it lists. Props and their materials are read from the course, never copied as literals.

**Prop scenarios.** The car coasts at 10, 20 and 30 m/s into one prop at rest. It strikes on the centre line and on the wheel line (x = half track 0.743, or 0.8 for the block), for each class: cone, crate and block. That is 18 runs of 3 s each, with the chassis as a bullet.

| gate | bound | source | measured |
|---|---|---|---|
| P1 finite | every body finite every step | the standing finiteness rule | all finite |
| P2 no tunnelling | deepest prop vertex inside any chassis box ≤ 0.010 m | 2 × B3_LINEAR_SLOP, Box3D's resting overlap | 0 mm with bullet (cone and crate at 30 m/s); 24 mm without |
| P3 no throw (speed) | peak prop speed ≤ 1.1 × car speed at touch | (1 + e), e = 0.1, the larger restitution under Box3D's max mixing (chassis 0) | max 1.081 (cone, 30 m/s): 1.7 % margin |
| P4 no throw (height) | prop's centre never rises more than 1.22 m above its rest height | the car's bonnet top, taken from the chassis boxes ahead of the front axle in the test | max 0.41 m (block, 30 m/s), cone 0.34 m |
| P5 exchange, no gain | prop's horizontal momentum gain over its first contact ≤ the car's loss against an identical run without the prop | momentum conservation; ground friction only opposes the prop | ratio 0.16 to 0.94 |
| P6 exchange, struck | peak prop speed ≥ 0.9 × car speed | perfectly inelastic limit M / (M + m) = 0.918 for the block, less 2 % | min 0.942 |
| P7 energy | car + prop mechanical energy never above its value at first touch | coasting; contacts only dissipate. The suspension springs' stored energy is left out: if a rise shows, bound it by ½ k x² over the rig's travel | not yet measured for props (car pairs below always fell) |

**Car pairs.** Both cars coast. Head-on 10 + 10 and 20 + 20; rear 15 into 0 and 30 into 5; side (90°) into a stopped car at 5, 7, 10 and 15 m/s centred, and at 10 m/s on its front axle; glancing 15 against 15 overlapping 0.2 m, 20 into 0 at 15° overlapping 0.5 m, and 20 into 0 at 20° offset 1.2 m. Each run has a 3 s impact window, then 3 s of settling, then the recovery drive. The bounds are for the full-height hull.

| gate | bound | source | measured |
|---|---|---|---|
| C1 finite | every body of both cars finite every step | the standing finiteness rule | all finite |
| C2 momentum | the pair's horizontal momentum change over each contact pulse ≤ μ (M g Δt + ΔP_y), with μ = 0.9 × 0.775 and ΔP_y the pair's vertical momentum change | Coulomb: the ground is the only outside body, and its friction is at most μ times its normal impulse, M g Δt + ΔP_y. 0.9 × 0.775 is the largest friction product a car meets (chassis 0.9 × 0.5 is lower) | worst ratio 0.63 (side 10 m/s); head-on pair ΔP < 1 N s |
| C3 energy | the pair's mechanical energy never above its value at first touch | coasting; chassis restitution 0 | always fell, by 7 kJ or more |
| C4 penetration | min separation between the hulls ≥ −(v_close / step_hz + 0.04 m) | one step's closing travel (no continuous collision between dynamic bodies), plus 1.5 × the worst overshoot measured beyond it (27 mm, side 5 m/s) | −53 mm at 20 m/s and 20° (bound −123 mm); −28 mm at side 5 (bound −61 mm) |
| C5 joints | peak hub error ≤ 0.03 m during the impact, ≤ 0.005 m settled | the landing gates' joint separation bounds (landing_tests) | peak 27 mm (side 10 at the front axle); settled ≤ 3.5 mm |
| C6 separation | after settling, the striker reversing at full throttle for 3 s, with the struck car coasting, ends with no contact between them | recovery: no locked or wedged pair | every scenario separated (without the hull, rear 30 into 5 stayed locked) |
| C7 upright | the struck car settles with lean < 5° in every scenario except side ≥ 8 m/s | the owner's answer on side-impact rollover (below) | side ≤ 7: ≤ 3.6°; side ≥ 8: on its side, 93.7° |

**The rest.**
- S1: a one-vehicle world steps exactly as before. The existing suite stays green with its bounds unchanged.
- S2: each vehicle obeys only its own command. With two vehicles, throttle one and leave the other idle: only the first moves.
- S3: a reset puts both vehicles and all props back.
- Y1: the rival's script, run for 60 loops (8 min), keeps the rival inside the prop yard's element, less 3 m, and away from the props' area. That is the course's geometry plus a margin of one car width.
- Step cost is reported with `harness::measure`, not gated, since wall time on a shared host is noisy. In contact, the mean is 0.5 to 1.5 ms per step against the 4.17 ms a 240 Hz step allows. Single steps spike to 20 ms, which `stepper`'s MAX_STEPS_PER_FRAME absorbs.

## Alternatives considered
- **Box-against-box car contact** (no hull). The cars interlock at high closing speed (rear 30 into 5 stayed locked) and wedge (side 9). It is also the costliest pair test. Rejected.
- **A hull cut at 1.0 m**, so impact forces act at bumper and sill height. No side rollover up to 20 m/s. But at 20 m/s into a stopped car at 15° the striker itself rolled (99°). Rear strikes climbed, with 13° to 25° of pitch. Hub peaks reached 64 mm, against the 30 mm bound. The cars visibly overlapped by up to 9 cm above the cut. Kept as an owner option, not recommended.
- **Both chassis as bullets, no hull.** Bullet against bullet has no continuous collision, so it changes nothing between cars. Rejected.
- **A second `car`-like field, `rival`**, instead of a list. It is cheaper to write, but every per-vehicle loop (reset, poses, view, overlay) would be written twice, and a third car would mean a third field. Rejected.
- **Rival commands made inside sim from a script.** That would put input content inside the simulation and break D-F3G7J4PTL2L7V7IN's boundary. Rejected.
- **A steady circle** (throttle 0.2, steer 0.5). It never comes to rest: the speed grows from 8 to 17.8 m/s over 60 s and the path wanders 59 m. **A wide arc** (0.4 / 0.5) turns only 35° per loop, so its orbit is about 90 m across, wider than the yard. Both rejected.
- **Body `user_data` tags for contact identity.** A second record of what sim already knows by body id. Rejected.

## Risks & open questions
- **Side impacts roll the struck car.** With rigid contact and no crush, a centred side hit at 8 m/s or more rolls the stopped car onto its side. The impulse arrives in a few milliseconds above its centre of mass, and its roll inertia is low (582 kg m²). The estimate: ω ≈ J Δh / I ≈ 3.8 rad/s, worth about 4.4 kJ against 5.5 kJ to tip it. That is consistent with the physics of rigid bodies, but a real car absorbs that in crush. S5b owns rollover recovery. See the owner questions.
- P3's margin is 1.7 %. A tyre surface above the hub moves at up to twice the car's speed, so a wheel-line strike is where the bound would trip. If S5a's tyre changes move it, the bound for a wheel strike becomes the tread's speed at the contact height times (1 + e). That is a stated physical bound, not a widened tolerance.
- S5a is changing car internals and tuning in parallel. S5c leaves car.goose alone, but step 1 touches every `s.car` (about 60 sites across sim, view, overlay, render_check and the tests), plus tuning.goose and tuning.json. S5c's steps land after S5a merges to main, or rebase onto it first.
- The hull is convex: it closes over the pickup bed and the gap under the bumpers. Another car stops at the hull, not at the boxes, so a nose can never reach into the bed.
- The 40-vertex hull is a reduction made by Box3D. Its exact faces depend on the reducer, which a Box3D pin bump could change. C4 and C7 would catch that.

## For the owner
1. **Where the rival drives.** (a) Recommended: on the prop yard, south of the props, on a 5 s arc then a 3 s handbrake stop, so it orbits a fixed point about 14 m across at up to 6 m/s, beside the props. (b) In the arena, from starts s5c_arena_a, b and c: more room, but no props. (c) Weaving through the props, which knocks them about between resets.
2. **How it looks.** (a) Recommended: the same 4x4 tinted by one colour in look.json (`rival_tint`, e.g. a warm red). (b) Untinted. (c) A blueprint of its own, which is B-XEEGLPHZWN2XK66L.
3. **Side impacts at 8 m/s and up roll the struck car onto its side.** (a) Recommended: accept it as what rigid bodies do, and hand the rolled car to S5b's recovery. The gates record it rather than forbid it. (b) Use the 1.0 m hull: no side rolls up to 20 m/s, but a fast glancing striker rolls, rear strikes climb, and the cars overlap visibly. (c) Add crush compliance to car contact, as a backlog item for after S5.
4. **Is the rival always there?** (a) Recommended: only with `--tuning-override content/yard.tuning.json`, so the default launch and every test keep one car. (b) In the shipped tuning, always present.
5. **Reset.** (a) Recommended: one key resets the whole world, both cars and the props. (b) Reset the player only, which leaves the rival wherever it is.
6. **Camera.** (a) Recommended: the follow camera stays on the player, with a key to watch the rival left to the backlog. (b) Add that key now.
