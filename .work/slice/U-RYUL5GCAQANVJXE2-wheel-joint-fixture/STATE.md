---
phase: execute
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - A first PR into c3, merged before any scenario, lets src/sim import the Box3D binding and nothing that reaches a device, a renderer, the filesystem, a clock or a thread. The binding may declare only the Box3D functions on one audited, fail-closed list that the source check and the compiled check both read. The clock, timing, sleep, file, recording, profile and dump calls are refused by name, and a list naming one is itself refused by both checks. Foreign declarations are refused in the simulation and allowed in the binding only for listed names, while B's foreign test helpers stay usable from the tests and unreachable from the simulation. No file outside src/physics declares a `darg::physics` module, and S1's syntax refusals still hold in src/physics. Negative tests, compiled cases reached from an exported simulation function, fail both checks in `mise run check` and CI, and the test target still builds with B's helpers
  - Apart from the exceptions this criterion lists, every world darg creates, in the game and in the tests, comes from one constructor that installs the validated world settings and the owner's tyre friction rule (D-G56RCNKVLOCELJNC). A check refuses raw world creation anywhere but the constructor, the binding's declaration and three of B's controls in physics_friction_tests.c3 (the default-mixing world, the post-creation world, and the worker probe whose definition carries its thread-noting rule), and refuses friction-callback replacement anywhere but the binding's declaration, the post-creation control and W3.4's default-mixing control. B's rule-in-the-definition test and ordinary tests, B's physics_world_tests among them, use the constructor, and each prohibition has its own negative test, a raw creation in W3.4's control among them. Invalid sub-step and worker counts are refused with tests, by the content loader. A test shows a world built by the constructor mixes friction as the product
  - S1's command carries a handbrake from 0 to 1, clamped, idle at 0, with tests, and the simulation keeps taking input only as a command (D-F3G7J4PTL2L7V7IN)
  - The box car carries skelly's golden mass distribution, its off-centre centre included, so W2.1's centred control and W3.2's lighter-rear gate run as written (D-DU42U7DAXOV6LMZ7). Its tyre friction is read from skelly's pinned content, not copied
  - A headless test in the C3 test entry and in CI drives the box car on four wheel joints through joint frames, steering, braking, suspension travel, a grip change and a landing from a drop, as scenarios W0 to W12, each with a pass condition and every Goose gate at d4e4fb3 carried with its observable and setup; pomar's different measures run only beside them, and W2.4's gate is carried by S4 as the owner placed it, never dropped
  - Every gate holds as the Gate matrix below states it, at its rate, its threshold unchanged; a measured figure is printed beside its gate and never asserted; a gate the car fails at its threshold goes to the owner with the run
  - Each prediction that depends on the tyre's friction, W3.4's default-mixing control among them, is recomputed under the tyre read from skelly and the product rule, with no contact filter or pre-solve callback (D-PV3AU6XJN4FGTJT5), and printed beside the gate it feeds
  - W9 asserts that a repeated run, and a run with 4 workers against 1, give every transform component bit for bit at every step at 60 Hz with 4 sub-steps; concurrency of the friction callback is shown by B's 400-box probe, apart from that determinism
  - Each claim of the Goose learnings on Box3D (L-7GPZS5R3EZML2HV3, L-FPJ7IBNPAAUNB2AN, L-4PMAVJAW3V3UP36J, L-ZKHGBSKAS25GP6BY) is confirmed or contradicted through this line's binding by the test DESIGN.md names for it
  - The findings (what works, what misbehaves, which joint and solver settings matter) are recorded as learnings holding reasons, evidence and cues, any failure that argues for cast-based wheels is stated with its test (D-NX224MMW3L42D7YP), and a five-dimension learning covers the slice for the C3 evaluation
  - Each owner question in DESIGN.md has the owner's ruling recorded before the work it gates, the settings location before PR 1, the chassis geometry before PR 2 builds the shared fixture, and the others before the scenario they touch (D-5JO7DWGY6YPT64RZ)
---

# slice/wheel-joint-fixture

## Purpose
Find out on this line whether Box3D wheel joints, reached through C3's own binding, give a car that grips, steers, brakes, rides its suspension and lands without blowing up, at the gates the Goose milestone set, before S4's 4x4 depends on them. On the way, deliver the shared pieces wave A waits on: the boundary, the world constructor and the handbrake.

## Scope
In:
- the first PR: the physics import boundary with its negative tests, the world settings in content and one world constructor that installs them and the tyre friction rule, and the handbrake on S1's command;
- the box car fixture on skelly's golden mass distribution, its tyre read from skelly's content, the wheel seam (build, apply, read) the scenarios drive, the harness and its predictions;
- scenarios W0 to W12 at the rates the Gate matrix sets, workers at 1 and 4;
- the learnings and the cast-based switch evidence.

Out:
- the production world's lifetime, poses and interpolation (S3);
- the render contract and the mass test (S2);
- the 4x4, the handbrake's keys and gamepad button, and moving the scenarios onto the 4x4 (S4); W2.4's drivetrain gates unless the owner places them in W;
- the vehicle reader of skelly's content (S2), beyond the one tyre item W needs if S2's has not landed;
- contact filters and pre-solve callbacks (D-PV3AU6XJN4FGTJT5);
- comparisons with Goose's wrapper and its defaults.

## Context & constraints
- B (U-UR4PEQBYMDFSU67J) supplies the binding, `physics::product_friction` and the tests' step entry. B is merged into c3 (#43), so PR 1 starts from c3.
- The C3 line has no box car. W builds one again: until S4 moves the scenarios onto the 4x4, it is their only regression guard.
- The owner rules each divergence between the Goose and pomar lines and gives no default (D-5JO7DWGY6YPT64RZ). DESIGN.md lists them as questions, and the owner has ruled all five (DESIGN.md, Owner questions).
- The game steps at 240 Hz in 8 sub-steps (D-WLIIH7NBQGAYV46D). Tests reach that step through one shared entry, and the gates' rates are D-2DG5BJ2GEKOAFV5T's.
- No cornerstone decisions before the milestone closes.

## Gate matrix
As "What parity fixes" in the milestone's PLAN.md states it, held unchanged:

The Goose milestone's acceptance, the W scenarios W0 to W12 with their gates, and the rates D-2DG5BJ2GEKOAFV5T sets for the gates it changed are fixed on this line. No owner default below changes them. That decision's classification, held as it stands:
- W2.1 drift: gated at the game's step (0.5 degrees, 1 m); the 60 Hz run and the centred control measured.
- W3.2: the lag gated at both rates at 0.8 of skelly's pedal (0.2 at 60 Hz, 0.1 at the game's step); the full pedal gated at both rates on what it does (the lighter rear locks, the other three roll).
- W6 lean: the 15 m/s ridge gated at the game's step (30 degrees) and measured at 60 Hz; the small ridge and 6 m/s gated at 60 Hz; the structural checks gated at every rate run.
- W6.1 speed after the small ridge: gated at 60 Hz (0.6 to 1.0); the game's step measured.
- W11.1 wall at 60 Hz: with continuous collision gated as before; without it, gated on the chassis passing the far face by more than 0.1 m and the tyres not.
- W11.2 strip: gated at the game's step (0.8 to 1.05); 60 Hz measured.
- W11.3 step at 60 Hz, continuous collision on and off: gated on its bounded outcomes.
- W7 grip patch: 0.35 in both scenarios.

Every other W gate and every structural assertion stays gated as the Goose scenarios state it. A measured figure is run and reported beside its gate, never asserted. A slice that recomputes a figure recomputes the prediction a gate is compared with, never the gate's threshold; a gate the C3 car fails at its threshold goes to the owner with the run, not to a new bound.

## Next
PR 1 (boundary, world settings and constructor, handbrake) is merged into c3. PR 2 (the shared fixture, src/box_car) has passed review. PR 3 (W0, the axes and signs, and W1, rest) is built on it and has had a first review, whose five findings are answered; no gate failed at its threshold. W1.4's 32-sided tyre gate is carried (the rig's `tyre_sides` builds a prism of that many sides); W10 still owns the faceted wheel at speed. PR 4 is next: W2 and W3 (drive and brake). The harness has a tilt, a raised and hung start and a command driver (src/box_car/driver.c3); it has no bank, slab, ridge or tipping yet: the scenario that first needs one adds it. W5.1 gates how closely the front pair reach the Ackermann angles (W0 prints it). All five owner questions are ruled (DESIGN.md, Owner questions).

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Boundary criterion (PR 1): the audited list is `physics_allowed` (100 C names in 6 grouped, reasoned entries) and `physics_refused` in toolchain/sim-boundary.json, read by `boundary` and by `sim-symbols`. `mise run check` passes: boundary-test 139 refusals (the forbidden roots generated for the simulation and the binding) plus the pass cases (a simulation importing the binding), sim-symbols-test its refusals, the compiled foreign-helper case and a pass case, each with a binding or list that names a refused function stopping both checks (exit 2).
- Constructor criterion (PR 1): `darg::sim::world::create` and `step` (src/sim/world.c3); `sub_steps` in 1..1000 (the bound well under where Box3D's 16-bit solver sync indices wrap) and `workers` in 1..32 are accepted at the bound and refused outside it by the tuning loader (7 refusals and one acceptance in tuning_tests.c3); `mise-tasks/world-routes` refuses raw creation and rule replacement outside the constructor, the binding and the controls of physics_friction_tests.c3, shown by world-routes-test (8 refusals, 2 passes). The tyre-over-a-patch product mix (0.775 on 0.4 gives about 0.31) is tested through the constructor.
- On c3 after the rebase: `mise run test` 204 passed in the tests target, 1 in teardown-test; `mise run test-sources` 38 passed; `mise run check` exits 0.
- Review of PR 1 (astra): ready on re-review; six findings fixed in the commit after the rebase onto c3 (an extern is read within its own declaration and comments excluded, the sub-step limit, the foreign-helper compiled case, the forbidden roots generated for the simulation and the binding, files directly under src scanned, wording); the five points I raised are resolved: the car fixture keeps an explicit one-worker override, the allocator hooks stay in the teardown test, no friction_callback field route, MAX_WORKERS stays a tested mechanism limit beside MAX_SUB_STEPS, and the friction literals stay as named PR 1 regression inputs while PR 2 uses the tyre reader.
- Handbrake criterion: `Command.handbrake` (0 released to 1 pulled, idle 0) and `Command.clamped` in src/sim/command.c3, which `Sim.step` now clamps through; src/tests/sim_tests.c3 holds the range, IDLE, the omitted field and the stand-in ignoring it.

- Box car criterion (PR 2): src/box_car holds the spec, the tyre reader, the wheel seam (`build`, `apply`, `read`), the car, the theory and the harness; every figure is read from the golden, the game's tuning, skelly's stand-ins and fixtures/box_car.json, none typed. The tests of the tests target (src/tests/box_car_tests.c3) hold the golden's mass 1687 kg, chassis 1580.6 kg, both centres, the chassis inertia, standing heights 0.6478 and 0.6662 (lift 0.007), the lever-rule shares (rear left 0.2391, right 0.2556) and loads (3968 and 4224 N), the spring's hertz derived through the reduced mass, the joint frames and stops as built, the three seam calls, and the refusals of a travel, a lock inside the track, an unknown key and a tyre of sides.
- Tyre criterion (PR 2): the friction reaches the car as data in `car::Rig`; `tyre::friction` takes it from S2's typed vehicle (the mean of the lateral and longitudinal peaks, all four wheels one tyre), read in src/sources_tests/box_car_tests.c3 from the pinned vehicles.json through `vehicle_source` and `vehicle::read`, so no figure is copied and no second reader exists. That file also holds the box car's spec to the typed vehicle (hubs, tyre, standing height, the lever-rule shares).
- PR 2 runs: `mise run test` 262 passed in the tests target and 1 in teardown-test; `mise run test-sources` 45 passed; `mise run check` exits 0.
- Review of PR 2 (astra): nine findings fixed in the commits after the first. Each guarding test was shown to fail with its bug put back: the rolling resistance, the hold, the ground's reach, the game rate's sleep, the tub's half width, the lock guard, the derived stop and the reduced mass (eight tests failed together), and the built tyre's friction (the sources' test failed with the friction halved). The new tests read the tyre's material and the joint's hold back from the built bodies, hold the tub's ruled dimensions as literals with a lateral ray, and work one corner's reduced mass and the sag by hand.
- Settle (PR 2), with the tyres' rolling resistance: at 60 Hz with 4 sub-steps the car comes to rest in the loads the lever rule gives: 4305.7, 4051.6, 4223.2 and 3969.0 N against 4306.7, 4050.6, 4224.2 and 3968.0 N (within 0.03 %), the sum 16549.5 N the weight, every travel 0.062107 to 0.062139 m against the rest sag 0.06212 m (within 0.05 %), the chassis centre 1.1 mm under its standing height, the joint separation under half a micrometre, the speed 3e-7 m/s.
- W0 (PR 3), src/tests/wheel_axis_tests.c3, run with `mise run test -- --test-filter wheel_axis --test-show-output`: Goose's probe through this binding. In the identity frames the wheel slides along x (0.139 m, the other axes 0.0007) and keeps its spin about z (1.0, the others 0); in the seam's `wheel::AXES` it slides along up and keeps its spin about x; a positive steering target of 0.3 reaches 0.3 and rolls the wheel towards +x (0.2955), the car's left. Through the seam on the box car: a positive joint angle rolls the front wheels left (0.1924 against sin 0.2 = 0.1987, the unsteered pair 0.00002), a driver command to the right (steer 0.5) gives both front wheels negative angles (-0.2628 inner, -0.2275 outer) and rolls them towards -x, and a throttle turns the wheels about +x and rolls the car along +z. Goose's gates are the three probe tests (identity frames, the car's frames, the steering target and its sign), carried unchanged (Goose's working copy at 0ed6102 has no change to them from d4e4fb3). The three seam tests are supplementary checks, not parity gates: they assert signs only (a right command gives negative angles with the inner wheel larger and rolls the wheels towards -x, a positive angle rolls the steered wheels towards +x, a positive spin turns about +x and the springs stand above their free point), and print every figure; no assertion depends on the placeholder friction. The Ackermann cotangent difference (0.603 against the track over the wheelbase 0.585) is measured for W5.1.
- W1 (PR 3), src/sources_tests/rest_tests.c3 (the tyre it stands on is the pinned 4x4's, which the slope's hold needs), run with `mise run test-sources -- --test-filter rest_tests --test-show-output`. W1.1 at 60 Hz in 4 sub-steps, 5 s: every gate holds with margin (chassis height drift 1.09 mm of 5, lean 0.0014 degrees of 0.02, travel error 0.03 % of 20, tyre penetration 1.1 mm of 5, loads sum 16549.5 N, the weight, front share 0.5050 against the whole car's 0.5050 +-0.01, largest load off its lever-rule share 0.025 % of 5, joint separation 4e-7 m of 0.001 and 1.2e-5 rad of 0.005, no wheel touches the chassis). W1.2 ring-down from 5 cm: damping 0.667 (gate 0.55 to 0.85), body frequency 1.83 Hz (1.6 to 2.4), settled to 1.1 mm; first undershoot 0.060 against the ride's 0.046 and first minimum 0.367 s against 0.350 s (a step is 0.0167 s). W1.3 sleeps within 3 s, a motor set through the joint's raw setters leaves it asleep, a throttle wakes it (1.43 m/s forward along the chassis's axis after 0.5 s, gate 0.5 to 100, signed as Goose's is). W1.4 handbrake on the 15 degree slope: 4.3 mm in 5 s (gate 0.05 m; the slope pulls with 1606 N m, the handbrake holds 3400 N m); free roll 10.469 m in 3 s against the theory's 10.456 (+-5 %); a 32-sided tyre (a prism on the tyre's radius and width along the axle) keeps 0.755 of the free roll (gate 0.6 to 0.9), which confirms Goose's three quarters. A wheel-step that pushed and opened by its end counts its impulse (2 such wheel-steps in the faceted roll; the test fails if the sum is filtered by the end state).
- Goose claims W0 and W1 are named to confirm (L-7GPZS5R3EZML2HV3, DESIGN's table): axes (W0) confirmed, with Goose's WheelJointDef comment wrong as it said; the spring on the joint's reduced mass with its ring (W1.2) confirmed, at 1.83 Hz and 0.667 here against 1.87 and 0.69 there, the time quantised by the 1/60 s step; the manifold load reproduces the weight (W1.1: 1.00000 at both rates); `ManifoldPoint.total_normal_impulse` over the step is 2.0000 of the weight at 60 Hz and the game's step, confirmed; Goose's warning not to read a load from the joint's constraint force is supported, though not for staleness: b3GetWheelJointForce (wheel_joint.c 359-363) adds `lowerSuspensionLimit`, a length in metres, where the solver (545, 552) uses `lowerSuspensionImpulse`, adds the upper impulse where the solver subtracts it, and maps the joint's axes differently, so the getter is faulty at the pin (with zero impulses and a -0.1 m lower limit it reports a spurious 24 N). An earlier reading here, that the force sat on frame A's z with the weight's magnitude, followed from that fault and is withdrawn; the getter is no longer bound.
- Also measured at the game's step (8 sub-steps, 240 Hz), never gated: loads 0.999999 of the weight, chassis height drift 1.1 mm, travel error 0.06 %, so the manifold load holds at 8 sub-steps at rest (DESIGN's risk, for W1).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: c3c 0.8.7 has no `int.max`, `INT_MAX` or `int.maxof`; a largest int is a constant of one's own (tuning.c3 LARGEST_INT)
- [ ] decision: the allocator hooks (b3SetAllocator, b3GetByteCount) are declared by the teardown test itself, not the binding, so the audited list names only what the game may reach
- [ ] decision: world creation is routed by names, not by the friction-callback field, since raw creation is already confined and a read of Box3D's default is harmless
- [ ] process: the pre-commit hook runs the whole check (minutes), past the 120 s tool limit; commits must run in the background or be grouped
- [ ] process: the harness's secret-echo guard blocks `grep -r`, `cat` of mise config and `env | rg`, and a blocked chain runs nothing
- [ ] learning: the box car's springs carry each corner's own lever-rule share of the chassis as Goose's do (rig.goose place_corners, suspension.goose), so every corner has the same sag g/w^2 and the car stands level in exactly the lever-rule loads; the first note called this a departure and was wrong
- [ ] decision: the steering stop is derived as in Goose's rig, the inner wheel's Ackermann angle at the cited lock (33.0 degrees), and a lock whose turning circle lies inside the track is refused, so the stop never holds a wheel short of its target and no figure of the box car's own stands in for it
- [ ] decision: the tyre carries the cited rolling resistance (0.015, skelly's), which Box3D leaves at none and which moves W3.2's predicted deceleration at 3500 N m from 5.363 to 5.506 m/s^2 (DESIGN.md); the joints carry the tuning's hold, not Box3D's 60 Hz
- [ ] decision: a scenario's defaults are the same at every rate (sleep off), the game's rate changing only the step and the sub-steps; the ground is Goose's 800 m by 1600 m box, 1100 m ahead of the car, because W2.1 runs about 116 m
- [ ] decision: the box car is a source root of its own, src/box_car, shared by the tests and sources-tests targets, so the sources' tests read the tyre and the other tests need no cache
- [ ] learning: a C3 `alias` is public to every importer, so two modules aliasing one type collide in a third that imports both; alias only in the module that owns the use
- [ ] learning: a wheel's separation under drive and steering is about a millimetre on the soft joint, so a gate of a later scenario sets its bound from its own load and not from the settled car's micrometre
- [ ] learning: `b3Joint_GetConstraintForce` on a wheel joint is faulty at the pin: b3GetWheelJointForce (wheel_joint.c 359-363) adds `lowerSuspensionLimit` in metres in place of `lowerSuspensionImpulse`, adds the upper impulse where the solver (545, 552) subtracts it, and maps the axes differently; read a load from the manifolds (`wheel::State.load`), whose sum is the weight at 60 Hz and 240 Hz
- [ ] learning: c3c's test runner captures a passing test's output, so a scenario's measured figures show only under `--test-show-output`; `mise run test` and `test-sources` forward their arguments after `--` to it
- [ ] learning: `import std::math` makes `Vec3` and `Quat` ambiguous with the physics binding's in that file; qualify them as `physics::Vec3`
- [ ] decision: W0 runs in the tests target (nothing in it depends on the tyre) and W1 in the sources tests, whose box car stands on the pinned tyre because W1.4's hold depends on it; the scenarios that gate a friction-dependent figure follow W1
- [ ] decision: the box car answers a command in src/box_car/driver.c3: a brake beats the throttle, the throttle is the constant drive (40 m/s top road speed, 490 N m a wheel), and a steer to the right is a negative joint angle, which the car's frames turn to the right (W0); the pedal and handbrake torques are read from the golden
- [ ] decision: Goose's W1.4 finding, that a 32-sided tyre keeps 0.6 to 0.9 of the free roll, is gated in W1.4 through the rig's `tyre_sides`, which swaps the sphere for a prism; the spec still refuses sides in the tuning, so the box car stands on spheres unless a scenario asks, and W10 measures the faceted wheel at speed
- [ ] backlog: the seam's `read` gives each wheel `angular_separation`, `touches_chassis` and `step_impulse`, which later scenarios (W6 and W8 gate the joint's separation) read

## Log
- 2026-12-16 initialized; designed from the Goose W at 267ec4e^, its tests at d4e4fb3 and pomar's W at d5a9434^
- 2026-12-16 revised after review: the boundary as one audited fail-closed list, the golden mass distribution required, the constructor enforced, the scenario and learning inventory completed, owner questions with their costs put on the dert sheet c3-w-questions
- 2026-12-16 revised after re-review: foreign declarations refused only in the simulation and the binding, the constructor's exceptions stated, Goose's observables and gates kept with pomar's measures beside them, the questions narrowed to the five parity leaves open
- 2026-12-16 revised after third review: predictions on Goose's standing height, W6.3's crossing conditions in full, the constructor's exceptions narrowed against merged B, the code-constants option held at compile time
- 2026-12-16 design reviewed ready; the sheet c3-w-questions is with the owner
- 2026-12-16 owner ruled all five, each the recommended option: settings in content/tuning.json, Goose's tub with probes, whole-car squat, spin-down torque off the rear margin, W2.4 to S4; execute begins with PR 1
- 2026-12-16 phase initialize → execute
- 2026-12-16 PR 1: the handbrake on S1's command, clamped through one `Command.clamped`
- 2026-12-16 PR 1 rebased onto c3 (S2's reader, S3's camera) and reviewed; the six findings fixed in one commit
- 2026-12-16 PR 1: the audited physics list, the settings and constructor, and the route check, with their negative tests
- 2026-12-16 sdl3 builds Box3D from the checkout, so a mise shim on PATH finds its versions
- 2026-12-16 PR 2 (worktree on c3 at ee8563c): the contact binding a wheel's load is read from (`b3Body_GetContactCapacity`, `b3Body_GetContactData`, the manifold mirrors with layout checks), on the audited list in a block of its own
- 2026-12-16 PR 2: the box car (src/box_car), its wheel seam, theory and harness, and its tests against the golden and the pinned vehicle
- 2026-12-16 PR 2 after review: rolling resistance and hold on the car, Goose's ground and scenario defaults, the stop derived from the lock, and tests of the built bodies
- 2026-12-16 PR 3 (worktree on c3-w-pr2): W0 and W1 on the box car, with the command driver, the tilt and the raised start
- 2026-12-16 PR 3 after review: W1.3 gates the signed forward speed, W1.4 gates the 32-sided tyre, W0's seam tests assert signs only, the constraint-force binding is dropped and its finding corrected, and the step impulse counts every point
