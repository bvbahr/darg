# Design

## Problem
The Goose line showed that Box3D wheel joints can carry a car through W0 to W12. This line has to show it again through C3's own binding (B), with the same gates, before S4's 4x4 depends on it. The Goose results do not carry over on their own. Its findings came through goose_physics' wrapper and defaults, and this line binds Box3D directly. Each of those findings is a property of Box3D at f555ee42, so it is confirmed here through B rather than assumed.

Wave A also waits on three small pieces that W is the first to need:
- S3's world and S2's mass test wait on the physics import boundary;
- S3's world waits on the world settings and the friction rule;
- S4 waits on the handbrake.

They go first, in a PR of their own, so the others are not held behind the scenarios.

## Approach

### PR 1: the shared pieces (before any scenario)

**Physics import boundary.**
- **What it allows.** src/sim may import `darg::physics`, the binding, and nothing that reaches a device, a renderer, the filesystem, a clock or a thread (D-F3G7J4PTL2L7V7IN).
- **Why both checks must change.** A source scan alone cannot hold the boundary (L-CYPAOLSEX5DWXX3O), so both checks extend together:
  - `mise-tasks/boundary`: adds `darg::physics` to what src/sim may import. It also scans src/physics with the same forbidden roots (toolchain/sim-boundary.json), so the binding cannot become a route around the boundary. The binding's `extern`/`@cname` stays allowed only under src/physics; src/sim still may not declare an extern.
  - `mise-tasks/sim-symbols`: compiles src/sim with src/physics. The undefined C symbols it then accepts are libm, the allocator and exactly the Box3D functions the binding declares. That list is read from the binding, not typed a second time, so the two checks cannot disagree.
- **The binding's surface is audited.**
  - `mise-tasks/unbound` already refuses the contact filter and pre-solve callback.
  - It is extended to refuse Box3D's profile, counters, recording and dump functions. Those are the only calls through which the library's clock and file I/O would reach the simulation.
- **The library's own reach, recorded rather than hidden.**
  - Clock: Box3D reads the clock internally (b3GetTicks) for profiling only.
  - Threads: it starts its own threads only when workerCount > 1 and no task callback is given.
  - Files: it has file I/O only in functions that stay unbound.
- **Negative tests.** In `mise-tasks/boundary-test`, two cases per forbidden root:
  - src/sim reaching the root directly;
  - src/sim reaching it through a module under src/physics.
  - A positive case shows src/sim importing the binding passes.
- **Build.** project.json moves src/physics into the shared sources, and the game links Box3D as the tests do. Until now the binding was test-only.

**World settings and one world constructor.**
- **What goes into content.** The world settings that darg decides move into content: the sub-step count and the worker count, beside `step_hz` and `gravity`. This follows the pillar that content holds values and code holds mechanisms, and B's harvest names it. Where they live is owner question 3.
- **One constructor builds every world.** One constructor in src/sim (cue: `darg::sim::world`, `world::create`) builds every world darg creates, in the game and in the tests. It:
  - fills the Box3D world definition from those settings;
  - installs `physics::product_friction` (D-G56RCNKVLOCELJNC).
- **Why one constructor.** B installs the friction callback per world by convention, which a new call site can forget. One constructor makes the rule hold by construction.
- **Testing the rule.** A test builds a world through the constructor and shows that a 0.4 patch under a 0.775 tyre mixes to 0.31. Only that test, and W3.4's control, resets the callback afterwards.
- **One shared step.** The game's step (rate and sub-steps from the shipped content) is reached through one shared entry. physics_step.c3's typed `SUB_STEPS` and `game_world_def()` are replaced by the constructor and that entry, so no test copies the game's numbers (D-WLIIH7NBQGAYV46D).
- **Test overrides.** A test that needs another rate, sub-step count, worker count, sleep or continuous setting copies the settings and overrides the field. It never fills a world definition itself.

**Handbrake on S1's command.**
- `Command.handbrake`, from 0 to 1, idle at 0, documented and held where S1 holds the pedals.
- Tests cover the range, IDLE and the stand-in ignoring it.
- The keys and gamepad button are S4's. W's scenarios set the field directly.
- W needs it for W1.4's slope hold and W3.3's handbrake stop; S4 needs it for the 4x4.

### The box car, the seam and the harness (PR 2 onwards)

**The box car.**
- It is a test fixture: one chassis body of boxes, four sphere tyres of the tyre's radius (D-LSGJGT7RDXZBPSIH), and joint frames rotated so frame A's x is chassis up and frame B's z is the axle (L-7GPZS5R3EZML2HV3).
- `collideConnected` stays false, and there are no group filters (D-L4XFPUD4MV7OZTA5).
- Whose figures it carries (mass, centre, inertia, tub, probes) is owner question 1.
- The tyre is 0.775 under the product rule. The spring's hertz is converted from the body frequency through the joint's reduced mass.
- Every value is derived in code from cited figures, so a test fails if a figure drifts.

**The wheel seam** (build, apply, read), as on both lines:
- **build** creates the wheel body, shape and joint from the spec. Every wheel has steering enabled, and the unsteered ones are held at a zero limit. This removes Box3D's doubled warm-start of the spin impulse (L-7GPZS5R3EZML2HV3).
- **apply** sets motor speed, torque and the steering target. It wakes the chassis whenever something changed, because the motor setters do not wake an island.
- **read** returns travel, spin, steering angle, load, joint separation and grounded.

The tests see only the seam, the chassis and the commands. That is what lets S4 replace the box car with the 4x4, and what lets a failed test stand as evidence for cast-based wheels (D-NX224MMW3L42D7YP).

**The harness** (cue: src/tests/scenario.c3, theory.c3, harness.c3) mirrors Goose's at d4e4fb3:
- **Config** holds the world settings plus scenario fields: step, sub-steps, workers, sleep, continuous, contact hertz, tilt, bank. It defaults to the Goose scenario's 60 Hz with 4 sub-steps. `the_games()` reads the shipped content.
- **Building blocks:**
  - `create`, `at_rest`, `rolling`, `constant_drive` (D-ONPBCD7BAKR2L2P6);
  - `add_slab` and `add_ridge`;
  - `step` and a sample per step;
  - `run` and `run_held` over a command script.
- **Checks:** `check`, `within`, `near` and `refuses` assert. `measure` prints `name = value` and never asserts.
- **Predictions** come from theory functions over the spec, never from a first run.

### Scenarios W0 to W12

Each is mapped from the Goose test at d4e4fb3 named beside it, run on the box car, with the gate and rate the Gate matrix in STATE.md fixes. Pomar's inputs on the same Box3D revision enter only where the owner rules for them (see Owner questions).

| W | Goose source | What it shows here |
|---|---|---|
| W0 | wheel_axis_tests | joint axes and signs through B's frames: slide on A's x, spin on B's z, steer on A's x, positive command to the right |
| W1 | rest_tests | settle on the spring theory, loads summing to the weight, ring-down at 2 Hz and 0.7, sleep and wake, the slope held by the handbrake and the free roll |
| W2 | drive_tests | torque to force, the spin clamp and `allowFastRotation`, squat, traction limit at `mu g`; W2.1 drift at the game's step, the 60 Hz run and centred control measured |
| W3 | brake_tests | W3.1 locked stop, W3.2 pedal lag and the full pedal at both rates, W3.3 handbrake, W3.4 patch under the product rule with the default-mixing control measured |
| W4 | (folded into W2 and W3) | the evidence for the friction rule |
| W5 | steering_tests | standstill steer, kinematic corner against the bicycle model, limit cornering |
| W6 | bump_tests | ridge travel, the joint filter against the tub and probes, the stop run, crossed ground |
| W7 | grip_tests | the 0.35 patch mid-corner and the switched ground, both gated at 0.35 |
| W8 | landing_tests | drops of 0.1, 0.5 and 2.0 m across hold hertz 30/60/120 and sub-steps 2/4/8, no energy gained |
| W9 | stability_tests | the drive over steps 1/15 to 1/240 by sub-steps 1/4/8, bits repeated run to run and with 1 against 4 workers |
| W10 | wheel_shape_tests | sphere against hulls, and the tyre's rolling resistance as drag |
| W11 | obstacle_tests | 0.05 m wall, 0.02 m strip, 0.25 m step, continuous collision on and off |
| W12 | tilt_tests | tilt table against `t / 2h` |

**Rates.**
- The game steps at 240 Hz in 8 sub-steps (D-WLIIH7NBQGAYV46D). "The game's step" in a gate means the rate and sub-steps read from the shipped content through the one entry.
- "60 Hz" means 1/60 s with 4 sub-steps, the Goose scenario default.
- A gate the matrix does not place runs where the Goose scenario runs it.
- The eight sub-steps are content, so the tests reach them through the constructor and never hold their own copy. A change to the shipped rate then moves every game's-step gate with it, as D-WLIIH7NBQGAYV46D asks.

**Workers.**
- Both lines ship 1 worker (pomar L-P3Z7CTGBHXITJHEO), and the shipped content says 1.
- W9 runs its drive at 1 and at 4 workers and compares the raw bits of every transform, as the Goose scenario does.
- The friction callback runs on Box3D's worker threads (B's L-ZCWUYC5763RTFJCH). `product_friction` is pure, so it is safe there, and W9 is where a fault would show.
- Pomar found that one car never reaches a second thread, since contacts are solved in blocks of at least 20. Whether a many-contact comparison is added beside W9 is owner question 2e.

**Predictions recomputed under the tyre rule.**
- These predictions depend on the tyre's friction. Each is recomputed from the fixture's spec, the tyre's 0.775 and the product rule, with no contact filter or pre-solve callback (D-PV3AU6XJN4FGTJT5). Each is printed beside the gate it feeds, and the gate's threshold stays as stated:
  - W2 traction limit, `mu g`;
  - W3.1 stopping distance `v^2 / 2 mu g` and its dive;
  - W3.2 the grip torque at each wheel, against the pedal, which decides which wheels can lock;
  - W3.3 the rear-lock deceleration under the load transfer;
  - W3.4 the patch's `0.775 x 0.4` and its deceleration;
  - W5.3 the limit lateral acceleration;
  - W7 the patch's `0.775 x 0.35` limit;
  - W12 the slab's friction, chosen so the product still cannot slide.
- Predictions that do not depend on the tyre are not recomputed: spring, ring-down, torque to force, kinematic curvature, drops and tilt angle.

**Goose learnings confirmed through B.**
- Each claim in L-7GPZS5R3EZML2HV3, L-FPJ7IBNPAAUNB2AN, L-4PMAVJAW3V3UP36J and L-ZKHGBSKAS25GP6BY is tied to the scenario that shows it on this line:
  - axes in W0;
  - the reduced-mass spring in W1;
  - the spin clamp in W2;
  - the doubled warm-start in W2 with steering off as a measured control;
  - a stale joint force against manifold load in W1;
  - sub-step sink in W8 and W9;
  - shape loss in W10;
  - the slide as a brake in W5.3;
  - acceleration from velocity in W5.3 and W7.
- A claim this line contradicts becomes a learning of its own, with the test.

**Bindings W adds.** B binds no contact data. Reading load and contact needs the body's contact data and the manifolds (cue: `b3Body_GetContactData`). They are added in PR 2, each with a layout test as B's are. They are not filters or callbacks.

### What W hands on
- **To S3:**
  - the world constructor and the content it reads;
  - the extended boundary;
  - the shared game-step entry.

  S3 owns the production world's lifetime, poses and interpolation, built on them.
- **To S4:**
  - the handbrake on the command;
  - the wheel seam;
  - the harness;
  - W0 to W12 written against the seam and the spec, so moving them onto the 4x4 swaps the fixture and recomputes the predictions, with the gates unchanged;
  - the box car, deleted when S4 moves the scenarios.

  The 4x4's own checks are S4's: multipart filtering, wheel shape (D-LSGJGT7RDXZBPSIH), and the lighter-rear lock.
- **To the milestone:** a five-dimension learning (toolchain, development friction, FFI, correctness, performance).

## Alternatives considered
- **Install friction mixing per world by convention** (B's state). Lost, because one forgotten call site gives `sqrt(a b)` silently, and W3.4 would be the only thing to notice.
- **Keep the world settings as typed constants** in the tests' step entry (B's `SUB_STEPS`). Lost to the content pillar, and because the game and the tests would hold two copies.
- **A C shim to keep Box3D out of the sim's symbol check.** Lost because the binding is pure C3 by design (B), and the check can read the binding's own declarations.
- **Start the scenarios on the 4x4 directly.** Lost because the 4x4 is S4's. The PLAN has W start from the box car as its regression guard until S4.

## Owner questions
Each is a point where the Goose and pomar lines took different paths that W meets. None is decided here (D-5JO7DWGY6YPT64RZ), and each needs the owner's ruling before the scenario it touches is written.

1. **Which box car.**
   - Goose's: 1785 kg, tub half-width 0.60, fender probes.
   - Pomar's: S2's golden dry build at 1687.0 kg (D-S67DLKNZNYBBPKGY), tub half-width 0.30, and a separate W6.0 fixture for the joint filter.
   - A third option: the golden figures with Goose's tub and test-only probes, so W6 and W11 run as Goose states them.
2. **How quantities are measured.** In each case Goose's method gates and pomar's is the alternative.
   - a. Load (W1.1, W6.3): Goose divides the manifold normal impulse by the sub-step. Pomar uses the whole car's momentum and a suspension estimate per wheel (pomar's D-VYULNJ4BUTLR2Q4U), because the last sub-step's impulse reads zero on a rolling wheel.
   - b. Lateral acceleration (W5.3, W7): Goose uses successive velocities. Pomar uses the whole car's momentum against normal impulses.
   - c. Patch isolation (W3.4, W7): Goose uses a patch raised 2 mm and windows set by position. Pomar uses flush butt-joined slabs and windows from contact occupancy, because 2 mm is inside Box3D's 5 mm slop and 20 mm speculative distance.
   - d. W12: Goose steps the tilt in 5 degree steps and takes the first angle that tips. Pomar bisects.
   - e. W9 workers: Goose compares the car's drive only. Pomar adds a many-contact fixture so a second thread actually runs.
3. **Where the world settings live.**
   - Goose: code constants.
   - Pomar: a content document of their own (pomar's D-77ZYY7K3P3I5ZF57) holding every world field.
   - A third option: beside `step_hz` in content/tuning.json, with only the fields darg sets.
4. **Load transfer theory for squat and the rear lock (W2, W3.3).**
   - Goose: the chassis's mass times the chassis's height.
   - Pomar: the whole car's `M h / L` (pomar's D-SXW2OFVCDNC5KF5E).
   - This choice moves a prediction, never a threshold.
5. **W6.3 slab height.** Goose uses 0.08 m and 0.15 m. Pomar used 0.06 m.
6. **How much of the binding the simulation may reach.**
   - Goose's sim imports the physics package whole.
   - Pomar lists the Box3D functions the sim may call (pomar's D-SZCMDY3TVLSO7VHX).
   - This design audits the binding's surface instead. An owner ruling for pomar's list adds a narrower list for src/sim.
7. **The W3.2 full pedal on a symmetric car.** This is a parity question, not a divergence.
   - The gate is "the lighter rear locks, the other three roll". It comes from the 4x4's off-centre mass (D-DU42U7DAXOV6LMZ7). A box car symmetric left to right has no lighter rear.
   - The options:
     - hold the gate as written and report it failing on the box car until S4;
     - give the box car skelly's off-centre centre;
     - read "which wheel locks" as the prediction recomputed from the spec.
   - Pomar recorded its lock with a 4 % margin. The parity rule sends this to the owner, not to a new bound.

## Risks & open questions
- B is not merged yet. PR 1 starts from it.
- **The boundary.** It now admits a C library that reads the clock and can start threads internally. The audit holds only while the unbound list covers the calls that expose them. A Box3D bump has to re-read that list (D-73CFM6YJXEGNM6FO).
- **The manifold load at 8 sub-steps.** Whether the manifold load reading holds at the game's 8 sub-steps, as it did at 60 Hz in 4, is unknown until W1 runs. That is one reason question 2a matters.
- **A gate failing at its threshold.** Some gates were set on the Goose 4x4 and may not hold on a box car, W3.2 among them. Such a failure goes to the owner with the run.
- **The tyre's figure.** It should come from skelly through S2's route, as the 4x4's will. If that route is not there when W needs it, the fixture cites skelly's two figures and computes the mean in code, and a backlog item routes it later.
