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

- Box3D's default category is every bit. So every course shape must carry WORLD explicitly, the paved mesh included; otherwise the hull meets the ground. With the course left on the default, the hull produced 2,371 hull–world manifolds (face-only; 3,803 on stock) in a side hit at 10 m/s.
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
- **The defect.** `b3CollideHulls` (`convex_manifold.c`, the cached `b3_faceAxisA` and `b3_faceAxisB` branches at lines 1863–1939) reuses last step's reference face when the clipped points' separation has moved less than the linear slop. It has already computed `separation` for the deepest support vertex along that face's normal, but it never compares it against `localCache.separation`. Because `b3BuildFaceAContact` / `b3BuildFaceBContact` clips the incident face against the cached facet's side planes, a region past that clip boundary can sink deeply into an adjacent facet while the remaining clipped points stay near zero.
- **What it did.** Comparing exact exhaustive full-SAT geometric MTD against Box3D's manifold at the same pre-step pose `T(i)`, define a **hidden step** as `MTD(T(i)) > slop` (5 mm) with either **missing contact** (no touching contact in the manifold) or **shallow contact** (a touching contact whose deepest reported overlap is `< 0.5 × MTD(T(i))`). On stock Box3D (`run30`): in the side hit at 10 m/s on the front axle, **13 consecutive** hidden steps occurred (**7** missing-contact steps, max **5** consecutive, peaking at **67.56 mm** at step 358; **6** shallow-contact steps, max **5** consecutive, peaking at **44.69 mm** MTD vs −0.11 mm reported overlap at step 353), before the manifold reformed at **71.94 mm** at step 359. In the centred 6 m/s right-side hit, **133** hidden steps (**111 consecutive** union) occurred: **45** missing-contact steps (max **32** consecutive, peaking at **42.92 mm** at step 469) and **88** shallow-contact steps (max **61** consecutive, peaking at **43.75 mm** MTD vs **1.21 mm** manifold at step 463, and **43.13 mm** MTD vs **0.00 mm** manifold at step 468). In the centred 5 m/s left-side hit, **69 consecutive** shallow-contact hidden steps (0 missing-contact) occurred, peaking at **20.30 mm** MTD vs **5.14 mm** manifold at step 494 (worst gap **18.00 mm** MTD vs **2.43 mm** manifold at step 466; overall MTD peaking at **20.52 mm** at step 495). This persistent stale-manifold behaviour is distinct from ordinary one-step arrival lag (`arrival_lag_steps`: disjoint at `T(i)`, `MTD(T(i+1)) > slop`, and no touching contact on step `i`, which is 0 or 1 on clean impacts with 0 hidden steps).
- **The fix (face-only cache invalidation).** Both cached face branches (`convex_manifold.c:1893,1932`) also require `separation > localCache.separation - linearSlop` (strict `>`: the support vertex must be less than one `linearSlop` deeper than the clipped manifold); otherwise they fall through to the full SAT search. This is a conservative cache-invalidation guard, not an assumption that every deepest support vertex belongs in the final manifold (a support vertex can legitimately project outside a finite reference face; falling back to full SAT lets the solver pick the true separating axis instead of fabricating a contact). No edge-pair branch changes are included.
- **Measured with the face-only patch.**
  - Direct `b3CollideHulls` C fixtures comparing cached vs fresh SAT at the same poses: on a two-facet chamfered slab against a box, stock hits the cache with −2.0 mm against fresh −123.7 mm in both A/B (`b3_faceAxisA`) and B/A (`b3_faceAxisB`); the face-only patch invalidates the cache and matches fresh SAT (−123.7 mm) in both. Resting (100 steps) and sliding (100 steps) face contacts both keep 99/99 cache hits with 0 contact losses and 0 mismatches. On a clipped overhang (a board tilted −2° pivoting on a smaller box's edge, deepest support vertex outside the reference face, 100 steps), the face-only patch misses once on the tilt transition to switch to the board's face (matching fresh SAT) and then gets 98/99 cache hits with 0 losses and 0 separation or normal mismatches (stock stayed stuck on the stale reference face with 99/99 normal mismatches).
  - Full 19-scenario car-pair matrix (face-only patch, 240 Hz × 8, `run30`): 0 of 19 scenarios fail C4 by either reported manifold or independent exact exhaustive full-SAT geometric MTD (front-axle worst manifold **6.92 mm**, worst geometric MTD **6.92 mm**; side 5 left worst geometric MTD **0.67 mm**; 0 missing-contact and 0 shallow-contact hidden steps in 18 of 19 scenarios, and 9 consecutive missing-contact steps — 0 shallow-contact — peaking at 6.06 mm in side 7 left, inside its C4 bound).
- **How it lands.** The upstream defect report is drafted at `/opt/coding/share/darg/upstream/box3d-cached-face-manifold.md`. The face-only change goes to Box3D / `goose_physics`, and darg's pin then moves to its full commit hash as a change of its own with the suite green (D-23IZ7YJAH4XQ4H5O), before any S5c code step. C4 below kills its absence.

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
  - a range request is accepted or refused per car using S5b R10's derived crawl bound and wheel/road-speed predicate (both the wheels' speed behind the range and the planar road speed would turn the engine slower than idle in low range's 1st — about 0.995 m/s on the current build — and neither shifting nor inhibited), and the refusal is published per car.
- **Reset is the world's.** Any command with `reset` set restores, in that step, before that step's controls:
  - every vehicle to its start, its car's gearbox in 1st with no shift and the inhibits cleared, its range high, and its prior refused-range indication cleared (matching S5b R7 and R10); if a vehicle's command on the reset step also carries `change_range`, that request is evaluated against the post-reset state and publishes its own outcome;
  - every vehicle's reverse latch cleared, so a vehicle whose command holds the brake on the reset step re-enters reverse from rest in that same step, as S5a step 6 has it for one car;
  - every prop to its place;
  - every pose history, settled.

  It keeps the course tick and the targets, which move on their paths as today. A multi-step frame's reset reaches only its first step (S5a step 6), so a reset is always the first step of a frame. Scripts never set `reset`, so only the player's input resets. A per-vehicle reset only matters with several players.
- **Body identity.** `sim::owner(s, body) -> Owner { kind: Vehicle | Element | Target | Prop, index, part }` looks a body up by id. A vehicle's part is its chassis or wheel i. A paved region's shared mesh body answers with its first member element, the one `course_world` names it after, so that body has one identity. Body `user_data` would be a second record of what sim already knows. `wheel::read` keeps counting any contact other than its own chassis as ground; a wheel resting on a prop is being supported.
- All vehicles share the player's rig and chassis. A rival with a blueprint of its own is B-XEEGLPHZWN2XK66L.

### The rival's input
The rival is driven from the input side, like a scripted player. The simulation sees only commands.
- **The counter.** `darg` holds one step counter, shared by every rival, counted from the last reset. The step that carries the reset is step 0: on it, each rival gets its script's frame-0 command, exactly as on a fresh start's first step. Since a reset is always a frame's first step, the steps after it in that frame are 1, 2, and so on. So a rival's commands after a reset are the same sequence as after a fresh start.
- **One-shot requests.** A script holds a command for whole segments, so a range request (S5b's `change_range`) held over a segment would ask on every step. The rival driver keeps, per rival, the same edge S5b R10 keeps for the player, through the helper S5b shares with reset. A request is raised when the script's value turns on. It is carried over display frames that run no step, and is spent on the first step that delivers it, so a multi-step frame delivers it once. A reset clears any pending carried request and resets the edge history before step 0 runs, so resetting while a held request is already high with frame 0 also high restarts like a fresh script.
- **Step to frame.** A rival's frame for step k is the one `stepper::paced` would be on at its script's own `frame_hz`: the largest f with `steps_by(f) ≤ k`, which equals ((k + 1) · frame_hz − 1) / step_hz in whole numbers. This agrees with `stepper::paced` over 1,000 frames at 240/60, 240/100, 240/144, 240/50 and 240/240. At 240/100, frame 0 covers 2 steps. Rival scripts with `frame_hz > step_hz` are refused at load: for positive accepted rates (`0 < frame_hz ≤ step_hz`), every script frame receives at least one simulation step, frame 0 always maps to step 0, and no single-frame `change_range` edge can be skipped.
- **The script.** `script::looped_command_at` wraps the frame modulo the script's length.
- **Tuning.** `tuning.json` gains `"rivals": []`, a list of `{ "start", "script" }`. The shipped file lists none, so every existing test, screenshot and S5a measurement keeps one vehicle. At load, tuning refuses:
  - a start that names no course start, or that is the player's or another rival's;
  - a script that cannot be read, whose length is under one frame (`script::parse` accepts an empty segment list today), or whose `frame_hz > step_hz`;
  - more than `MAX_VEHICLES − 1` rivals.
- **Reloads.** A refused F5 reload keeps the running world and shows why. A scripted player run keeps ignoring F5 and the reset key, as today.
- **Content.**
  - The override `content/yard.tuning.json` puts the player on `s5c_yard`, and one rival on a new start `s5c_yard_rival` at (−190, 0.02, −20), south of the props, with `content/scripts/yard_rival.json`.
  - The script runs throttle 0.3 and steer 0.7 for 5 s, then handbrake with steer 0.7 for 3 s. It stops with the handbrake because the brake pedal reverses below 1 m/s (D-FPHPJDPBSYO2GXX2).
  - Each loop ends at rest, so empirically the path repeats one rigid motion: a 139.1° turn and a 13.454 m move per loop. From loop 2 on, measured against loop 2 over 60 loops (earlier stock-Box3D probe `run15-rest.txt`), both repeat to within 0.03° and 1.2 mm, and the rival stayed on a bounded orbit of 7.18 m radius instead of drifting. Loop 1 starts from the spawn's settling and differs from loop 2 by up to 60.5 mm. Boundedness is empirical, not proven; Y1 is re-run after S5a's per-axle differential merges.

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

Prop measurements below were taken with the face-only Box3D patch in a scratch build (`U-MECBQ66COWG2SLAR-run35-props-faceonly.txt`), and car-pair measurements in `U-MECBQ66COWG2SLAR-run30-pairs-faceonly.txt` and `U-MECBQ66COWG2SLAR-run30-roll-faceonly.txt`, except where a row says stock (`U-MECBQ66COWG2SLAR-run30-*-stock.txt`). The paved-crossing and 60-loop Y1 measurements come from the earlier stock-Box3D run (`run15-rest.txt`), and the idle-host timing table comes from `run26-timing.txt` (scratch build).

### Props
The car coasts at 10, 20 and 30 m/s into one prop at rest. It strikes on the centre line and on the wheel line (x = half track 0.743, or 0.8 for the block), for the cone, the crate and the block: 18 runs of 3 s each.

| gate | bound | source | measured |
|---|---|---|---|
| P1 finite | every body finite every step: positions, orientations, linear and angular velocities, and the wheels' spin | the standing finiteness rule | all finite |
| P2a no deep penetration / tunnelling | on the chassis-frame relative-pose surrogate, exact convex SAT penetration depth into any chassis box stays ≤ 75 mm (`failed_boxes == 0` and `ambiguous == 0`, see P2a: no deep prop penetration below) | gates what the player sees as failure: a prop sinking deeply into the car or sweeping through it. Continuous maximum of convex SAT MTD over `t` is stateless (no episode qualification or open/closed rules), subdivision- and reversal-invariant, with a universal `±ε_step` error bound | 0 failed boxes and 0 ambiguous in all 18 runs (`run35`; 17 of 18 runs ≤ 5.96 mm, `crate 30.0 centre` 61.01 mm; `run34` manifold 65.67 mm); 96/96 named fixtures; 0 disagreements in translating (24,120 evals, 0 ambiguous), rotating (12,108 evals, 0 ambiguous, 0 witness failures), and mixed rot+trans (1,000 evals, 0 ambiguous, 0 witness failures) property tests |
| P2b no chassis corner in a prop | on every step, no corner of any chassis box lies inside the prop, by the prop shape's closest point: from geometry, not from reported contact | the bullet's purpose. Without a sweep, the chassis advances a whole step into a prop at rest before contact acts | bullet on: 0 in all 18 runs. Bullet off: 10 of the 18 runs fail, up to 149 corner-steps (crate, 10 m/s, wheel line). Reported, not gated: the deepest contact the solver saw was 65.7 mm with the face-only patch (crate, 30 m/s, centred, a corner of the crate under the front lip); without the bullet, cones reached 81.6 mm (run27) / 109.8 mm (run25) |
| P3 no throw | on the first contact step, take the **strongest-impulse touching car–prop manifold** (highest summed `total_normal_impulse`), its normal `n` (car to prop), its **maximum point closing speed** over that manifold's touching points, and the larger restitution `e = max(e_a, e_b)` of that manifold's shape pair (0.1 for cone, 0.05 for crate and block). Along `n`, the prop's speed gain after that step ≤ (1 + e) × closing + 3 m/s | one impact with restitution e. Box3D also pushes an overlap out at up to its contact speed, 3 m/s (`b3WorldDef.contactSpeed`, the world default) | every run within it. Against (1 + e) × closing alone, the worst is 1.015 (crate, 20 m/s, centred), which only the push-out allows; cones 0.35. Peak prop speed over car speed is reported, behavioural: up to 1.131 (cone, 20 m/s, wheel line), where the tyre's tread moves faster than the car |
| P4 no launch | the prop's `world_center` never rises more than 1.22 m above its rest height | the bonnet's top, from the chassis boxes ahead of the front axle | 0.483 m (block, 30 m/s, centred) |
| P5 Coulomb | over each contact pulse, the car and prop together change horizontal momentum by at most μ (M g Δt + ΔP_y). ΔP_y is their vertical momentum change; an episode still open at the run's end is closed there. μ is the largest product of the ground's friction with the friction of a shape touching it in that run, read from the active materials. As in C2, S5a's drag is disabled in these worlds, or its impulse subtracted | the ground is the only outside body, and its friction is at most μ times its normal impulse. The fixture asserts that: every run counts contacts with any non-static body other than the car and prop, and ground contacts whose normal is off vertical, and needs both 0 | both fixture counts 0 in every run; μ = 0.6975 (yard 0.9 × tyre 0.775). Worst 0.681 of the bound (block, 30 m/s, wheel line). First-pulse exchange, prop gain over the car's loss against a run without the prop, 0.567 to 0.944: reported |
| P6 struck | contact impulse > 0, and the prop ends ahead of its start along the car's travel | a prop the car meets is moved along | all; the smallest move was 14.66 m |
| P7 energy | the car and prop's mechanical energy, the suspension springs' stored energy included, never above its value at first touch | coasting; contacts only dissipate | never rose. Smallest drop after touch 94.8 J |

#### P2a: no deep prop penetration
P2a is explicitly a gate on the **chassis-frame relative-pose surrogate** $T_{\text{rel}}(t) = (\operatorname{lerp}(c_0, c_1, t), \operatorname{slerp}(q_0, q_1, t))$ between consecutive step poses, where $c_0, c_1$ are the prop's geometric centre in the chassis frame and $q_0, q_1$ its relative orientation. Instead of episode-based topological traversal qualification (which has no counterexample-free definition across arbitrary prop/box size ratios), P2a directly gates what the player sees as failure: a prop sinking deeply into a chassis box or sweeping through it.

- **Behavioural definition (strict continuous penetration depth).** For each physical chassis box $B$ (centre $c_B$, half-extents $h_B$), let the exact convex SAT penetration depth (Minimum Translational Distance, MTD) at time $t$ be
  $$D(t) = \min_{\hat{n} \in \mathcal{A}(P(t), B)} \operatorname{pen}(\hat{n}, P(t), B),$$
  where $\mathcal{A}(P(t), B)$ is the exhaustive (zero-dedup) SAT axis set: the 3 box axes, every nondegenerate prop triangle face normal ($\|\cdot\| > 10^{-12}$), and every nondegenerate cross product of a box axis with a unique undirected prop edge ($\|\cdot\| > 10^{-12}$). A box **fails** P2a iff $\max_t D(t) > \tau$ strictly, with depth ceiling $\tau = 75\text{ mm}$ ($\tau > 0$ excludes tangency and requires no zero-thickness core). There is no episode state, no open/closed rule, and no SAT-normal tracking: $\max_t D(t)$ is a continuous maximum, so it is mathematically subdivision-invariant and time-reversal symmetric.
- **Depth bound derivation, margin, and explicit scope boundary.**
  - Box3D's `linearSlop` is 5 mm, its `speculativeDistance` is 20 mm, and one 240 Hz step at 30 m/s is 125 mm.
  - Across the 18 shipped prop runs (`run35`, bullet on, face-only patch), 17 of 18 runs peak at **≤ 5.96 mm** (`crate 20.0 wheel` 5.96 mm; 16 others ≤ 0.77 mm), right at `linearSlop`. On the 18th run (`crate 30.0 centre`), a corner of the 500 mm crate tips under the front bumper into the 62.5 mm front cross-member (`box 403`) during the solver step and legitimately reaches **61.01 mm** in `run35` (matching Box3D's manifold 60.92 mm to 0.09 mm; 65.67 mm manifold in `run34`) before the solver pushes it back out over 12 steps.
  - Without the bullet (`bullet off`), the 30 m/s cone tunnels reach **81.72 mm** (`cone 30.0 centre`, `box 257`) and **108.14 mm** (`cone 30.0 wheel`, `box 257`, measured in the full 18-run bullet-off sweep), while P2b independently kills `bullet off` on 10 of 18 runs (up to 149 chassis-corner-steps).
  - Consequently, **$\tau = 75\text{ mm}$ is an empirical behavioural ceiling** (not derived from `linearSlop` or `speculativeDistance` alone) set between shipped `crate 30.0 centre` (61.0–65.7 mm; **9.3–14.0 mm** margin) and the bullet-off 30 m/s cone tunnels (81.7 mm centre, +6.7 mm; 108.1 mm wheel, +33.1 mm). As with C4, if a future change pushes `crate 30.0 centre` past 75 mm, implementation stops and reports to the owner rather than silently moving the bound.
  - **Scope boundary.** Any crossing whose peak penetration into a single box stays ≤ 75 mm (e.g. a 4 mm plate or 20 mm bar through a 4 mm panel, an edge clip within 75 mm of a panel's border, or a cone's narrow 120 mm tip alone clipping a 4 mm panel at 62 mm) is not flagged by P2a. For darg's shipped props (400–1000 mm) crossing the car's body, through-panel penetration reaches 130–502 mm ($\gg 75\text{ mm}$), deep non-exiting indents (150–320 mm) are now caught as visible failures, and P2b separately catches any chassis corner entering a prop.
- **Numerical method, proven error bound, and independent three-valued bands.**
  - **Conservative broadphase (no post-step distance prefilter).** `through_step` runs on every step. Endpoint prop AABBs are inflated by $\delta_{\text{arc}} + \varepsilon_v = \frac{1}{8} R_P (\Delta\theta)^2 + \varepsilon_v$ (with $\varepsilon_v = 0$ when $\Delta\theta = 0$). A step is skipped only when the inflated slab misses the union AABB of all chassis boxes; per-box evaluation skips only boxes whose box AABB misses the inflated slab.
  - **Substepping and exact vertex-displacement bound.** Each candidate step is split into $N = \max(1, \lceil R_P \Delta\theta / (2 \varepsilon_v) \rceil)$ equal substeps ($\varepsilon_v = 0.25\text{ mm}$; $N = 1$ with $\varepsilon_{\text{step}} = 0$ when $\Delta\theta = 0$) with orientation frozen at the midpoint $q_m = \operatorname{slerp}(q_0, q_1, (j + 0.5)/N)$, so every SAT half-space penetration $\operatorname{pen}_a(s)$ is exact linear in $s \in [0, 1]$ in `f64`, and $\exists s \in [0, 1] : D_{\text{frozen}}(s) > \text{thr}$ is an exact 1D slab check (`s_in < s_out`). Every vertex of $P(t)$ differs from $P_{\text{frozen}}(t)$ by at most $\varepsilon_{\text{step}} = 2 R_P \sin(\Delta\theta / (4 N)) \le \varepsilon_v$. Because $B$ is a fixed convex polytope, for every fixed $\hat{n} \in S^2$ we have $|\operatorname{pen}(\hat{n}, P(t), B) - \operatorname{pen}(\hat{n}, P_{\text{frozen}}(t), B)| \le \varepsilon_{\text{step}}$:
    - $D_{\text{frozen}}(t) > \tau + \varepsilon_{\text{step}} > 0 \implies P_{\text{frozen}}(t) \cap B \neq \emptyset$, so $\forall \hat{n} \in S^2, \operatorname{pen}(\hat{n}, P(t), B) \ge D_{\text{frozen}}(t) - \varepsilon_{\text{step}} > \tau$, proving $D(t) > \tau$ (**Fail**);
    - $D_{\text{frozen}}(t) \le \tau - \varepsilon_{\text{step}} \implies \exists \hat{n}^* \in \mathcal{A}(P_{\text{frozen}}(t), B) \subset S^2$ with $\operatorname{pen}(\hat{n}^*, P(t), B) \le \tau$, proving $D(t) \le \tau$ (**Pass**).
  - **Independent three-valued bands.** Each box accumulates two independent boolean flags across all steps: **Inner** (`inner_fail |=` any substep with $D_{\text{frozen}} > \tau + \varepsilon_{\text{step}}$) and **Outer** (`outer_fail |=` any substep with $D_{\text{frozen}} > \tau - \varepsilon_{\text{step}}$; when $\varepsilon_{\text{step}} = 0$, both check $D_{\text{frozen}} > \tau$ without ever overwriting `outer_fail` from `inner_fail`). By monotonicity ($\text{Inner} \implies \max_t D(t) > \tau \implies \text{Outer}$): `inner_fail` proves **Fail**; `!outer_fail` proves **Pass**; `outer_fail && !inner_fail` is **Ambiguous** and records its exact frozen peak-depth witness (`|D_frozen_peak - τ| ≤ ε_step`). Exact mathematical reversal symmetry holds because reversing a trajectory visits the same $(p_a, p_b, q_m, \varepsilon_{\text{step}})$ substeps in reverse order; bit-for-bit floating-point reversal agreement is verified numerically across all property tests. The gate requires `failed_boxes == 0` and `ambiguous == 0` on all 18 shipped runs.
- **Surrogate discrepancy against Box3D's sweep (`run35`).** Comparing the chassis-frame relative-pose surrogate (`lerp` + `slerp`) against Box3D's own sweep interpolation `b3GetSweepTransform` (`b3Lerp` on COM + `b3NLerp` on orientation, `distance.c:1178`, `solver.c:558`) transformed into the moving chassis frame, sampled at $s \in \{0.25, 0.50, 0.75\}$ (this is a sampled discrepancy against Box3D's sweep model, not a continuous maximum and not intermediate solver substep poses from `solver.c:220–221`): across all 12 crate and block runs, max vertex discrepancy is **0.00028–0.0192 mm** (**≤ 0.016 mm** on near-chassis candidate steps: `crate 30.0 centre` 0.01546 mm, `block 30.0 wheel` 0.01505 mm); across the 6 cone runs, **0.134–0.155 mm** at 10 m/s, **0.569–0.657 mm** at 20 m/s, and **1.061–1.389 mm** at 30 m/s (peaking at **1.389 mm** in `cone 30.0 centre`, where the 3 kg tapered cone tumbles rapidly and its AABB geometric centre is offset from its physical COM).
- **Evidence (`run35`).**
  - **18 shipped prop runs:** **0 failed boxes** and **0 ambiguous** in all 18 runs (`crate 30.0 centre` peaks at 61.01 mm; all other 17 runs ≤ 5.96 mm). `bullet off: cone 30.0 centre` fails with 1 definite failed box (81.72 mm, 0 ambiguous); `bullet off: cone 30.0 wheel` also fails at 108.14 mm.
  - **Named fixtures:** **96 / 96** pass (`0 WRONG`), covering all 84 prior fixtures (with verdicts updated where the 75 mm depth rule intentionally differs: 5 deep non-exiting indents of 150–320 mm now fail; 10 thin/edge-near crossings of 4–12 mm now pass) plus astra's 12 round-10 cases (`#1` `flat_plate` through `thick` 252 mm: 4 fail; `#2` `bar` sliding 1 mm inside `thick` top 6 mm: 3 pass; `#3` mixed rot+trans at `x = 0.5949` 5.1 mm: 2 pass, plus `75.10 mm` boundary mixed rot+trans verifying `Ambiguous` `2/2` preservation forward and reversed; `#4` both-open `thick` + `cube` 350 mm: 2 fail).
  - **Property tests (zero disagreements and zero witness failures required):**
    - Translating: **2,010** trajectories (10 targeted + 2,000 random across 7 cuboid pairs; 417 fail, 1,593 pass), **12,060** forward + **12,060** reversed = **24,120** evals: **0 disagreements**, **0 ambiguous** (`ok`).
    - Rotating (yaw, pitch, roll up to ±45° per axis): **1,009** trajectories (9 targeted + 1,000 random across 9 pairs including the 12-sided cone frustum; 337 ref fail, 672 ref pass), **6,054** forward + **6,054** reversed = **12,108** evals: **0 definite subdivision disagreements**, **0 reversal disagreements**, **0 ambiguous evals**, **0 witness failures** (`ok`).
    - Mixed rotating + translating (2–6 steps alternating rotating and purely translating steps): **500** trajectories (402 fail, 98 pass), **1,000** forward/reversed evals: **0 reversal disagreements**, **0 ambiguous evals**, **0 witness failures** (`ok`).

### Car pairs
Both cars coast on the arena, ground friction 0.9. Each run has a 3 s impact window, 3 s of settling, then 3 s of recovery, in which the striker holds the brake (reverse engages below 1 m/s, D-FPHPJDPBSYO2GXX2) and the struck car coasts. There are 19 scenarios:
- head-on: 10 + 10 and 20 + 20;
- rear: 15 into 0, and 30 into 5;
- side, at 90°, into a stopped car: centred at 5, 6, 7, 8, 10 and 15 m/s struck on its left; centred at 5, 6, 7, 8 and 10 m/s struck on its right; and 10 m/s on its front axle;
- glancing: 15 against 15 overlapping 0.2 m; 20 into 0 at 15° overlapping 0.5 m; 20 into 0 at 20°, offset 1.2 m.

A **manifold pulse** is a maximal run of consecutive steps on which the two hulls share a manifold point that is touching (positive normal impulse or negative separation). For C2, a pulse still open at the end of coasting (step 1,440) is closed there; for C4, an uninterrupted touching pulse retains its opening velocity across the settling boundary through recovery. A **geometric pulse** is a maximal run of consecutive steps on which the two contact hulls overlap geometrically (`MTD > 0`), independent of the manifold.

**Measurement windows** (2,160 steps total per run):
- **All 2,160 steps (impact + settle + recovery, including steps before first contact):** C1 (finite), C4 (both manifold and geometric MTD), C5 peak hub error, C8 (hull–world).
- **Coasting (impact + settle, 1,440 steps):** C2 (Coulomb) and C3 (energy), because recovery applies powered braking/reverse.
- **End of settling (step 1,440, before recovery):** C5 settled hub error and C7 (upright/rollover).
- **End of recovery (step 2,160):** C6 (separation).

| gate | bound | source | measured (hull 40 × 1.03, face-only patch) |
|---|---|---|---|
| C1 finite | every body of both cars finite on every step (all 2,160 steps): positions, orientations, velocities, the wheels' spin | the standing finiteness rule | all finite |
| C2 Coulomb | over each contact pulse in the coasting window (1,440 steps), the pair changes horizontal momentum by at most μ (M g Δt + ΔP_y), μ = 0.9 × 0.775; episodes still open at the end of settling are closed there. S5a's drag is disabled in these worlds, or its impulse subtracted | as P5. Hull against hull is internal to the pair | worst 0.945 of the bound (glancing 20° offset 1.2), then 0.882 (side 15). Head-on 10 + 10: ΔP 893 N s in 49.4 kN s of contact impulse |
| C3 energy | the pair's mechanical energy, springs included, never above its value at first touch, on every step through settling (1,440 steps) | coasting; chassis restitution 0 | always fell. Smallest drop 7.0 kJ (side 5) |
| C4 overlap | checked on all 2,160 steps by **both** (a) deepest manifold overlap over each uninterrupted manifold pulse (not split at step 1,440) and (b) independent geometric penetration depth — **exhaustive** full-SAT **Minimum Translational Distance (MTD)** of the two contact hulls at their post-step poses, computed directly in a **common local frame (hull A's local frame) in `f64`** with a local-AABB `f64` reject (no `f32` GJK precheck and no axis deduplication) over all nondegenerate face normals of both hulls and all nondegenerate edge-direction cross products (`\|e_a × e_b\| > 1e-12`) — over each geometric pulse. Both must stay ≤ V · Δt + slop. V = \|v_a − v_b\| + \|ω_a\| r_a + \|ω_b\| r_b, taking the larger of the velocities **before the pulse's opening step** and **before the preceding step** (both sampled before that step's collision acts); `r` is each chassis's **hull-vertex reach**, `max_v \|v − local_center\|` over its contact-hull vertices (2.770 m, rotation-invariant). Δt is the 240 Hz step; slop is Box3D's linear slop, 5 mm. Diagnostic manifold-vs-MTD comparisons align both at the same pre-step pose `T(i)`, distinguish no touching contact from a measured zero separation, log missing-contact (`MTD > slop` and no touching contact) and shallow-contact (`MTD > slop` with touching overlap `< 0.5 × MTD`) hidden runs separately, and restrict `arrival_lag_steps` to true arrivals (`MTD(T(i)) ≤ 0`, `MTD(T(i+1)) > slop`, no touching contact on step `i`). A regression test verifies that the geometric MTD check catches hidden overlap when reported contacts remain shallow throughout | collision runs once per step, so `V · Δt` is an **opening-speed travel estimate** (not a physical guarantee even within the opening step if forces accelerate a body), and holding the opening `V` fixed across a pulse is a **behavioural ceiling**. No credit is taken for Box3D's 20 mm speculative margin (4 clipped points on one face). Box3D computes manifold separations at pre-step poses before solving while the geometric gate checks post-step poses; the independent exhaustive `f64` geometric MTD check catches stale or missing manifolds even if they never reform, with no deduplication approximation | face-only patch (`run30`, exhaustive zero-dedup `f64` SAT used directly — also cross-checked in `f64` before any `f32` cast against deduplicated SAT on the 19 shipped scenarios: 7,563 local-AABB candidates including 2,702 zeros, 0 zero-mismatches, max diff `8.88e-13 mm`; and across all 29 face-only pair and roll runs including variants and mutations: 12,025 candidates including 4,135 zeros, 0 zero-mismatches, max diff `≈ 1.33e-12 mm` / `≤ 1.34e-12 mm`, identical pulse counts/boundaries/margins): **0 of 19** scenarios fail either check. Smallest manifold margins: **2.57 mm** (side 7 left), **4.04 mm** (side 10 right), **4.89 mm** (side 6 right), **5.64 mm** (side 15 left), **5.88 mm** (side 10 front axle). Smallest exact geometric MTD margins: **3.60 mm** (side 7 left), **4.69 mm** (side 6 right), **5.02 mm** (side 10 right), **5.64 mm** (side 15 left), **5.73 mm** (side 10 front axle). Same-pose hidden overlap: 0 missing-contact and 0 shallow-contact steps in 18 of 19 scenarios (9 consecutive missing-contact steps, 0 shallow-contact, peaking at 6.06 mm in side 7 left, inside its C4 bound); `arrival_lag_steps` ≤ 1 everywhere. Stock Box3D (`run30`, exhaustive `f64` SAT directly) fails manifold C4 in **5** scenarios and exact geometric MTD C4 in **6**: front axle **71.94 vs 38.31 mm** MTD (excess 33.63 mm; manifold fails at step 359 with 71.94 vs 36.60 mm, excess 35.34 mm; 13 consecutive hidden steps: 7 missing-contact peaking at 67.56 mm at step 358, 6 shallow-contact peaking at 44.69 mm at step 353); side 10 left manifold fails **30.14 vs 25.33 mm** (and 7.84 vs 7.47 mm) while geometric MTD fails in a separate pulse at **15.03 vs 9.14 mm** (198 hidden / 189 consecutive union: 82 missing, 116 shallow); side 5 left **20.52 vs 13.04 mm** MTD (manifold fails 20.53 vs 15.62 mm; 69 consecutive shallow-contact hidden steps, 0 missing); side 6 right **43.75 vs 42.41 mm** MTD (133 hidden / 111 consecutive union: 45 missing, 88 shallow; manifold fails 27.62 vs 8.48 mm); side 7 right **28.71 vs 11.03 mm** MTD (manifold fails 22.28 vs 20.81 mm; 49 hidden / 23 consecutive union: 21 missing, 28 shallow); side 8 right **8.462 vs 8.439 mm** MTD-only at step 778 (**confirmed directly by exhaustive `f64` SAT**: 0.0236 mm excess; 54 hidden / 44 consecutive union: 31 missing, 23 shallow) |
| C5 joints | every hub's error from its joint line ≤ 30 mm on every step (all 2,160 steps, before and after first contact), and ≤ 5 mm at the settle boundary (step 1,440) | the landing gates' peak and settled joint bounds (landing_tests) | peak 18.03 mm (side 15, step 354), otherwise ≤ 9.20 mm across all 2,160 steps; settled ≤ 1.49 mm |
| C6 separation | at the end of recovery (step 2,160), the cars are not touching | no locked or wedged pair | every scenario separated |
| C7 upright | every struck car settles (step 1,440) with lean < 5°, except the scenarios the owner's answer to question 3 lists | the owner's call on side-impact rollover | upright (≤ 0.6°): head-on, rear, glancing; centred side hits at 5 and 6 m/s from both sides, and at 7 m/s struck on its right. Rolled onto its side (93.6–93.7°): centred at 7 m/s struck on its left, 8 and 10 m/s from both sides, and 10 m/s front axle (93.6°). Rolled onto its roof (179.3°): centred at 15 m/s struck on its left |
| C8 hull meets no course shape | zero hull–WORLD contact manifolds (any contact pair between a HULL shape and a WORLD shape, even at zero impulse) on every step (all 2,160 steps); the filter-matrix test independently enforces the category/mask exclusion | the filter matrix | 0 in every run |

Not gated, reported: overlap persisting from step 12 of a pulse on, collected **during coasting only** (steps 0–1,439). A solver-decay bound for it does not hold here, since the cars keep pressing through a pulse. The worst was 28.9 mm (head-on 10 + 10), well inside that pulse's C4 bound of 87.7 mm.

### Why side hits roll the struck car
Measured in each centred side hit:
- **The contact.** It acts 0.21 to 0.39 m above the struck car's centre of mass.
- **Measured peak roll kinetic energies.** The struck chassis's measured peak roll kinetic energy was 0.90 kJ at 5 m/s, 1.46 at 6, 1.95 at 7 struck on its left and 1.98 on its right, 2.50 and 2.58 at 8, 3.87 and 3.97 at 10, and 10.4 at 15; 2.88 kJ on the front axle. (These are recorded observations, not a proof that the initial impact lacked energy to tip the car: translational energy can transfer into roll during continued contact.)
- **Continued contact.** The cumulative car-to-car contact roll impulse keeps growing after first touch: at 8 m/s struck on its left, from 3.0 to 5.1 kN m s while the lean reaches about 45°, while net chassis roll momentum stays lower than the cumulative contact roll impulse alone (the probe did not separate tyre friction from suspension forces).
- **Consistent with the friction experiment.** With tyre friction lowered to 0.4, the 10 m/s centred hit stays upright: peak lean **21.52°**, settled lean **0.028°**. With hull friction 0, it still rolls onto its side (93.7°). That is consistent with the striker's hull pushing high while lateral tyre grip resists sliding.
- **Where it changes.** Centred hits stay upright at 5 and 6 m/s from both sides and 7 m/s struck on the right; they roll onto the side (93.7°) at 7 m/s struck on the left and at 8 and 10 m/s from both sides, and onto the roof (179.3°) at 15 m/s. The 10 m/s front-axle hit also rolls onto the side (93.6°).
- **No recovery after a roll.** S5b's recovery is a manual reset.

### Mutations
Each is run against the finished gates. The table gives the gate that kills it, and the design probe's measured evidence for it.

| mutation | killed by | evidence |
|---|---|---|
| bullet off | P2b (and P2a on `cone 30.0 centre` / `wheel`) | 10 of 18 prop runs left a chassis corner inside the prop, up to 149 corner-steps; `cone 30.0 centre` (81.72 mm) and `cone 30.0 wheel` (108.14 mm) also fail P2a's 75 mm depth bound (0 ambiguous) |
| the Box3D fix absent (stock pin) | C4 | 5 scenarios fail manifold C4 and 6 fail exact geometric MTD C4; front axle fails geometric MTD C4 by 33.63 mm (71.94 vs 38.31 mm bound) and manifold C4 by 35.34 mm (71.94 vs 36.60 mm bound) |
| wheels meet hulls and wheels | C5 | glancing 15 against 15: a hub 41.5 mm off its line (C2 also failed, 6.8 of its bound) |
| detail boxes meet each other | the filter-matrix test | no pair gate sees it: rear 30 into 5 gave the same numbers, as the hull keeps the boxes apart |
| course shapes, or the paved mesh, on the default category | the filter-matrix test and C8 | 2,371 hull–world manifolds (face-only; 3,803 on stock) in side 10 |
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
- S3: a reset restores every vehicle, every prop, the pose histories and the rival's counter, and keeps the tick and the targets. Every car comes back in high range with its prior refused-range indication cleared, and in 1st with no shift; a `change_range` request coincident with the reset step is evaluated against that post-reset state. A brake held on the reset step re-enters reverse from rest for each car that holds it. It is tested mid-script, mid-shift, on the first step of a multi-step frame, and with different commands per vehicle (including independent range-refusal state per car).
- S4, the rival's commands, on the actual sequence through `darg`'s driver:
  - after a reset, the reset step is step 0 and gets frame 0's command; the sequence matches a fresh start's, step for step;
  - a range request in a held script segment is delivered once, across zero-step display frames and multi-step frames;
  - a reset clears a pending carried request;
  - rival scripts with `frame_hz > step_hz` are refused at load.
- Y1: the undisturbed loop.
  - Each loop's motion is the rival's relative planar transform from that loop's start to its end: the move in the start's own frame, and the turn. The suite compares every loop from loop 2 on with loop 2, and the loop's swept path, every step's position in the loop's start frame, with loop 2's.
  - The tolerances are empirical, set at about four times the spread measured over 60 loops: 5 mm in the move and the path, 0.1° in the turn. Measured from loop 2 on (earlier stock-Box3D run `run15-rest.txt`): move ≤ 0.67 mm in x and 1.03 mm in z, turn 0.024°, path 1.13 mm. Boundedness is empirical, not proven.
  - Every step, the suite checks that every body is finite and that the rival stays at least 5 m from the nearest prop and inside the yard less 3 m.
  - It runs 4 loops in two arrangements after S5a's per-axle differential has merged: the shipped yard arrangement (player on `s5c_yard`, rival on `s5c_yard_rival`) and with the starts swapped (rival on `s5c_yard`, player on `s5c_yard_rival`). Loop 1 is excluded from the comparison: it starts from the spawn's settling (60.5 mm off loop 2).
  - Recorded, not in the suite, over 60 loops (115,200 steps, `run15-rest.txt`): x −204.1 to −189.7 and z −25.1 to −10.7, against a yard of x −220 to −160 and z −40 to 40; nearest prop 28.67 m and nearest player 12.06 m; finite on every step.
  - Kicked sideways at 6 m/s in loop 10 (reported separately, `run15-rest.txt`): the orbit's centre moved, and the rival reached x −185.35, with the nearest prop at 27.98 m.

### Cost
Each step's cost is timed around the rival's `car::apply` and `sim::step` together, in ms. The simulation step's budget at 240 Hz is 4.17 ms, and a 60 Hz frame runs 4 steps (16.67 ms simulation budget; rendering is excluded).

- **Acceptance.**
  - Sustained: the worst 1 s mean (240 steps) ≤ 4.17 ms, so the simulation keeps up with real time over any second.
  - Simulation-budget overrun: no 60 Hz 4-step group takes over 16.67 ms. Four-step groups over 8.33 ms (half of a 60 Hz frame budget) are reported as headroom.
  - Measured in plan step 6 on an idle host. If either fails there, the step stops and reports it to the owner.
- **Whole run against contact.** Each pair run is timed whole: the impact window, settling, and the recovery, in which the striker drives itself in reverse. Its contact steps are timed apart; because contact-only samples are concatenated across pulses rather than contiguous real-time windows, only their per-step mean, p99 and max are reported.

Measured three times each (`run26-timing.txt`, host load 2.6 to 3.7 on 16 cores):

| case | mean | p99 | max | worst 1 s mean | 4-step groups over 8.33 ms | 4-step groups over 16.67 ms |
|---|---|---|---|---|---|---|
| head-on 20 + 20, whole run | 0.88 to 1.17 | 2.11 to 2.81 | 3.39 | 1.93 to 2.17 | 9 to 49 of 540 | 0 |
| glancing 20°, whole run | 1.99 to 2.22 | 2.27 to 3.24 | 3.58 | 2.10 to 3.01 | 95 to 181 of 540 | 0 |
| side 10, whole run | 0.83 to 0.86 | 2.00 to 2.09 | 2.39 | 1.91 to 1.95 | 0 to 6 of 540 | 0 |
| side 10, contact steps (370) | 1.52 to 1.54 | 2.01 to 2.10 | 2.19 | — | — | — |
| glancing 20°, contact steps (18) | 2.00 to 2.96 | 2.24 to 3.15 | 3.15 | — | — | — |

- Every case meets both acceptance limits on this host (and in the face-only `run28` pair runs, worst 1 s mean was ≤ 2.64 ms with 0 four-step groups over 16.67 ms across all 19 scenarios).
- Under heavy competing load (12 to 19 on 16 cores), the same pair runs reached p99 6.24 ms and up to 6 simulation-budget overruns over 16.67 ms (rear 15, glancing). That is why acceptance is measured idle.
- Other cases (earlier stock-Box3D run `run15-rest.txt` under load, not the same patched timing scope as `run26`): the paved crossing at 30 m/s, 0.99 mean and 1.34 p99 shipped, against 0.54 and 0.65 today; Y1 over 60 loops (timed around `sim::step` only, after rival `car::apply`), mean 0.85, p99 1.34, worst 1 s 1.31, 0 four-step groups over 16.67 ms and one of 28,800 over 8.33 ms. Props in contact (`run27`, face-only patch): mean 0.93 to 1.16 ms.
- `stepper`'s MAX_STEPS_PER_FRAME (8) drops the time a frame cannot catch up, so a slow second does not snowball. A slow step still delays the frame it falls in.
- **Wall time** of the new tests stays within the suite's budget: props, 18 × 720 steps, under 45 s; pairs, 19 × 2,160 steps, under 100 s; Y1, 2 starts × 4 loops, under 25 s. Measured (`run30`, face-only): the 19 shipped pair runs took **60.64 s** of simulation plus **6.63 s** for exhaustive zero-dedup `f64` SAT (~67 s total; all 25 runs of `pairs` running both dedup and exhaustive SAT in parallel took 105.04 s, and the 4 `roll` runs took 13.16 s); the 18 prop runs plus 4 bullet-off mutations, 96 P2 fixtures and the 3,519-trajectory (37,228-evaluation, translating + rotating + mixed) P2a property test took **75.90 s** in `run35` under heavy host load (~33 on 16 cores; stateless P2a does strictly less work per step than `run34`'s 42.82 s lightly loaded run); Y1's 4 loops took 6.6 s (`run15-rest.txt`). (The earlier 76 s figure in `run28` was for the superseded pruned SAT.)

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
- **The Box3D fix is a dependency.** S5c's code waits on it: Box3D / `goose_physics` takes the face-only change, then darg's pin moves as a change of its own. The fix was measured in a scratch build and standalone C fixtures only. If upstream takes a different fix, C4 (both manifold and independent geometric MTD) decides whether it serves.
- **C4's margin is thin in sustained contact.** Across the 19 shipped scenarios, the smallest manifold margin is **2.57 mm** (side 7 left) and the smallest exact geometric MTD margin is **3.60 mm** (side 7 left). The unshipped `hull friction 0` variant also passes both checks under exact full-SAT MTD (manifold margin **0.23 mm**, geometric MTD margin **0.37 mm**, 10.17 mm worst MTD; the earlier 0.39 mm excess was an artifact of pruned SAT). If a shipped scenario fails C4 in the suite, the step stops and reports it to the owner; the bound does not move.
- **The manifold can miss a corner even with the fix**, since Box3D's manifold holds at most 4 points clipped from one reference face. The independent geometric MTD check catches hidden overlap regardless of what the manifold reports.
- **The hull is a Box3D reduction.** Its faces depend on the reducer, which a pin bump could change. The enclosure test and C4 would catch that.
- **The hull is convex.** It closes over the pickup bed and the gap under the bumpers, so another car stops at the hull, not at the boxes.
- **Step cost under load.** On a heavily loaded host, pair runs had up to 6 four-step simulation-budget overruns over 16.67 ms. Acceptance is on an idle host (simulation only, rendering excluded); the windowed drive (question 3) is the check on a player's machine.
- **Sequencing.** S5a is changing car internals (including a per-axle differential, open by default, lockable), tuning and sim's controls in parallel, and S5b adds range and gearbox state. S5c depends on neither S5a's superseded load-split assist nor the differential, but step 1 touches every `s.car`, so S5c's code steps start after S5a has merged; the seam is coordinated with S5b. Y1's final numbers come from S5a's merged drivetrain.

## For the owner
Questions 1, 2 and 4 are needed before implementation starts. Question 3 is asked after the windowed drive.

1. **Where the rival drives.** (a) Recommended: on the prop yard, south of the props. It runs a 5 s arc, then a 3 s handbrake stop, so empirically it orbits a fixed point at up to 6 m/s, 28 m or more from the props. Conditional on Y1 passing under S5a's merged per-axle differential. (b) In the arena, from starts s5c_arena_a, b and c: more room, but no props.
2. **How it looks.** (a) Recommended: the same 4x4, tinted one colour (`rival_tint` in look.json, e.g. a warm red). (b) Untinted. A blueprint of its own is out of this slice (B-XEEGLPHZWN2XK66L).
3. **Side hits roll the struck car** (Why side hits roll the struck car). Centred side hits stay upright at 5 and 6 m/s (both sides) and 7 m/s (struck on the right); they roll onto the side (93.7°) at 7 m/s (struck on the left) and at 8 and 10 m/s (both sides), and onto the roof (179.3°) at 15 m/s. The 10 m/s front-axle hit also rolls onto the side (93.6°). Recovery after a roll is a manual reset. After driving it in the windowed build: do those outcomes feel acceptable? (a) Recommended: accept them, and exempt those scenarios in C7. (b) Less rollover, as follow-up work after S5 (lowering lateral tyre grip is the lever consistent with the friction experiment: with tyre friction 0.4, the 10 m/s centred hit stayed upright with 21.52° peak lean and 0.028° settled lean).
4. **Is the rival always there?** (a) Recommended: only with `--tuning-override content/yard.tuning.json`, so the default launch and every test keep one car. (b) In the shipped tuning, always.
