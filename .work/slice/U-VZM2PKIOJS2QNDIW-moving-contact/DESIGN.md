# Design

## Problem
Everything the 4x4 has met on the C3 line is static or kinematic. S3 put the prop yard's loose props into the world (12 cones of 3 kg, 5 crates of 25 kg, 3 blocks of 150 kg, content/course/arena.json; D-YSJDWFH3TAOY6YOA) and S4 drives one 4x4 among them, but nothing holds what happens when it hits one, and there is no second car to hit. S5c proves contact with things that move back: the props under the 4x4, and a second 4x4 on scripted input, through the same `command::Command` boundary as the player's (D-F3G7J4PTL2L7V7IN, D-ZAA42NSQAI672DDV), that hits and is hit.

Two facts of Box3D set most of the risk, and they are the same here as on the Goose line, since the engine and the assembly are:
- Collision runs once per step. Between steps Box3D sweeps a body only against static ones, and a bullet against non-bullet bodies; it sweeps no bullet against another bullet. Two cars can close by a step's travel before either sees the other.
- The chassis is the assembly's 742 boxes, some 4 mm thick (`chassis::boxes`).

### The authority
The authority is the Goose slice U-MECBQ66COWG2SLAR at d4e4fb3, which holds its four criteria and nothing else: the slice was opened there and designed afterwards. Its design was written on the branch `slice/moving-contact` of bvbahr/darg, last at 164b5f1c (2026-12-16 22:44, read in the pomar checkout; the Goose checkout's fetch stops at 056da3d), through fourteen review rounds, three owner sheets (s5c-tunnel, s5c-rival, and question 3 left for after the drive) and design probes whose figures it records; none of its code was written. That design is the "revision" the Goose owner's differential direction waits on (Goose project Log, d4e4fb3) and the milestone PLAN's wave C ordering names. This slice carries it as its design input, the way S4 carried the delivered Goose S4: its mechanisms, gates, thresholds and method kept, its measured figures recomputed on this line as predictions beside the gates, its owner's rulings carried where no other line ruled otherwise (Already settled), and its one narrowing of a d4e4fb3 criterion put to the owner (question 2). The pomar line has no S5c.

The Goose design is cited below as G5c, at `164b5f1c:.work/slice/U-MECBQ66COWG2SLAR-moving-contact/DESIGN.md`.

## Approach

### The pieces, and where each lives
| piece | where | new or changed |
|---|---|---|
| Box3D's cached hull manifold fixed | physics/box3d at its pin, with the fix carried as question 1 rules; mise-tasks/box3d, toolchain/box3d.json, mise-tasks/pins | changed: a change of its own, before any other code |
| The vehicles of a simulation | src/sim/sim.c3 (`Sim.vehicles`, `Sim.player`, `Sim.step` taking one command per vehicle, `Sim.recover`) | changed: `Sim.car`, `home`, `body` and `wheels` become one `Vehicle` each |
| Body identity | src/sim/sim.c3 (`Sim.owner`) | new |
| The contact configuration: categories, the bullet chassis, the contact hull | src/sim/contact.c3 (new), src/sim/solid.c3 (the categories), src/sim/vehicle/car.c3 (`build` taking the configuration), content/tuning.json (`vehicle.contact_hull`) | new, and car.c3's `category` parameter widened |
| Box3D calls the configuration needs | src/physics/calls.c3, toolchain/sim-boundary.json | new listings, each with its layout or readback test (D-YFPQ5EF6GBBXZDT3) |
| Geometric gauges: exact f64 SAT depth of a convex solid in a box and between two hulls, P2a's swept classifier | src/scenario/gauge.c3 (test-only root, pure) | new |
| The prop and pair gates | src/sources_tests/prop_contact_tests.c3, vehicle_contact_tests.c3, on src/scenario | new |
| Rivals in the tuning | src/sim/tuning.c3 (`rivals`), content/tuning.json (`"rivals": []`) | new key and its refusals |
| The looped script and the rival driver | src/input/script.c3 (`Script.looped_command_at`), src/input/rival.c3 (pure), src/loop/frame_plan.c3 and src/app/main.c3 (one command per vehicle per step) | new |
| The yard override and the rival's script | content/yard.tuning.json, content/scripts/yard_rival.json, a start `s5c_yard_rival` in content/course/arena.json | new content |
| Drawing, tint, overlay, camera | src/view/car_drawing.c3 (parts per vehicle), content/look.json (`rival_tint`), the overlay's lines, src/render_check | changed |

### A Box3D fix comes first
G5c found that `b3CollideHulls` (src/convex_manifold.c, the cached face-axis branches) reuses last step's reference face while the clipped points' separation has moved less than the linear slop, without comparing the deepest support vertex it has already computed. A corner past the clip boundary can then sink into an adjacent facet unseen: on stock Box3D the 10 m/s front-axle hit sank 71.9 mm before the manifold re-formed, and stock failed C4 (below) in five scenarios by the manifold and six by exact geometry. The face-only fix adds, to both cached face branches, the guard `separation > localCache.separation - linearSlop`, falling through to the full search otherwise. With it, all 19 pair scenarios passed C4, and resting, sliding and clipped-overhang contacts kept their cache (G5c, "A Box3D fix comes first"). The upstream report is drafted, not filed (/opt/coding/share/darg/upstream/box3d-cached-face-manifold.md).

The C3 line pins Box3D itself, at the Goose line's revision f555ee4 (D-X6QECLN7S6XDHDR5, toolchain/box3d.json), where the Goose line reaches it through goose_physics. So this line cannot take the fix by moving a package pin as G5c planned; how it carries it is question 1. Whichever way, it lands as a change of its own with the suite green (AGENTS.md, Pins and bumps), before any other S5c code: PR 1 merges before either lane starts (Pull requests), since prop contacts are hull against box-hull manifolds too and every gate rests on them. Its tests go through the C3 binding, each comparing the cached manifold with a fresh full search (`b3CollideHulls` with an empty cache) at the same poses on every step:
- the reproducing two-hull fixture of the upstream draft (a two-facet chamfered slab against a box), A against B and B against A: the pinned revision reports about -2 mm against the fresh -123.7 mm, the fixed one matches the fresh manifold;
- resting and sliding face contacts over 100 steps: 99 of 99 cache hits, no contact lost, and every step's contacts matching the fresh search's in count, normal and separation;
- the clipped overhang (a board tilted -2 degrees pivoting on a smaller box's edge, its deepest support vertex outside the reference face, 100 steps): one miss on the tilt, then 98 of 99 hits, no contact lost, and no normal or separation mismatch against the fresh search (stock stays on the stale face with 99 of 99 normal mismatches).
The matching tolerances are the ones G5c's C fixtures used, read from the upstream draft; the test states them.
`b3CollideHulls` is a test's machinery, not a call the game makes, so the test declares it as the teardown hooks are declared and it is never listed (D-YFPQ5EF6GBBXZDT3). C4's stock-pin mutation (Mutations) shows the fix is what the pair gates rest on.

### More than one vehicle
- **The list.** `sim::Vehicle { car::Car car; pose::Transform home; pose::Pose body; pose::Pose[rig::CORNERS] wheels; }` takes the place of `Sim`'s `car`, `home`, `body` and `wheels`. `Sim` holds `Vehicle[MAX_VEHICLES] vehicles` and a count; vehicle 0 is the player's and `Sim.player()` names it. `MAX_VEHICLES` (4) is a mechanism limit, a fixed capacity so that no list is allocated in the simulation (L-5PY4XW2VQQH7XMZM). Every reader of `sim.car` and the poses (the app, the drawing, the overlay, render_check, the tests) goes through `Sim.player()` or the list.
- **Per-car state stays in the car.** Whatever a car carries between steps, the gear today, and S5a's differential and S5b's gear hold as they land, lives in `car::Car`, one per vehicle, so the list carries it without a second copy and each car's drivetrain reads only its own wheels. That is the seam S5a's differential measurement needs to know of, and why it waits on this design (milestone PLAN, Wave C).
- **Construction.** `sim::create` takes the vehicles' starts, the player's first, and builds the course, then every vehicle in order, so a one-vehicle world keeps today's body order (D-YSJDWFH3TAOY6YOA) and its trajectories bit for bit, compared against a build of PR 2's own parent commit, not a recording. Each vehicle passes the spawn check S4 built (`Sim.spawn_is_clear`), which also sees the vehicles built before it. It refuses, naming what: no vehicle, more than `MAX_VEHICLES`, a start the course lacks, a start given twice, and two starts whose envelopes, placed at each start, overlap. All vehicles share the player's rig and assembly; a rival of another blueprint is B-XEEGLPHZWN2XK66L.
- **Stepping.** `Sim.step` takes one command per vehicle, a slice whose length must equal the count (a contract, so no call leaves a vehicle undriven). Each vehicle's controls come from its own command and its own car's speed through `controls::from_command`. The single-command form goes.
- **Reset is the world's.** A command of any vehicle with `reset` set runs `Sim.recover` before the step, as S4 built it for one car: the clock to zero, every target at the first pose of its path, every prop at its authored pose, and now every vehicle placed at rest at its start with its car's state made new (`Car.place`), every pose history settled; the step that resets takes no vehicle's command (S4's rule, so a pedal held through the press kicks no car from its start). Scripts never set `reset` (`script::SEGMENT_KEYS`), so only the player resets. A per-vehicle reset matters only with several players (Out).
- **Body identity.** `Sim.owner(body)` answers `Owner { kind (vehicle, element, target, prop), index, part }`, a vehicle's part its chassis or wheel i, looked up from what the simulation already holds rather than a second record in Box3D's user data. The gates use it to count what a car touched; `wheel::read` keeps counting any contact but its own chassis as ground, so a wheel on a prop is supported.

### The contact configuration
Set by src/sim/contact.c3 on every vehicle as `car::build` makes it, and on the course as course_world builds it. Box3D lets two shapes meet only when each one's category intersects the other's mask (physics/box3d/src/shape.h:148), and its default is every bit for both. The course's shapes already carry a category of their own for queries (`solid::ELEMENT`, `TARGET`, `PROP`; course_world.c3), the paved regions' mesh among them, but their masks are the default, and so are the W scenarios' own grounds and obstacles, built on `physics::default_shape_def()` with neither set: src/scenario/fixture.c3:186, harness.c3:154 and 209, ground.c3:36, and obstacle.c3 and tilt.c3 as PR 3 finds them. S5c gives every one of them, and the vehicle's shapes, an explicit category and mask:

| shape | category | meets |
|---|---|---|
| course: elements and the paved mesh, colliding targets, props, a scenario's own ground and obstacles | ELEMENT, TARGET, PROP | each other, DETAIL, WHEEL |
| a non-colliding target | TARGET | nothing (as now) |
| the chassis's detail boxes | DETAIL | the course |
| the chassis's contact hull | HULL | HULL |
| the wheels | WHEEL | the course |

- **The chassis is a bullet**, so it sweeps against the props, which are dynamic non-bullets, and stops at one instead of advancing a step into it. On the Goose probe, 7 of 18 prop runs without it left a chassis corner inside the prop (P2b) and one went deeper than P2a's bound.
- **Two vehicles meet hull against hull only.** Wheels meet the course, props included, and nothing of another car: a wheel caught on another car's hull pulled its hub 41.5 mm off its joint line on the Goose probe, past C5's 30 mm. The cost is visual: a tyre reaches 30 mm past its own hull's side and below its floor, so another car can show inside that part of a tyre, and a car rides onto another on its hull, not its wheels.
- **The contact hull** is one convex hull of the chassis boxes' corners, the only part of a chassis another vehicle meets. Box3D refuses a hull of more than 128 faces and the full one has 133, so it is reduced to at most `vehicle.contact_hull.max_vertices` (40) by `b3CreateHull`, and its vertices then scaled by `vehicle.contact_hull.growth` (1.03) about the centre of their bounds and made a hull again, which on the Goose probe left the worst box corner 0.95 mm outside, against 24.9 mm unscaled. Both figures are content, chosen values a designer might move (PILLARS.md, content holds values), so they are checked where they are read. The tuning refuses, naming the key, `vehicle.contact_hull.max_vertices` outside 4 to 128 (Box3D's `B3_MAX_HULL_VERTICES`; `b3CreateHull` would clamp it silently, physics/box3d/src/hull.c:2051) and `vehicle.contact_hull.growth` outside 1.0 to 1.10 or not finite. Building a vehicle then refuses, naming `vehicle.contact_hull`, a hull Box3D does not make (a null from `b3CreateHull`, before or after the growth) and a hull that leaves any chassis box corner more than 1 mm outside, so a pair that passed the ranges but encloses badly stops `sim::create`, and a reload keeps the running world with the reason (S4's rule). Each refusal has its test. The hull is massless (density 0, the body's mass data not updated), so the chassis keeps the rig's mass, centre and inertia, set last as now (L-6JJLEMEGT4QHZDLX); its friction is the chassis's (`vehicle.chassis_friction`), so two hulls grip at the product (D-G56RCNKVLOCELJNC's multiplying rule).
- **New Box3D calls**: the bullet flag (the body definition's `is_bullet`, already in the binding's `BodyDef`, or `b3Body_SetBullet`) and its readback `b3Body_IsBullet`; a filter readback (`b3Shape_GetFilter`) for the matrix test; and `b3Shape_GetClosestPoint` for P2b's chassis corner against a prop shape; each joins the audited list in a reasoned group with its test (D-YFPQ5EF6GBBXZDT3). The filters are shape data, not the contact filter callback D-PV3AU6XJN4FGTJT5 leaves unbound (Already settled).
- **Tests**: the filter matrix read back from every shape of a two-vehicle world on the shipped course and of each W scenario's world; every chassis box corner inside the hull to 1 mm; the hull's refusals; mass, centre and inertia unchanged bit for bit; the chassis a bullet; the paved crossing at 30 m/s across the arena giving the same end speed and grounded count with the configuration and without it (the Goose probe: 29.486 m/s both, the hull touching nothing); the W suite green with its gates unchanged.

### The gauges
P2a and C4 need a depth that a manifold cannot be trusted for, since C4 exists to catch a manifold that misses one. Both are pure geometry in a test-only module, f64 throughout:
- the exact penetration depth (minimum translational distance) of a convex solid in a box, and of two convex hulls, by an exhaustive separating-axis search over every face normal and every nondegenerate edge-pair cross product (length over 1e-12), with no deduplication of axes and an AABB reject first;
- P2a's swept classifier, as G5c's "P2a: no deep or body-through prop crossing" specifies it: on the chassis-frame relative pose between consecutive steps (centre by lerp, orientation by slerp), each candidate step split into substeps whose orientation is frozen at the midpoint so each axis's depth is linear in time, with the rotation error of a substep bounded by 0.25 mm and carried as independent inner and outer bands, so that a box's verdict is pass, fail or ambiguous; a conservative broadphase that skips a step only when its inflated sweep misses every chassis box. Whenever any substep is ambiguous, its frozen peak depth is found by a 40-step bisection over 0 to 2 m and asserted inside the band (τ − ε_step − 1e-12 m − the bisection's resolution, τ + ε_step + that resolution); a failed assertion counts in a witness counter that is cumulative over the whole run and is never reset by a later definite verdict. Each of the 18 shipped runs needs no failed box, no ambiguous verdict and no witness failure.
They are held by named fixtures before any run trusts them: the Goose probe's 107 named cases (the exact-threshold equality at 100 mm, the 30 m/s centre entry across a 4 mm panel with no sampled corner inside, the 100.10 mm mixed boundary kept ambiguous forward and reversed, the tiny-angle cases and the zero-frozen rotating envelope among them). G5c's text does not list them all, so their inputs and expected verdicts are kept: the probe's source and its run output (`p2_fixture` in U-MECBQ66COWG2SLAR-measure.goose, 107 lines of `P2 FIXTURE` in run40) are copied into this unit's goose-probe/ directory at initialize, and PR 4 turns every case into a reviewed C3 test source with its inputs and expected verdict, the copy deleted when it has. Property tests of straight, rotating and mixed trajectories (G5c: 3,519 trajectories), each run forward and reversed, need no reversal disagreement, no ambiguous verdict and no witness failure; and each rotating trajectory is run again at twice and four times the substep count, which may turn an ambiguous verdict definite but must never flip a definite pass to fail or back (the subdivision check).

### Gates
Every gate runs at the game's step, 240 Hz in 8 sub-steps (D-WLIIH7NBQGAYV46D), in worlds built by `sim::create` on the shipped course in the shipped configuration, sleep and continuous collision as `world::create` sets them; every gate is checked on every step of every run it lists. A gate counts only on a run that engaged: positive contact impulse, the prop or each car's speed changed by at least 0.5 m/s, every sample and the baseline it is compared with finite. Thresholds are G5c's; the figures it measured are predictions here, recomputed and recorded beside each gate, and a gate the C3 car fails at its threshold goes to the owner with the run, never to a new bound (milestone PLAN, What parity fixes). Where S5a's air drag exists in a gate's world it is turned off there, or its impulse subtracted in P5 and C2, whichever its interface allows.

**Friction differs from the Goose probe's.** Under the owner's tyre rule (D-G56RCNKVLOCELJNC) the yard and the arena are dry asphalt, factor 1.0, so the tyre grips the ground at 0.775, where G5c's arena and yard gripped at 0.9 × 0.775 = 0.6975. Every μ below is read from the materials active in the run, so the bounds follow; the outcomes may not (Risks, rollover).

**Props.** The car coasts at 10, 20 and 30 m/s into one prop at rest, on the centre line and on the wheel line (half the track, 0.743 m, or 0.8 m for the block), for the cone, the crate and the block: 18 runs of 3 s.
- P1 finite: every body's pose, velocities and the wheels' spin, every step.
- P2a no deep or body-through crossing (scope as question 2 rules; under its recommended answer): the classifier above at τ = 100 mm into any chassis box, with no failed box, no ambiguous verdict and no witness failure. τ sits between the solver's own allowance (G5c's worst shipped run, the crate at 30 m/s centred, 61 to 66 mm; 73 mm at 34 m/s) and the smallest shipped prop's inscribed radius (the cone's 127.48 mm about its geometric centre), so every body-through crossing of a shipped prop fails it. 60 Hz physics is outside the guarantee (30 m/s moves 500 mm a step there).
- P2b no chassis corner in a prop: every step, by the prop shape's closest point, from geometry; the bullet's purpose.
- P3 no throw: on the first contact step, along the strongest-impulse car-prop manifold's normal, the prop's speed gain at most (1 + e) times the manifold's largest point closing speed, plus 3 m/s, e the larger restitution of the pair (Box3D mixes by max) and 3 m/s Box3D's contact push-out speed.
- P4 no launch: the prop's centre never more than 1.22 m above its rest height, the bonnet's top from the chassis boxes ahead of the front axle.
- P5 Coulomb: over each contact pulse the car and prop change horizontal momentum by at most μ (M g Δt + ΔP_y), μ the largest product of the ground's friction with a shape touching it in the run; a pulse still open at the run's last step is closed there and checked; the run counts contacts with any other non-static body, and ground contacts off vertical, and needs both 0.
- P6 struck: contact impulse above 0 and the prop ending ahead of its start along the car's travel.
- P7 energy: the car's and prop's mechanical energy, springs included, never above its value at first touch.

**Car pairs.** Both cars coast on the arena; each run is a 3 s impact window, 3 s settling, then 3 s of recovery in which the striker holds the brake (reversing below `reverse_below`, D-FPHPJDPBSYO2GXX2) and the struck car coasts: 2,160 steps. Nineteen scenarios, as G5c: head-on 10 + 10 and 20 + 20; rear 15 into 0 and 30 into 5; side at 90 degrees into a stopped car, centred at 5, 6, 7, 8, 10 and 15 m/s struck on its left and at 5, 6, 7, 8 and 10 m/s on its right, and 10 m/s on its front axle; glancing 15 against 15 overlapping 0.2 m, 20 into 0 at 15 degrees overlapping 0.5 m, 20 into 0 at 20 degrees offset 1.2 m. Both cars come from the vehicle list, placed per scenario by `Car.place`. A manifold point is touching when its normal impulse is positive or its separation negative. A manifold pulse is a maximal run of consecutive steps on which the two hulls share a touching point; a geometric pulse a maximal run on which they overlap (exact depth above 0), whatever the manifold says.
- C1 finite: both cars, every step of 2,160.
- C2 Coulomb: over each pulse of the 1,440 coasting steps, the pair's horizontal momentum change at most μ (M g Δt + ΔP_y); a pulse still open at step 1,440 is closed there and checked.
- C3 energy: the pair's mechanical energy, springs included, never above first touch through settling.
- C4 overlap: on all 2,160 steps, both (a) the deepest manifold overlap over each manifold pulse and (b) the exact geometric depth of the two hulls over each geometric pulse at most V Δt + slop. The depth is the gauge's exhaustive f64 search, sampled after each step on both hulls' post-step poses expressed in hull A's local frame. V = |v_a - v_b| + |ω_a| r_a + |ω_b| r_b, taken before the pulse's opening step and before the step preceding it (both sampled before that step's collision acts), whichever is larger, and fixed for the pulse; a pulse is not split at step 1,440, so one that runs from settling into recovery keeps its opening V. r is a chassis's hull-vertex reach (2.770 m on the Goose probe); slop is Box3D's linear slop, 5 mm. No credit for Box3D's speculative margin, which acts only at a manifold's at most four points. A regression test holds (b) to its purpose: a fixture where the reported contacts stay shallow (touching, but under half the exact depth) through a deep geometric overlap fails C4 by (b) while (a) passes, so the geometric check is shown to catch overlap the manifold hides.
- C5 joints: every hub within 30 mm of its joint line on every step, and 5 mm at the end of settling (the landing gates' bounds).
- C6 separation: the cars not touching at the end of recovery.
- C7 upright: every struck car settled under 5 degrees of lean, except the scenarios the owner's answer to question 4 lists.
- C8 the hull meets no course shape: no hull-course manifold in any run.
Reported beside the gates, not gated: overlap persisting from a pulse's twelfth step on; the same-pose hidden-overlap diagnostics G5c defined, as evidence for the learning.

**Why side hits roll the struck car** is G5c's measured account (the contact 0.21 to 0.39 m above the struck car's centre of mass, the roll impulse growing through the contact while the car slides on its tyres, upright at a tyre friction of 0.4); PR 6 measures it again on this line and question 4 is asked on what it finds.

**The rest** (tests of the mechanism, not of physics outcomes):
- a one-vehicle world steps exactly as before: a scripted 10 s drive's poses identical step for step before and after PR 2, and the suite green with its bounds unchanged;
- each vehicle obeys only its own command (one throttled, one idle, then swapped);
- per-car state: two cars, one mid-shift on the ground and one in the air, each gearbox answers only its own wheels; once S5b's gear hold has landed, the airborne car's hold freezes only its own gearbox, and whichever of S5b and S5c lands second writes that case;
- a reset restores both vehicles, the props, the targets, the clock and the poses, taken mid-script, mid-shift, on the first step of a multi-step frame and with different commands per vehicle; and the world's motion after a reset is a fresh start's, compared by pose and not by command (PR 7, The rival's input);
- `create`'s refusals, one each; `Sim.owner` names every body of a two-vehicle world on the shipped course, the paved regions' shared bodies and the wheels included.

### The rival's input
The rival is driven from the input side, as a scripted player is; the simulation sees only commands (D-F3G7J4PTL2L7V7IN).
- **Rivals in the tuning.** content/tuning.json gains `"rivals": []`, a list of `{ "start", "script" }`, empty in the shipped file, so every existing test, screenshot and S5a measurement keeps one car. The tuning refuses, naming the entry: a start the course lacks, the player's start or another rival's, a script that cannot be read, has no segment or runs at a `frame_hz` above the step rate, and more than `MAX_VEHICLES - 1` rivals. An override's `rivals` replaces the base's whole (D-XNEH4PPE6B2WOPZU merges members, and a list is one value).
- **The looped script.** `Script.looped_command_at(frame)` takes the frame modulo the script's length.
- **The counter.** The app keeps one step counter for every rival, restarting at 0 on the step after a reset step (the reset step itself drives no vehicle, as above), so a rival's commands after a reset are a fresh start's, step for step. Equal commands do not make equal motion: the reset step still steps the world once at idle, and a fresh start launches each vehicle at its start's authored speed where a reset places it at rest (src/sim/sim.c3, `create` and `recover`). So the claim held is on poses: the equivalent fresh start is a new world whose first command is a reset, which takes the same idle step and the same at-rest placement, and a world reset in mid-loop must match it. Box3D keeps contact warm-start state across a set transform, so bit equality is not assumed: PR 7 measures the gap and the test holds it to 1 mm and 0.05 degree, or puts a larger one to the owner with its cause. A rival's frame for step k is the one `stepper::Paced` would be on at its script's own `frame_hz`: the largest f with `steps_by(f) <= k`; with `frame_hz` at most the step rate every script frame gets at least one step and frame 0 is step 0.
- **Per step.** A frame of several steps hands `Sim.step` the player's command (the reset in it on the first step only, as now) and each rival's command for that step. A scripted player run keeps ignoring F5 and the reset key (D-ZAA42NSQAI672DDV); its rivals run as in a drive.
- **Reloads.** A good F5 reload builds the new world with its rivals, and a refused one (a bad rival among them) keeps the running world and shows why, as S4's reload does for any refusal.
- **Content.** content/yard.tuning.json puts the player on `s5c_yard` and one rival on a new start `s5c_yard_rival` at (-190, 0.02, -20), south of the props, with content/scripts/yard_rival.json: throttle 0.3 and steer 0.7 for 5 s, then the handbrake with steer 0.7 for 3 s (the handbrake and not the brake, since the brake reverses below 1 m/s). Each loop ends at rest, so the path repeats one rigid motion: on the Goose probe a 139.1-degree turn and a 13.454 m move a loop, an orbit of 7.18 m radius about a fixed point.
- **Y1, the undisturbed loop.** From loop 2 on, each loop is compared with loop 2 step by step: at every step j of loop n, the rival's planar position and heading, each expressed in loop n's own start frame (the rival's pose on the loop's first step), within 5 mm and 0.1 degree of loop 2's at step j (G5c's tolerances, about four times the spread over 60 loops); every step every body is finite and the rival stays 5 m from every prop and 3 m inside the yard. Four loops in each of two arrangements: as shipped, and with the two starts swapped. Loop 1 is left out, as it starts from the spawn's settling. Boundedness is empirical, so Y1 runs again once S5a's differential has merged, and that rerun passing is a prerequisite of PR 8: if it fails, the script is re-authored and measured again first.
- **Tests**: the loop wraps; each bad rival entry refused with its reason; an override's rivals replacing the base's; the step-to-frame mapping against `Paced` over 1,000 frames at 240/60, 240/100, 240/144, 240/50 and 240/240; the rival's commands after a reset equal to a fresh start's step for step, at 240/60 and 240/100, the reset in a one-step and in a multi-step frame; both vehicles' and every prop's poses 1, 60 and 480 steps after a reset taken in mid-loop matching the equivalent fresh start's, as above; a two-vehicle scripted run giving the same poses twice; the reload's good and refused cases; F5 and reset doing nothing under a scripted player.

### View, overlay, camera
The 4x4's meshes are uploaded once; each vehicle adds its parts, drawn at its own interpolated bodies (`car_drawing`). A rival's parts are tinted by look.json's new `rival_tint`, which multiplies their colours (British racing green, the Goose owner's choice); the player's are drawn as now. The chase camera stays on the player. The overlay gains one line per rival, its speed and its distance from the player. render_check draws the yard override with the rival in view. Tests: the overlay's rival lines for a given state; the camera on the player with none, one and three rivals; the drawing's parts per vehicle; the tint applied to a rival's parts only.

### Mutations
Each is applied once, by hand and reverted, against the finished gates in the PR that holds the gate; a mutation that survives means a gate is missing, and the gate is added rather than the mutation dropped. From G5c's table, on this line's code:

| mutation | killed by |
|---|---|
| the chassis not a bullet | P2b (and P2a on G5c's body-through case) |
| Box3D without the fix | C4 |
| wheels meeting hulls and wheels | C5 |
| detail boxes meeting each other | the filter-matrix test (no pair gate sees it) |
| a course shape with Box3D's default category, its mask kept | the filter-matrix test (the hull's mask still excludes it, so no gate run sees it) |
| the paved mesh with Box3D's default category and default mask | the filter-matrix test and C8 (G5c: 2,371 hull–course manifolds in side 10) |
| no HULL | engagement (head-on 10 + 10 never engages) |
| no hull, no filters, no bullet (today's) | C6 (the cars lock together in rear 30 into 5) |
| two vehicles' commands swapped | the own-command test |
| the rival's counter not restarted on a reset | the reset-sequence test |
| props or targets not reset | the reset test |

### Cost
The step with two cars in contact is timed around the rival's command and `Sim.step` together, whole runs and contact steps apart, three times on an idle host, and reported with the build and CPU: the worst 1 s mean against 4.17 ms (the step's share of real time at 240 Hz) and any 60 Hz frame's four steps over 16.67 ms. That is measured and reported, as S4's question 4 ruled for the step's cost; a figure past real time goes to the owner with the run. Five workloads are measured, each with G5c's figures as the prediction beside it:

| workload | timed | G5c's figures (ms) |
|---|---|---|
| car pairs, whole runs and contact steps (head-on 20 + 20, glancing 20 degrees, side 10) | the rival's command and `Sim.step` | worst 1 s mean 1.91 to 3.01, contact steps' mean 1.52 to 2.96, no 4-step group over 16.67 (idle host) |
| the paved crossing at 30 m/s, with the configuration and without | `Sim.step` | 0.99 mean, 1.34 p99 with; 0.54 and 0.65 without (stock Box3D, a loaded host) |
| props in contact, the 18 runs | `Sim.step` | mean 0.93 to 1.16 |
| Y1, 60 loops | `Sim.step` after the rival's command | mean 0.85, p99 1.34, worst 1 s 1.31 |
| the new test files' wall time: props (with the fixtures and property tests), pairs, Y1 | the file | ceilings 45 s, 100 s, 25 s; measured about 47 to 50 s for props under a load of 9 to 11, 67 s for the 19 pairs |

**The protocol**: a release build; the host's 1-minute load average under 1.0 before and after, read and recorded with the CPU model and core count; three runs of each workload, the median kept. **The baselines**: each workload's figures are frozen in Evidence by the PR that adds it (the crossing in PR 3, props in PR 5, pairs in PR 6, Y1 in PR 7), and from then on are the fixed reference. **Enforced** at every later S5c PR's review and at finalize: the workload is measured again by the same protocol, and a wall time over its frozen baseline plus 50 %, or over G5c's ceiling, blocks the merge until the file is split or its runs shortened, never its gates loosened; a step cost past real time goes to the owner with the run.

## Pull requests
Each with its tests, its STATE.md block, the records it touches, and the C3 CI job green after an independent review; each merges on its own and leaves c3 working. The unit enters execute only when the review of this design is through and the owner has answered questions 1, 2, 3 and 5; question 4 is asked after the windowed drive, and PR 6 holds C7 at the recommended answer until then, as G5c did. Each PR starts when the PRs it follows have merged.

One dependency graph (an arrow: merged before the next starts):
- 1 (first, before either lane)
- 1 → 2 → 3
- 1 → 4
- 3 and 4 → 5
- 3 and 4 → 6
- 3 → 7
- 7, S5a's differential merged, and Y1 passing again on it → 8

1. **The Box3D fix**, a change of its own: the fix carried as question 1 rules, the pins check extended to it, the reproducing and no-regression tests through the binding. Every other PR follows it. Shaped by question 1.
2. **Vehicles in the simulation**: the vehicle list, one command per vehicle, `create`'s starts and refusals, the world's reset of every vehicle, `Sim.owner`; the one-vehicle identity and the per-vehicle tests. Shaped by none.
3. **The contact configuration**: the categories and masks, the bullet chassis, the contact hull from `vehicle.contact_hull`, the new Box3D listings; the matrix, enclosure, mass, bullet and paved-crossing tests; the filter mutations. Shaped by none.
4. **The gauges**: the SAT depths and P2a's classifier, pure; the 107 named fixtures turned from goose-probe/ into a C3 test source with their inputs and expected verdicts, the property tests with the subdivision and reversal checks, C4's hidden-overlap regression fixture. Shaped by question 2.
5. **The prop gates**: the 18 runs, P1 to P7, their wall time, the bullet mutation. Shaped by questions 2 and 5.
6. **The pair gates and the cost**: the 19 scenarios, engagement and C1 to C8, the rollover account, the cost, the pair mutations (the stock Box3D among them). Shaped by questions 1 and 4.
7. **The rival**: `rivals` in the tuning, the looped script, the rival driver and the app's per-step commands, the yard override and script, Y1, the reload's cases. Shaped by none.
8. **The rival drawn**, after Y1's rerun on S5a's differential has passed (or the script has been re-authored until it does): parts per vehicle, `rival_tint`, the overlay's rival lines, the camera on the player, render_check, a screenshot of the yard with the rival in view on a dert sheet. Shaped by none.
Then the owner drives the yard override in the window (keyboard and gamepad) on a dert sheet that records the build and tuning identity, and answers question 4; the five-dimension learning at finalize.

With three agents at once (AGENTS.local.md) and S5a and S5b running beside, PR 1 goes first and alone, then two lanes: the physics lane (4, then 5 and 6) and the vehicles lane (2, 3, 7, then 8 once S5a's differential and Y1's rerun allow). PR 2 changes every reader of `Sim.car`, which S5a and S5b also touch: whichever lands second rebases onto the other (milestone PLAN, Risks), and none of the three duplicates another's piece.

## Alternatives considered
From G5c, each measured there:
- **Box against box between cars, no hull**: the thin boxes interlock (rear 30 into 5 stayed locked, side 9 wedged), and it is the costliest pair test.
- **The 40-vertex hull unscaled** leaves box corners 24.9 mm outside; **the 48-vertex hull** encloses at 1.02 but its side faces gave deep manifolds; **other growths and a 32-vertex hull** persisted deeper than 1.03's; **a hull cut at 1.0 m** passes every pair gate but lets a car rolled onto another pass through its cab.
- **Wheels meeting other cars' hulls and wheels**: past C5.
- **Keeping stock Box3D and loosening C4**: the defect is the interlock the hull exists to prevent, and a gate is never loosened (milestone PLAN).
- **A `rival` field beside `car`** instead of a list: every per-vehicle loop written twice.
- **Rival commands made in the simulation from a script**: input content inside the simulation (D-F3G7J4PTL2L7V7IN).
- **A steady circle or a wide arc for the rival**: the circle wanders 59 m in 60 s; the arc's orbit is about 90 m across.
This line's own:
- **The rival's counter from the simulation's clock** (`Sim.tick`): one source, but the reset step advances the clock while driving nobody, so the rival would start a reset one frame on from a fresh start; a counter of driven steps on the input side keeps the two sequences equal.
- **The hull's figures in code** as named constants: they are chosen, not limits, and the content pillar puts a chosen value where a designer can move it; the enclosure test keeps a bad pair from passing.
- **One PR per Goose step** (eleven, the mutations their own): question 3.

## Risks & open questions
- **The Box3D fix**, the line's first change to Box3D's own code, is question 1; it was measured on the Goose line in a scratch build and standalone C fixtures only. If upstream takes a different fix later, C4 decides whether it serves.
- **C4's margins are thin in sustained contact**: on the Goose probe the smallest was 2.57 mm by the manifold and 3.60 mm by geometry (side 7, struck on its left). A shipped scenario failing C4 here goes to the owner; the bound does not move.
- **Rollover at this line's grip**: the Goose probe traced side-impact rollover to the tyres' lateral grip while the striker's hull pushes high (upright at a tyre friction of 0.4). Here the tyre grips the arena at 0.775, not 0.6975, so more side hits may roll than G5c listed; question 4 is asked on this line's figures.
- **P2a's τ was set against the Goose probe's runs**: the legitimate floor (61 to 73 mm) is empirical. A shipped run past 100 mm here, or after S5a's changes, goes to the owner.
- **The Goose probe's fixtures lived in another agent's scratch** (/scratch/agent2/darg/U-MECBQ66COWG2SLAR), deleted 30 days after last use, and G5c's text does not list them all; the probe's source and run output are copied into goose-probe/ here, so PR 4 does not depend on that scratch. The probe's chassis-box fixture module was not readable and is not needed: the C3 line's chassis boxes come from the same assembly.
- **PR 8 waits on S5a's differential**: the window drive cannot come before S5a's differential merges and Y1 passes again on it, so S5c's close follows S5a's.
- **The hull is a Box3D reduction**, whose faces a Box3D bump could change; the enclosure test and C4 would see it.
- **The hull is convex**: it closes over the pickup bed and under the bumpers, so another car stops at the hull, not the boxes.
- **Y1's boundedness is empirical** and S5a's differential changes the rival's path; Y1 is run again after it lands, before PR 8.
- **Cost under load**: G5c's pair runs dropped up to six 60 Hz frames on a host loaded 12 to 19; acceptance is measured idle, and the windowed drive is the check on a player's machine.
- **Wave C overlap**: PR 2 and S5a and S5b all change src/sim/sim.c3; the rebase rule keeps one owner per piece, and S5c touches car.c3 only to take the contact configuration in `build`.

## Owner questions
Questions 1, 2, 3 and 5 are answered before the unit enters execute; question 4 after the windowed drive. Each has a recommendation first, with its reason, and the PRs it shapes.

### 1. How the C3 line carries Box3D's hull-manifold fix (shapes PRs 1 and 6)
The Goose line planned to put the face-only fix into goose_physics and move its package pin (G5c, plan step 0); it has not been done, and the upstream report is a draft for you to file. The C3 line pins Box3D directly at f555ee4 (D-X6QECLN7S6XDHDR5), so it needs its own way.
- **(a) A patch in the tree, recommended.** The upstream draft's face-only change as one patch file under toolchain/, applied by mise-tasks/box3d to a copy of the pinned submodule in DARG_BUILD (the checkout untouched), its digest recorded in toolchain/box3d.json and checked by mise-tasks/pins and the pre-commit hook; D-X6QECLN7S6XDHDR5 is superseded by a decision that the line runs the Goose revision plus that named patch, until upstream takes a fix. Why: the revision stays the Goose line's, the change is one reviewed file of a few lines whose bytes the Goose line can carry too, and nothing external has to be hosted or kept.
- **(b) A fork.** Box3D forked at f555ee4 with the fix as a commit, the submodule pointed at the fork, the pin's source recorded. A repository to keep, and the pin no longer reads from the Goose line's source.
- **(c) Stock Box3D, S5c held.** No change to Box3D until upstream fixes it. Since prop contacts are hull manifolds too and the rival would ship meeting the player through the known defect (stock failed C4 in five to six of nineteen scenarios on the Goose probe), every PR but the pure gauges (4) waits, and the slice stays open.

### 2. What the prop gate rejects (shapes criterion 4 and PRs 4 and 5)
d4e4fb3's criterion asks for "no tunnelling". After ten review rounds on the Goose line every detector of a traversal met a geometric counterexample, and the Goose owner narrowed it (sheet s5c-tunnel): the gate rejects deep penetration and body-through crossings at the game's step, shallow edge and tip traversals may pass, and 60 Hz physics is outside the guarantee.
- **(a) The narrowed gate, recommended**: P2a at τ = 100 mm and P2b, as the Approach states. Why: it is a gate that can be shown sound (a pass and a fail each proved, ambiguous verdicts refused), it is the gate the Goose design specifies and the Goose owner ruled on (designed and probed there, not yet built), so the lines are held to the same gate, and every body-through crossing of a shipped prop fails it.
- **(b) d4e4fb3's words, read literally**: a traversal gate with no known sound form; PRs 4 and 5 would hold until one is found, or come back to you.

### 3. How the slice is split (shapes every PR)
G5c is eleven steps after its Box3D fix, one commit or a few each, with the mutations a step of their own. The brief for this line keeps a slice to about six to nine pull requests.
- **(a) Eight pull requests, recommended**, as Pull requests lists them: G5c's vehicle extraction and several vehicles in one (2, the first behaviour-neutral half shown by the identity test), body identity with the vehicles, the contact configuration alone (3), the gauges split from the prop runs (4, 5) since the geometry is the largest new code and reviews best alone, the rival's content and driver in one (7), and each mutation in the PR that holds its gate. Why: each PR still leaves c3 working and is one reviewable concern, and two lanes can run at once.
- **(b) G5c's steps as they are**: eleven or twelve pull requests, more review rounds for the same code.

### 4. Side hits roll the struck car (asked after the windowed drive; shapes C7 in PR 6)
On the Goose probe centred side hits stayed upright at 5 and 6 m/s and at 7 m/s struck on the right, rolled onto the side at 7 m/s struck on the left and at 8 and 10 m/s, and onto the roof at 15 m/s; the 10 m/s front-axle hit rolled too. Recovery is a manual reset. PR 6 measures them at this line's grip, and you are asked once you have driven it.
- **(a) Accept them, recommended**, and list the scenarios that roll in C7. Why: the roll comes from grip and a high contact, not from a fault the gates find, and lowering grip is a feel change across the whole envelope, S5a's to tune.
- **(b) Less rollover**, as follow-up work after S5 (less lateral tyre grip while sliding, the lever the probe points to).

### 5. Targets that hit and are hit (shapes scope, criterion 4 and PR 5)
D-7AZD5LKLIELXLCGC, a record of this line, ends "Targets that hit and are hit are S5c's." The Goose S5c's criteria and design leave targets out, and the milestone's scope for S5c names the prop classes and the second 4x4. The course has colliding targets today (tgt_crossing in the arena, tgt_orbit in handling), kinematic bodies the car already meets, ungated.
- **(a) Defer, recommended**: S5c leaves targets out; a backlog item takes them (a kinematic target into the car and the car into a target: finiteness, crossing depth, the hub bounds and no throw, with no momentum exchange to gate since a target's mass is infinite), and D-7AZD5LKLIELXLCGC's consequence is revised to name that item. Why: the two lines keep the same S5c, the gates a kinematic body needs are a set of their own that both lines should design together, and S5c changes nothing about how a target meets the car today.
- **(b) Keep them in scope**: PR 5 gains target runs and their gates, designed here first, on this line alone until the Goose line follows; the decision stands as written.

### Already settled, no question
- **Where the rival drives, how it looks, and when it is there**: in the prop yard, south of the props; the same 4x4 tinted British racing green; only under `--tuning-override content/yard.tuning.json`. The Goose owner ruled these (sheet s5c-rival) and no other line has ruled otherwise, so there is no divergence to ask (D-5JO7DWGY6YPT64RZ).
- **What a reset puts back**: the whole course, its clock and targets included, and every vehicle, at rest, the reset step driving nobody. G5c kept the targets' clock running; S4 put it back with the props so that a target crossing a start cannot take the car placed there (S4 DESIGN, PR 3), and this slice keeps S4's rule for every vehicle.
- **Shape filters are not the contact filters D-PV3AU6XJN4FGTJT5 leaves unused**: that decision names Box3D's contact filter and pre-solve callbacks (src/physics/calls.c3 says which: `b3World_SetCustomFilterCallback`, `b3World_SetPreSolveCallback`); category and mask bits are shape data every line can set, and this line's queries already read them (solid.c3).
- **The step's cost is measured and reported, not gated** (S4's question 4); a figure past real time goes to you with the run, which is G5c's own stop-and-report.
- **No range request to carry**: G5c's rival driver keeps a one-shot edge for S5b's low-range request; this line has high range only (S4 Scope, Out) and no slice has taken low range, so the rule applies to no field today and comes with the first one-shot field a command gains.
- **The overlay's text** is drawn through Nuklear (S4's question 7).
- **A rival of its own blueprint** is B-XEEGLPHZWN2XK66L, outside the milestone.

## Crosswalk from the Goose slice's criteria
The Goose S5c's four criteria (U-MECBQ66COWG2SLAR at d4e4fb3), each against the STATE.md criteria that carry it, numbered in their order there. Criteria 1 and 3 give what Goose's criterion 3 rests on criteria of their own (the Box3D fix as this line carries it, the contact configuration), 8 holds the gates to their mutations, and 9 and 10 add the step's cost on this line and the review and five-dimension learning (D-UJCKJY3HR4YHVRY7).

| Goose S5c criterion | carried by |
|---|---|
| 1. The 4x4 hits and pushes each prop class (cones, crates, blocks) with gated momentum exchange, finiteness and no tunnelling, at the game's step | 4 (P1 to P7, the crossing gate as question 2 rules), 8 (the mutations) |
| 2. A second 4x4 runs on scripted input through the same command boundary as the player's, and both are reset together | 2 (the vehicle list and the world's reset), 6 (the rival, its script and Y1) |
| 3. Car-to-car impacts (head-on, side, rear, glancing) are gated for finiteness, momentum, penetration and recovery | 1 (the Box3D fix C4 rests on), 3 (the hull, bullet and filters), 5 (engagement, C1 to C8), 8 (the mutations) |
| 4. The player can drive among the props and the second car in the windowed build | 7 |
