# Design

## Problem
The Goose line showed that Box3D wheel joints can carry a car through W0 to W12. This line has to show it again through C3's own binding (B), with the same gates, before S4's 4x4 depends on it. The Goose results do not carry over on their own: its findings came through goose_physics' wrapper and defaults, and this line binds Box3D directly. Each finding is a property of Box3D at f555ee42, so it is confirmed here through B, by a named test, rather than assumed.

Wave A also waits on three small pieces that W is the first to need:
- S3's world and S2's mass test wait on the physics import boundary;
- S3's world waits on the world settings and the friction rule;
- S4 waits on the handbrake.

They go first, in a PR of their own, so the others are not held behind the scenarios. Owner question 1 (where the world settings live) shapes that PR and is ruled before it starts.

## Approach

### PR 1: the shared pieces (before any scenario)

**Physics import boundary: one audited surface, fail-closed.**
- **What it allows.** src/sim may import `darg::physics`, the binding, and nothing that reaches a device, a renderer, the filesystem, a clock or a thread (D-F3G7J4PTL2L7V7IN).
- **One list, read by both checks.** The Box3D functions darg may bind are one audited list (cue: a `physics` section of toolchain/sim-boundary.json). Permission comes from the list, never from what happens to be declared. The source check and the compiled check both read it (L-CYPAOLSEX5DWXX3O), so they cannot disagree, and a function newly declared in the binding is refused until it is read and listed.
- **Where foreign declarations are refused.** The rule covers the simulation and the binding, the two trees the game's simulation is built from. src/tests keeps the foreign test helpers B declares for its probes (the layout, friction and by-value tests' `darg_*` functions in physics/probe), which the simulation cannot reach.
  - `mise-tasks/boundary` (source):
    - `extern`/`@cname` stays refused in src/sim, as S1 has it;
    - in src/physics it is allowed only for names on the list;
    - a listed name the binding no longer declares is refused too, so the list cannot go stale;
    - a module declared as `darg::physics` or below it, outside src/physics, is refused, so no file joins the binding from elsewhere;
    - src/physics is scanned against the same forbidden roots, and every S1 syntax refusal (builtins, aliases, `$embed`, `$$` compile-time reads, string-evaluated names, initializers and finalizers) still holds there apart from the listed externs;
    - src/sim may not import a test module, as S1's allowlist already holds.
  - `mise-tasks/sim-symbols` (compiled): compiles src/sim with src/physics. The undefined C symbols it accepts are libm, the allocator and exactly the listed Box3D functions; any other foreign name fails, a test helper's among them.
- **Refused by name, whatever the list says.** A list that names one of these is itself refused by both checks, so a listing cannot admit them:
  - the contact filter and pre-solve callback (D-PV3AU6XJN4FGTJT5), which B's `mise-tasks/unbound` already refuses anywhere in the physics sources and which stays;
  - the clock, threading and timing calls in base.h: `b3GetTicks`, `b3GetMilliseconds`, `b3GetMillisecondsAndReset`, `b3Yield`, `b3Sleep`;
  - the file and debug calls: `b3DynamicTree_Save`, `b3DynamicTree_Load`, `b3DumpHeightData`, `b3LoadHeightField`, the recording calls (`b3CreateRecording` to `b3LoadRecordingFromFile`), `b3World_GetProfile`, `b3World_GetCounters` and the `b3World_Dump*` calls.
- **Why it is one fail-closed list and not a choice for the owner.** The PLAN asks that the simulation reach nothing that touches a device, a renderer or the filesystem. Goose's shape, the package imported whole and held only by the forbidden roots, fails open: a newly declared clock or file call would pass unseen. So it cannot meet that requirement and is not offered. Pomar's shape, one list of the binding's declarations, is the one this design takes. A narrower list of what src/sim alone may call would be an engineering refinement with no access policy of its own for the owner to rule, so it is left out until a call needs it.
- **The library's own reach, recorded rather than hidden.**
  - Clock: Box3D reads the clock internally for profiling.
  - Threads: it starts its own threads only when workerCount > 1 and no task callback is given.
  - Files: it does file I/O only in calls that stay refused.
  These sit inside the library, past what either check can see. The refused list is what keeps them from reaching the simulation, so a Box3D bump re-reads it (D-73CFM6YJXEGNM6FO).
- **Negative tests.**
  - Source cases in `mise-tasks/boundary-test`:
    - each forbidden root reached from src/sim directly, and through a module under src/physics;
    - an extern in src/sim;
    - an unlisted name inside src/physics;
    - a listed name left undeclared;
    - a `darg::physics` module declared outside src/physics;
    - an S1 syntax refusal placed inside src/physics;
    - a src/sim module importing a test module that holds a foreign helper.
  - Compiled cases in `mise-tasks/sim-symbols-test`. The check keeps only what a `darg.sim.*` root reaches and drops the rest (its version script and section collection), so each case calls the offending function from an exported simulation function, or the call would vanish before the check reads it:
    - a sim root calling an unlisted Box3D function through the binding;
    - a sim root calling a test helper's foreign function.
  - Conflicting-policy cases, in both test tasks: a list that names `b3GetTicks` as permitted, with a sim root calling it. Both checks refuse it, which shows the by-name refusal holds even when the name is listed.
  - Positive cases:
    - src/sim importing the binding passes both checks;
    - the test target still builds and runs with B's foreign helpers (`mise run test`).
- **Build.** project.json moves src/physics into the shared sources, and the game links Box3D as the tests do.

**World settings and one world constructor.**
- **The settings are content.** The sub-step count and the worker count are values, so content holds them (PILLARS). The shipped tuning does not yet declare a worker count; PR 1 adds both. Where they live is owner question 1; if the owner rules for code constants (1c), they are constants under the owner's exception to that pillar, and every "from content" below reads "from the constants module".
- **They are validated before the simulation sees them.** The content loader refuses a sub-step count below 1 and a worker count outside 1 to 32, Box3D's `B3_MAX_WORKERS`. Box3D would otherwise clamp them silently (physics_world.c's worker setup and its `b3MaxInt(1, subStepCount)`), and a run would differ from its settings without a sign. Refusal tests cover 0, a negative count and 33. The simulation receives the validated settings, as it receives tuning today, and reads no file. If the owner rules for code constants (question 1c), there are no loaded counts to refuse: the same ranges are held at compile time instead, by `$assert`s beside the constants, and negative build cases compile the constants module with each count set to 0 and to -1, and with the worker count set to 33, one case at a time, and expect each build to fail. The settings criterion then reads "compile-time assertions" in place of "the content loader".
- **One constructor** (cue: `darg::sim::world`, `world::create`). It:
  - fills the Box3D world definition from the validated settings;
  - installs `physics::product_friction` (D-G56RCNKVLOCELJNC).

  Installing the callback per world by convention, as B does now, silently falls back to Box3D's default rule at any call site that forgets.
- **It is the only route, and a check holds that.** Two prohibitions, each with its own short exception list, and each tested on its own:
  - **Raw world creation.** `physics::create_world` may be named only in src/sim/world.c3, in the binding's own declaration, and in physics_friction_tests.c3 for B's controls that need a world the constructor would not make:
    - the default-mixing control (`Install.NONE`), a world with no rule;
    - the post-creation control (`Install.AFTER_THE_WORLD_EXISTS`), a world whose rule is set after it exists;
    - the 400-box worker probe (`threads_the_rule_ran_on`), whose definition carries `noting_product`, the production rule behind a thread note, in place of the production rule.

    B's `measured_friction` shares one raw creation across all three of its modes today. PR 1 splits it: `Install.IN_THE_DEFINITION` takes the constructor, so that test shows the constructor's own world mixing by the product, and only the other two keep raw creation. The check works per file, so this split is held by review of that one file. Ordinary tests move onto the constructor, among them B's car world in physics_world_tests.c3 (its `build`), which takes the constructor with sleep and workers overridden.
  - **Callback replacement.** `physics::world_set_friction_callback` may be named only in the binding's own declaration, in the post-creation control in physics_friction_tests.c3, and in W3.4's default-mixing control, which resets the callback on a world the constructor made. The worker probe installs its rule in the definition, not through the setter, so it needs no exception here.
  - Negative tests: a raw `create_world` in W3.4's control file is refused, as W3.4 needs only the reset; a callback replacement in an ordinary test is refused; a raw creation in an ordinary test is refused.
- **Testing the rule.** A test builds a world through the constructor and shows a 0.4 patch under a 0.775 tyre mixing to 0.31.
- **One shared step.** The game's step (rate and sub-steps from the shipped content, or the constants module under 1c) is reached through one shared entry. physics_step.c3's typed `SUB_STEPS` and `game_world_def()` are replaced by the constructor and that entry, so no test copies the game's numbers (D-WLIIH7NBQGAYV46D).
- **Test overrides.** A test that needs another rate, sub-step count, worker count, sleep or continuous setting copies the validated settings and overrides the field. It never fills a world definition itself, apart from B's binding controls named above (the default-mixing and post-creation controls and the worker probe), which need a world the constructor would not make.

**Handbrake on S1's command.**
- `Command.handbrake`, from 0 to 1, idle at 0, documented and held where S1 holds the pedals.
- Tests cover the range, IDLE and the stand-in ignoring it.
- The keys and gamepad button are S4's. W's scenarios set the field directly.
- W needs it for W1.4's slope hold and W3.3's handbrake stop; S4 needs it for the 4x4.

### The box car, the seam and the harness (PR 2 onwards)

**The box car.**
- **Mass distribution.** It carries skelly's golden mass distribution (fixtures/classic_4x4_golden.json): chassis and whole-car mass, the centre with its offset of about 0.025 m to the right, inertia, and the wheels' mass, positions and radius (D-S67DLKNZNYBBPKGY). This is required, not an option: two fixed gates need it.
  - W3.2's full pedal is gated on "the lighter rear locks, the other three roll". Only an off-centre mass has a lighter rear.
  - W2.1's centred control is a copy with the centre moved onto the midline and each corner's load share worked again (D-DU42U7DAXOV6LMZ7).
  A symmetric car would have neither, and changing what W3.2 judges would change the gate, not its prediction. If the box car fails either gate at its threshold, the failure goes to the owner with its run.
- **Standing height.** The car stands on its lowest wheel, as Goose's `standing_height` has it (vehicle.goose 153–157): the golden wheel centres are 0.368 m up the vehicle frame with a 0.375 m radius, so the frame rises by 0.007 m, and every centre height above the ground adds that lift (theory.goose 28–35). The whole car's centre stands at 0.6408 + 0.007 = 0.6478 m and the chassis's at 0.6592 + 0.007 = 0.6662 m.
- **The design's check that W3.2's gate is reachable.** W's theory recomputes these from the fixture and prints them; the figures here only show the gate can be met. Every figure is computed from the golden's unrounded inputs; the values shown are rounded for reading, so redoing a step from them can differ in the last digit.
  - The wheel's inertia follows the reference's fitted boxes (rig.goose 187–198), not a uniform disc: the golden gives the wheels' mass and radius, not their inertia, and the wheel model's two concentric collision boxes (0.1875 x 0.75 x 0.75 m and 0.125 x 0.4375 x 0.4375 m, in the box car's document and held to the pinned model) share the 26.6 kg by volume, 216 to 49, about the hub: `I = 2.1895 kg m²` about the axle and `1.1647` about a diameter. A uniform disc, `26.6 x 0.375² / 2 = 1.870`, gave W3.2's rear right 0.732 of the road's spin at 60 Hz against Goose's 0.807, under the gate, and W3.1's speed after the stop a negative residual; the fitted tensor gives 0.808 and a positive one, with the gates as written.
  - Deceleration at the full pedal (900 + 900 + 850 + 850 = 3500 N m), as Goose's `brake_deceleration`: `(3500 / 0.375 + 0.015 x 1687 x 9.81) / (1687 + 4 x 2.1895 / 0.375²) = (9333.3 + 248.2) / 1749.3 = 5.477 m/s²`.
  - Corner shares of the chassis's weight, as Goose's `static_load_shares` (additive levers from the wheels' mean): `0.25 + (x_c / (4 x 0.743²)) x_i + ((z_c - 0.07) / (2 (1.27² + 1.27²))) (z_i - 0.07)` with the chassis centre at x_c = -0.0245, z_c = 0.0835 (left is +x). Rear left 0.2391, rear right 0.2556.
  - Static load: rear left `(0.2391 x 1580.6 + 26.6) x 9.81 = 3968 N`, rear right 4224 N.
  - Load moved off each rear: `0.5 x 1687 x 5.477 x 0.6478 / 2.54 = 1178.3 N`.
  - Grip torque at the tyre's 0.775: rear left `0.775 x (3968 - 1178.3) x 0.375 = 810.8 N m`, rear right `0.775 x (4224 - 1178.3) x 0.375 = 885.2 N m`.
  - Against the 850 N m pedal: the lighter rear (left) is `850 / 810.8 = 1.048`, 4.8 % over, in Goose's form; with the spin-down torque `2.1895 x 5.477 / 0.375 = 32.0 N m` taken off, `818.0 / 810.8 = 1.009`, 0.9 % over. Both predict a lock, the second by a thin margin. The heavier rear is at 0.960 and 0.924 and rolls in both.
- **Geometry.** The rest is a test fixture: one chassis body of boxes, four sphere tyres of the tyre's radius (D-LSGJGT7RDXZBPSIH), and joint frames rotated so frame A's x is chassis up and frame B's z is the axle (L-7GPZS5R3EZML2HV3). `collideConnected` stays false, with no group filters (D-L4XFPUD4MV7OZTA5).
- **Which historical collision geometry the chassis keeps is owner question 2**, ruled before the shared fixture is built in PR 2, since every scenario after it runs on that fixture. The golden figures give mass, centres, inertia and wheel positions, not a body width, so each candidate tub is a surrogate for the 4x4's body. Goose's tests at d4e4fb3 run on the 4x4's own many-box body, and pomar's box car has a centred mass. Neither line's figures therefore compare one to one with this fixture's, whichever tub it keeps.
- **The tyre's friction** is read from skelly's content, as D-G56RCNKVLOCELJNC requires: the mean of `wheel_205r16`'s lateral and longitudinal peaks, in the pinned vehicles.json that `mise run vehicle-sources` verifies. The figures are not copied into darg. S2 owns the vehicle reader. W coordinates with S2 before PR 2: it uses S2's reader if it has landed, and otherwise adds a minimal verified reader of that one item, which S2 then takes over. How the tests reach the cache while reading no file at run time is part of that coordination.
- **The spring's hertz** is converted from the body frequency through the joint's reduced mass. Every value is derived in code from cited figures, so a test fails if a figure drifts.

**The wheel seam** (build, apply, read), as on both lines:
- **build** creates the wheel body, shape and joint from the spec. Every wheel has steering enabled, and the unsteered ones are held at a zero limit. This removes Box3D's doubled warm-start of the spin impulse (wheel_joint.c).
- **apply** sets motor speed, torque and the steering target. It wakes the chassis whenever something changed, because the motor setters do not wake an island (joint.c).
- **read** returns travel, spin, steering angle, load, joint separation and grounded.

The tests see only the seam, the chassis and the commands. That is what lets S4 replace the box car with the 4x4, and what lets a failed test stand as evidence for cast-based wheels (D-NX224MMW3L42D7YP).

**The harness** (cue: src/tests/scenario.c3, theory.c3, harness.c3) mirrors Goose's at d4e4fb3:
- **Config** holds the world settings plus scenario fields: step, sub-steps, workers, sleep, continuous, contact hertz, tilt, bank. It defaults to the Goose scenario's 60 Hz with 4 sub-steps. `the_games()` reads the shipped content, or the constants module under 1c.
- **Building blocks:**
  - `create`, `at_rest`, `rolling`, `constant_drive` (D-ONPBCD7BAKR2L2P6);
  - `add_slab` and `add_ridge`;
  - `step` and a sample per step;
  - `run` and `run_held` over a command script.
- **Checks:** `check`, `within`, `near` and `refuses` assert. `measure` prints `name = value` and never asserts.
- **Predictions** come from theory functions over the spec, never from a first run.

**Bindings W adds.** Each joins the audited list, with a layout test as B's do. None is a filter or a callback.
- `b3Body_GetContactData` and the manifold types, for load and contact;
- `b3Joint_GetConstraintForce`, for the stale-force comparison.

### Scenarios W0 to W12

This inventory is the slice's working detail. Each line is a Goose test at d4e4fb3 carried onto the box car, with its observables, setup and gates, at the rate the Gate matrix in STATE.md fixes. "Gated" asserts; "measured" prints beside it. Parity fixes the Goose scenarios with their gates, so pomar's different measures on the same Box3D revision run only as supplementary evidence beside them (see "Settled by parity"). Replacing a Goose measure or setup would be reopening parity, not a neutral choice.

| W | Goose source | Carried here |
|---|---|---|
| W0 | wheel_axis_tests | joint axes and signs through B's frames: slide on A's x, spin on B's z, steer on A's x, positive command to the right |
| W1 | rest_tests | settle on the spring theory; loads summing to the weight; ring-down at 2 Hz and 0.7; sleep and wake; the slope held by the handbrake, and the free roll |
| W2 | drive_tests | torque to force; the spin clamp and `allowFastRotation`; squat; traction limit at `mu g`; W2.1 drift at the game's step, the 60 Hz run and the centred control measured; W2.1 spin lead gated at both rates (60 Hz 0.15, the game's step 0.03); W2.5 road-speed drop gated at the game's step (0.01 m), 60 Hz measured |
| W2.4 | drive_tests | the engine's curve, gearbox and pulling away: the 4x4's drivetrain, which the box car does not have. Who carries it is owner question 5; the gate stays mandatory wherever it lands |
| W3 | brake_tests | W3.1 locked stop and dive. W3.2 at both rates: the lag under the grip at 0.8 of the pedal, together with its separate assertion that the lighter rear's 0.8 pedal torque is under its grip torque in the dive; and the full pedal. W3.3 handbrake. W3.4 a 2 mm raised patch under the product rule, its windows set by the chassis's position, and the default-mixing control measured |
| W4 | (folded into W2 and W3) | the evidence for the friction rule |
| W5 | steering_tests | W5.1 standstill steer, the inner wheel's angle against its Ackermann target. W5.2 kinematic corner against the bicycle model, the loaded rear wheels' steering error gated at 0.05 degrees. W5.3 limit cornering: acceleration across the travel from per-step velocities as a share of `mu g`, gated [0.6, 1.1]; rear steering error at most 0.5 degrees; roll; speed lost |
| W6 | bump_tests | ridge travel; the joint filter against the tub and probes; the stop run; W6.3 crossed ground, each slab height gated as Goose's `cross` does (bump_tests 308–359): the crossing is the longest unbroken run of diagonal samples (front left and rear right over their slabs and up by strictly more than 0.9 x the slab height, the other two off them and up by strictly less than 0.7 x it), and it lasts at least 0.2 s; at least one valid 12-step window lies inside it, starting 0.1 s or more after the crossing begins, the load being the manifold reading averaged over the window; the largest lean over the whole trace is within [0, 6] degrees inclusive. The share gated is the minimum, over every valid window and every wheel, of the window's mean load over that wheel's static load (bump_tests 333–354). Then the paired gates: that lightest share of its static load at the 0.08 m lift within [0.02, `1 - lift / (2 * sag) + 0.05`], and at 0.15 m within [0, the 0.08 m share] |
| W7 | grip_tests | the 0.35 patch mid-corner and the switched ground, both gated at 0.35. W7.1 windows come from the wheel hubs, over the patch and within a tyre's radius of it, not the chassis's position. Gated: the mean lateral acceleration on the patch as a share of its limit [0.8, 1.2], and as a share of the plain ground's [0.5, 0.88] |
| W8 | landing_tests | drops of 0.1, 0.5 and 2.0 m across hold hertz 30/60/120 and sub-steps 2/4/8; no energy gained |
| W9 | stability_tests | the drive over steps 1/15 to 1/240 by sub-steps 1/4/8; the 1 ms cell with 1 sub-step; rest at 1 ms; signed zeros told apart; the repeat and the 1-against-4-workers comparison |
| W10 | wheel_shape_tests | sphere against hulls; the tyre's rolling resistance as drag |
| W11 | obstacle_tests | 0.05 m wall, 0.02 m strip, 0.25 m step, continuous collision on and off |
| W12 | tilt_tests | tilt table in 5 degree steps to 55: stable at 30 degrees, with drift under 0.05 m; tips by 55; the first stepped angle over, as a share of the static `t / 2h` angle, within [0.8, 1.0] |

**Rates.**
- The game steps at 240 Hz in 8 sub-steps (D-WLIIH7NBQGAYV46D). "The game's step" in a gate means the rate and sub-steps read from the shipped content (or the constants module under 1c) through the one entry.
- "60 Hz" means 1/60 s with 4 sub-steps, the Goose scenario default.
- A gate the matrix does not place runs where the Goose scenario runs it.
- The eight sub-steps are content (or one constant under 1c), so the tests reach them through the constructor and never hold their own copy. A change to the shipped rate then moves every game's-step gate with it.

**Workers: determinism and concurrency are told apart.**
- **Determinism (gated).** W9 runs the drive twice and with 1 against 4 workers, at 60 Hz with 4 sub-steps as Goose does. It asserts that every component of every transform is the same bit for bit at every step.
- **Concurrency.** One car need not run a second thread, since Box3D collides contacts in ranges of at least 20 (physics_world.c). So W9's bit-identity does not show the friction callback running concurrently. That evidence is B's 400-box probe, reused as it stands. `product_friction` is pure, so concurrency cannot change its answer.
- **Pomar's many-contact comparison** (pomar's L-P3Z7CTGBHXITJHEO) checks the bodies of a many-contact pile bit for bit across 1 and 4 workers. It runs beside W9 as a supplementary measured comparison. It changes no acceptance, so it is not put to the owner.
- Both lines ship 1 worker, and the shipped content says 1.

**Predictions recomputed under the tyre rule.**
- These depend on the tyre's friction. Each is recomputed from the fixture's spec, the tyre read from skelly and the product rule, with no contact filter or pre-solve callback (D-PV3AU6XJN4FGTJT5). Each is printed beside the gate it feeds, and the gate's threshold stays as stated:
  - W2 traction limit, `mu g`;
  - W3.1 stopping distance `v^2 / 2 mu g` and its dive;
  - W3.2 the grip torque at the lighter rear against the pedal, which decides which wheels can lock;
  - W3.3 the rear-lock deceleration under the load transfer, `mu (rear share) g / (1 + mu h / L)` with whole-car figures, the same formula on both lines;
  - W3.4 the patch under the product, `0.775 x 0.4`, and its deceleration; and the default-mixing control's prediction, the geometric mean `sqrt(0.775 x 0.4) g`, printed beside the control's measured figure;
  - W5.3 the limit lateral acceleration;
  - W7 the patch's `0.775 x 0.35` limit;
  - W12 the slab's friction, chosen so the product still cannot slide.
- W3.2's two assertions at 0.8 of the pedal stay as Goose has them, at both rates:
  - the lighter rear's 0.8 pedal torque is under its grip torque in the dive;
  - the spin lag is within 0.2 at 60 Hz and 0.1 at the game's step.
- Predictions that do not depend on the tyre are not recomputed: spring, ring-down, torque to force, kinematic curvature, drops and tilt angle.

### Settled by parity
"What parity fixes" holds the Goose scenarios with their gates, so where pomar measured differently W keeps Goose's observable and gate. Pomar's measure runs beside only where it adds evidence, and is never gated. None of these is put to the owner, since replacing a Goose measure or setup would reopen parity. If the Goose measure proves unreliable on this line (a window contaminated, a reading invalid), that is a gate failing, and it goes to the owner with its run.
- **W6.3 load.**
  - Gated: Goose's paired gates on the manifold load (table above).
  - Beside it: pomar's one-sub-step contact reference, which pomar used to assert its 0.06 m step, as supplementary evidence of the per-wheel load.
  - Not gated: pomar's load from the whole car's momentum with a suspension estimate per wheel (pomar's D-VYULNJ4BUTLR2Q4U). It is an estimate in place of the per-wheel reading Goose's gates are set on.
- **Lateral (W5.3, W7).**
  - Goose gates acceleration from per-step velocities: across the travel in W5.3, and the window mean on the patch in W7.
  - Pomar's W5.3 figure is a different observable, the sideways impulse as a share of `mu` times the normal impulses (pomar's L-RGJ7VACAYVPQBW65). It is printed beside W5.3 as such, not as an acceleration.
- **Patches (W3.4, W7).**
  - Kept: Goose's 2 mm raise, with W3.4's windows from the chassis's position and W7's from the wheel hubs.
  - Beside them: a contact-occupancy count printed for each window, which shows whether a wheel off the patch touched it. A 2 mm raise is inside Box3D's 5 mm slop and 20 mm speculative distance.
  - Pomar's flush butt-joined slabs bring a seam a wheel can catch on, so they are not added.
- **W12.**
  - Gated: Goose's 5 degree steps, the stability and drift at 30 degrees, and the first stepped angle over against theory.
  - Beside them: pomar's step-then-bisect angle, as a finer measured figure.
- **W9 workers.** Pomar's many-contact comparison runs beside W9 (see Workers).

**Goose learnings, each claim tied to a named test.** A claim counts as confirmed only when its named measurement passes on this line. One this line contradicts becomes a learning of its own, with the test. Each row is a solver property or a driving observation W measures. A figure the learnings give for the 4x4 alone, such as its solid axles' articulation, is not claimed by W.

| Claim (learning) | Test that confirms or contradicts it |
|---|---|
| axes: A's x slide, B's z spin, A's x steer (L-7GPZS5R3EZML2HV3) | W0 axes and signs |
| spring on the reduced mass; ring at 1.87 Hz and 0.69 (L-7G…) | W1 ring-down |
| spin clamp at an eighth of a turn per step (L-7G…) | W2 the clamp's negative control |
| doubled warm-start with steering off (L-7G…) | W2 constant drive with steering off, measured, against the steered wheels' 1.000 |
| zero-limit steering holds loaded rear wheels within 0.07 degrees (L-7G…) | W5.2 and W5.3 rear steering error, gated at 0.05 and 0.5 degrees |
| spin runs ahead of the road by about 9 % at 60 Hz and 1.5 % at 240 Hz (L-7G…) | W2.1 spin lead at both rates |
| `b3Joint_GetConstraintForce` is stale against the manifold load (L-7G…) | W1 at rest: the joint force against the manifold sum, both printed |
| manifold `totalNormalImpulse` overcounts about twice over a step (L-7G…) | W1 at rest: the total over the step against the weight, measured |
| a rolling wheel reads zero load on its last sub-step while grounded (L-7G…) | W2 coasting: the last sub-step's impulse against separation < 0, counted |
| joint-line error is the hub's distance off the joint line (L-7G…) | W6 stop run and W8: the hub's distance off the joint line, gated where Goose gates joint separation |
| a shape's friction change applies on the next step (L-7G…) | W7 switched ground |
| hold hertz 30 to 120 changes no landing; sink by step (L-FPJ7IBNPAAUNB2AN) | W8 matrix |
| ridge pull off the joint line by step (L-FP…) | W6 15 m/s ridge at both rates |
| 1 and 4 workers match bit for bit (L-FP…) | W9 determinism |
| one sub-step is stable but rides off at 30 and 15 Hz (L-FP…) | W9 cells with 1 sub-step at 1/30 and 1/15 s |
| an off-centre mass creeps round under full throttle, shrinking with the sub-step (L-FP…) | W2.1 drift with the centred control |
| wall and step with continuous collision on and off (L-FP…) | W11.1 and W11.3 |
| spinning sink at road speed by rate (L-FP…) | W2.5 |
| hull wheels lose speed; sphere's rolling resistance is clean drag (L-4PMAVJAW3V3UP36J) | W10 |
| a slide at the limit is a heavy brake: about -20 degrees side-slip, 8.4 of 12 m/s lost in 4.5 s (L-ZKHGBSKAS25GP6BY) | W5.3 side-slip measured, speed lost gated [4, 11] m/s |
| Ackermann against parallel steering by under 7 points (L-ZK…) | W5.2 parallel control, measured |
| within 1.2 % of the bicycle's curvature at 5 m/s with a half command (L-ZK…) | W5.2 curvature, gated within 8 % |
| corners at 0.64 of the bicycle's acceleration at 6.5 m/s (L-ZK…) | W7.1 before the patch, as a share of the bicycle's, gated [0.6, 1.1] |
| steering lock 0.5 rad on the centreline wheel makes the inner wheel 33.0 degrees (L-ZK…) | W5.1 inner steering target, measured, and the angle reached against it, gated |
| independent corners leave the lightest wheel little load on crossed ground (L-ZK…) | W6.3 paired gates |
| lateral acceleration from per-step velocity changes (L-ZK…) | W5.3 and W7 measure it that way |
| progressive understeer with load (L-ZK…: not established there) | not tested by W; left open |

### What becomes durable
The inventory above, the constructor's steps, the binding list and the settings' values are working detail of this slice. They live in code, content and tests, and are dropped with the unit. The harvest keeps reasons, evidence and path or symbol cues: why the surface is a fail-closed list, why one constructor, what each Box3D claim did on this line, and the test or file to look at (PILLARS: durable docs hold only the why).

### What W hands on
- **To S3:**
  - the world constructor, and the validated settings it reads;
  - the audited boundary;
  - the shared game-step entry.

  S3 owns the production world's lifetime, poses and interpolation, built on them.
- **To S4:**
  - the handbrake on the command;
  - the wheel seam;
  - the harness;
  - W0 to W12 written against the seam and the spec, so moving them onto the 4x4 swaps the fixture and recomputes the predictions, with the gates unchanged;
  - W2.4, if the owner places it there, as a mandatory gate;
  - the box car, deleted when S4 moves the scenarios.

  The 4x4's own checks are S4's: multipart filtering and wheel shape (D-LSGJGT7RDXZBPSIH).
- **To the milestone:** a five-dimension learning (toolchain, development friction, FFI, correctness, performance).

## Alternatives considered
- **Install friction mixing per world by convention** (B's state). Lost, because one forgotten call site gives the default mixing silently, and W3.4 would be the only thing to notice.
- **Derive the boundary's permission from what the binding declares, or import the package whole (Goose).** Lost, because any newly declared function would be admitted, the clock and file calls among them, which the PLAN's boundary does not allow.
- **Refuse foreign declarations in every tree but src/physics.** Lost, because it would refuse B's test helpers, which the simulation cannot reach anyway.
- **Replace a Goose measure with pomar's (W6.3 rolling estimate, W5.3 impulse share, flush patches, bisected W12 gate).** Lost, because parity fixes the Goose scenarios with their gates; pomar's measures run beside as evidence.
- **Keep the world settings as typed constants** in the tests' step entry (B's `SUB_STEPS`). Lost, because the game and the tests would hold two copies.
- **A C shim to keep Box3D out of the sim's symbol check.** Lost, because the binding is pure C3 by design (B), and the check can read the audited list instead.
- **A box car symmetric left to right.** Lost, because it can exercise neither W3.2's full pedal nor W2.1's centred control.
- **Start the scenarios on the 4x4 directly.** Lost, because the 4x4 is S4's. The PLAN has W start from the box car as its regression guard until S4.

## Owner questions
Each is a point where the Goose and pomar lines took different paths that W meets and that parity does not already settle, or one only the owner can place. None was decided by the design, and no option is a default (D-5JO7DWGY6YPT64RZ); the owner has since ruled all five, below. Each option states its cost. The sheet is c3-w-questions on the dert shelf (STATE's Next names it).

**Rulings (2026-12-16, the owner, each the option the design recommended; 3b is not the first listed):** 1a, 2a, 3b, 4a, 5a.
- 1a: the world settings (sub-steps, workers) live in content/tuning.json. Every "or the constants module under 1c" in this design is void, and the content loader refuses the invalid counts.
- 2a: the box car keeps Goose's tub and test-only fender probes.
- 3b: the squat and dive prediction uses the whole car's `M h / L`.
- 4a: W3.2's rear-margin prediction takes the wheel's spin-down torque off the pedal torque.
- 5a: S4 carries W2.4 with the 4x4's drivetrain, as a mandatory gate.

Settled elsewhere, so not asked:
- the binding's surface, by the PLAN's boundary (Approach);
- the measurement divergences, by parity ("Settled by parity").

**Ruled before PR 1**

1. **Where the world settings live.**
   - a. In content/tuning.json beside `step_hz` and gravity, with the fields darg sets: sub-steps and workers. Cost: the tuning document carries world, vehicle and input values together under one loader, and Box3D's other world defaults stay unlisted in content. Removing the stand-in's section later does not move them.
   - b. A world-settings document of its own, with the settings darg chooses (pomar's D-77ZYY7K3P3I5ZF57; pomar's lists gravity, sub-steps, workers, sleep, continuous, maximum linear speed, contact and joint softness). Cost: a second document and loader now, and gravity and the step rate move out of tuning.json, changing S1's loader and its tests.
   - c. Code constants (Goose), held to the same ranges by compile-time assertions with a negative build case, in place of the loader's refusal (see "They are validated"). Cost: values in code go against the content pillar, so this needs the owner's exception to that pillar and to the settings criterion's loader clause; changing a setting becomes a rebuild; the tests reach the game's figures through the constants module rather than through content.

**Ruled before PR 2 builds the shared fixture**

2. **Which historical collision geometry the box car's chassis keeps** (W6, W11; every later run is on this fixture). The mass distribution is the golden's either way, and neither tub is the 4x4's body.
   - a. Goose's W box-car tub (half extents 0.60, 0.30, 2.2, centred at (0, 0.62, -0.2)) and test-only fender probes. Cost: a surrogate that reaches over the tyres, whose spheres come within 0.743 - 0.375 = 0.368 m of the midline, by 0.232 m on each side. W6's filter check and W11's chassis-reach checks keep the shape the Goose W slice designed them for, but Goose's current figures come from the 4x4's body and are not one-to-one comparable.
   - b. Pomar's tub (half extents 0.30, 0.30, 2.2 at the same place) and a separate joint-filter fixture (W6.0). Cost: also a surrogate, sized to clear the tyres by 0.068 m (0.30 m against 0.368 m). W6's filter check moves to its own fixture, and W11's chassis reach is judged on a narrower body than the one Goose's checks were written for.

**Ruled before the scenario it touches**
3. **The squat and braking-dive prediction** (W2.1 squat, W3.1 dive). The gates keep their form, W2.1's steady pitch within 0.25 degrees of the squat and W3.1's dive pitch within 0.5 to 1.5 times the dive; the prediction they centre on is what moves.
   - a. The chassis's mass and centre height over the wheelbase (Goose's `squat`, which its W3.1 dive also uses). Cost: it leaves out the load the wheels' own mass moves.
   - b. The whole car's `M h / L` (pomar's D-SXW2OFVCDNC5KF5E). Cost: the predicted squat and dive differ from Goose's. With the heights standing on the ground (the 0.007 m lift added, see The box car), the transfer per unit of acceleration is `1687 x 0.6478 / 2.54 = 430.25 kg` against Goose's `1580.6 x 0.6662 / 2.54 = 414.54 kg`, 3.8 % more (computed from the golden's unrounded heights; the rounded ones shown give 414.57 kg).
4. **The road torque in W3.2's rear-margin prediction.** W3.3's rear-lock deceleration is the same formula on both lines and is not part of this. The gate stays "the lighter rear locks, the other three roll"; only the printed margin changes.
   - a. Pomar's form: the pedal torque less the wheel's spin-down torque, `I a / R`. Cost: the printed margin differs from Goose's. On the golden box car (worked under The box car) the pedal exceeds the lighter rear's 810.8 N m grip by 0.9 % rather than 4.8 %, still on the locking side.
   - b. Goose's form: the whole pedal torque against the grip torque. Cost: it overstates the torque the tyre must hold by the wheel's spin-down torque, 32.0 N m on this car with the fitted-box inertia, so the margin reads larger than the road sees.
5. **Who carries W2.4** (the 4x4's engine curve, gearbox and pulling away). Its gate stays mandatory either way; the question is only where it is met.
   - a. S4, with the 4x4's drivetrain. Cost: W leaves that gate uncarried until S4, and the box car's constant drive stands in.
   - b. W, with a drivetrain stand-in on the box car. Cost: W builds a drivetrain S4 replaces, and the gate is then judged on a car that is not the 4x4.

## Risks & open questions
- **The boundary** now admits a C library that reads the clock and can start threads internally. The refused list holds only while it covers every call that exposes them; a Box3D bump re-reads it.
- **The manifold load reading** may not hold at the game's 8 sub-steps, as it did at 60 Hz in 4, and a rolling wheel's last sub-step can read zero. W1 and W6.3 show it, with pomar's one-sub-step reference beside as evidence. A W6.3 gate failing for that reason goes to the owner with its run, not to a new measure.
- **The 2 mm patches** may be touched by a wheel off them, inside Box3D's slop. The occupancy count beside each window shows it, and a contaminated window failing its gate goes to the owner with its run.
- **Gates failing on the box car.** Some gates were set on the Goose 4x4 and may not hold on a box car, W3.2 with its thin lighter-rear margin among them (0.9 % to 4.8 % on the golden figures and the fitted-box inertia of the wheel). Such a failure goes to the owner with its run.
- **The tyre reader** depends on S2's timing and on how the tests reach the verified cache; that is coordinated with S2 before PR 2.
