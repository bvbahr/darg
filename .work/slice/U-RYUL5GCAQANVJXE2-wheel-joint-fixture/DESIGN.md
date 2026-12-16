# Design

## Problem
The Goose line showed that Box3D wheel joints can carry a car through W0 to W12. This line has to show it again through C3's own binding (B), with the same gates, before S4's 4x4 depends on it. The Goose results do not carry over on their own: its findings came through goose_physics' wrapper and defaults, and this line binds Box3D directly. Each finding is a property of Box3D at f555ee42, so it is confirmed here through B, by a named test, rather than assumed.

Wave A also waits on three small pieces that W is the first to need:
- S3's world and S2's mass test wait on the physics import boundary;
- S3's world waits on the world settings and the friction rule;
- S4 waits on the handbrake.

They go first, in a PR of their own, so the others are not held behind the scenarios. Owner questions 1 and 2 below shape that PR and are ruled before it starts.

## Approach

### PR 1: the shared pieces (before any scenario)

**Physics import boundary: one audited surface, fail-closed.**
- **What it allows.** src/sim may import `darg::physics`, the binding, and nothing that reaches a device, a renderer, the filesystem, a clock or a thread (D-F3G7J4PTL2L7V7IN).
- **One list, read by both checks.** The Box3D functions darg may bind are one audited list (cue: a `physics` section of toolchain/sim-boundary.json). Permission comes from the list, never from what happens to be declared. The source check and the compiled check both read it (L-CYPAOLSEX5DWXX3O), so they cannot disagree, and a function newly declared in the binding is refused until it is read and listed.
  - `mise-tasks/boundary` (source):
    - `extern`/`@cname` stays refused everywhere except src/physics, and there it is allowed only for names on the list;
    - a listed name the binding no longer declares is refused too, so the list cannot go stale;
    - a module declared as `darg::physics` or below it, outside src/physics, is refused, so no file joins the binding from elsewhere;
    - src/physics is scanned against the same forbidden roots, and every S1 syntax refusal (builtins, aliases, `$embed`, `$$` compile-time reads, string-evaluated names, initializers and finalizers) still holds there apart from the listed externs.
  - `mise-tasks/sim-symbols` (compiled): compiles src/sim with src/physics. The undefined C symbols it accepts are libm, the allocator and exactly the listed Box3D functions; any other foreign name fails.
- **Refused by name, whatever the list says:**
  - the contact filter and pre-solve callback (D-PV3AU6XJN4FGTJT5);
  - the clock, threading and timing calls in base.h: `b3GetTicks`, `b3GetMilliseconds`, `b3GetMillisecondsAndReset`, `b3Yield`, `b3Sleep`;
  - the file and debug calls: `b3DynamicTree_Save`, `b3DynamicTree_Load`, `b3DumpHeightData`, `b3LoadHeightField`, the recording calls (`b3CreateRecording` to `b3LoadRecordingFromFile`), `b3World_GetProfile`, `b3World_GetCounters` and the `b3World_Dump*` calls.
- **The library's own reach, recorded rather than hidden.**
  - Clock: Box3D reads the clock internally for profiling.
  - Threads: it starts its own threads only when workerCount > 1 and no task callback is given.
  - Files: it does file I/O only in calls that stay refused.
  These sit inside the library, past what either check can see. The refused list is what keeps them from reaching the simulation, so a Box3D bump re-reads it (D-73CFM6YJXEGNM6FO).
- **Negative tests.**
  - Source cases in `mise-tasks/boundary-test`:
    - each forbidden root reached from src/sim directly, and through a module under src/physics;
    - an extern outside src/physics;
    - an unlisted name inside src/physics;
    - a listed name left undeclared;
    - a `darg::physics` module declared outside src/physics;
    - an S1 syntax refusal placed inside src/physics.
  - Compiled cases in `mise-tasks/sim-symbols-test`: a binding that compiles a call to an unlisted Box3D function, and one that compiles a call to a refused one (`b3GetTicks`), each failing on its symbol and not only on the import.
  - Positive case: src/sim importing the binding passes.
- **Build.** project.json moves src/physics into the shared sources, and the game links Box3D as the tests do.

**World settings and one world constructor.**
- **The settings are content.** The sub-step count and the worker count are values, so content holds them (PILLARS). The shipped tuning does not yet declare a worker count; PR 1 adds both. Where they live is owner question 1.
- **They are validated before the simulation sees them.** The content loader refuses a sub-step count below 1 and a worker count outside 1 to 32, Box3D's `B3_MAX_WORKERS`. Box3D would otherwise clamp them silently (physics_world.c's worker setup and its `b3MaxInt(1, subStepCount)`), and a run would differ from its settings without a sign. Refusal tests cover 0, a negative count and 33. The simulation receives the validated settings, as it receives tuning today, and reads no file.
- **One constructor** (cue: `darg::sim::world`, `world::create`). It:
  - fills the Box3D world definition from the validated settings;
  - installs `physics::product_friction` (D-G56RCNKVLOCELJNC).

  Installing the callback per world by convention, as B does now, silently falls back to Box3D's default rule at any call site that forgets.
- **It is the only route, and a check holds that.** `physics::create_world` and `physics::world_set_friction_callback` may be named only in src/sim/world.c3 and in the test files listed as binding tests. A negative test shows a call from another file failing the check. The listed binding tests keep their raw access, which they need:
  - B's friction tests: default mixing, installation after creation, and the thread-recording callback;
  - B's 400-box worker probe;
  - W3.4's default-mixing control, which resets the callback on a world the constructor made.
- **Testing the rule.** A test builds a world through the constructor and shows a 0.4 patch under a 0.775 tyre mixing to 0.31.
- **One shared step.** The game's step (rate and sub-steps from the shipped content) is reached through one shared entry. physics_step.c3's typed `SUB_STEPS` and `game_world_def()` are replaced by the constructor and that entry, so no test copies the game's numbers (D-WLIIH7NBQGAYV46D).
- **Test overrides.** A test that needs another rate, sub-step count, worker count, sleep or continuous setting copies the validated settings and overrides the field. It never fills a world definition itself.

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
- **Geometry.** The rest is a test fixture: one chassis body of boxes, four sphere tyres of the tyre's radius (D-LSGJGT7RDXZBPSIH), and joint frames rotated so frame A's x is chassis up and frame B's z is the axle (L-7GPZS5R3EZML2HV3). `collideConnected` stays false, with no group filters (D-L4XFPUD4MV7OZTA5). The tub's size and the fender probes are owner question 3.
- **The tyre's friction** is read from skelly's content, as D-G56RCNKVLOCELJNC requires: the mean of `wheel_205r16`'s lateral and longitudinal peaks, in the pinned vehicles.json that `mise run vehicle-sources` verifies. The figures are not copied into darg. S2 owns the vehicle reader. W coordinates with S2 before PR 2: it uses S2's reader if it has landed, and otherwise adds a minimal verified reader of that one item, which S2 then takes over. How the tests reach the cache while reading no file at run time is part of that coordination.
- **The spring's hertz** is converted from the body frequency through the joint's reduced mass. Every value is derived in code from cited figures, so a test fails if a figure drifts.

**The wheel seam** (build, apply, read), as on both lines:
- **build** creates the wheel body, shape and joint from the spec. Every wheel has steering enabled, and the unsteered ones are held at a zero limit. This removes Box3D's doubled warm-start of the spin impulse (wheel_joint.c).
- **apply** sets motor speed, torque and the steering target. It wakes the chassis whenever something changed, because the motor setters do not wake an island (joint.c).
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

**Bindings W adds.** Each joins the audited list, with a layout test as B's do. None is a filter or a callback.
- `b3Body_GetContactData` and the manifold types, for load and contact;
- `b3Joint_GetConstraintForce`, for the stale-force comparison.

### Scenarios W0 to W12

This inventory is the slice's working detail. Each line is a Goose test at d4e4fb3 carried onto the box car, with the gate and rate the Gate matrix in STATE.md fixes. "Gated" asserts; "measured" prints beside it. Pomar's inputs on the same Box3D revision enter only where the owner rules for them (Owner questions).

| W | Goose source | Carried here |
|---|---|---|
| W0 | wheel_axis_tests | joint axes and signs through B's frames: slide on A's x, spin on B's z, steer on A's x, positive command to the right |
| W1 | rest_tests | settle on the spring theory; loads summing to the weight; ring-down at 2 Hz and 0.7; sleep and wake; the slope held by the handbrake, and the free roll |
| W2 | drive_tests | torque to force; the spin clamp and `allowFastRotation`; squat; traction limit at `mu g`; W2.1 drift at the game's step, the 60 Hz run and the centred control measured; W2.1 spin lead gated at both rates (60 Hz 0.15, the game's step 0.03); W2.5 road-speed drop gated at the game's step (0.01 m), 60 Hz measured |
| W2.4 | drive_tests | the engine's curve, gearbox and pulling away: the 4x4's drivetrain, which the box car does not have; owner question 7 |
| W3 | brake_tests | W3.1 locked stop and dive; W3.2 the lag at 0.8 of the pedal at both rates and the full pedal at both rates; W3.3 handbrake; W3.4 patch under the product rule, the default-mixing control measured |
| W4 | (folded into W2 and W3) | the evidence for the friction rule |
| W5 | steering_tests | standstill steer; kinematic corner against the bicycle model; limit cornering |
| W6 | bump_tests | ridge travel; the joint filter against the tub and probes; the stop run; crossed ground |
| W7 | grip_tests | the 0.35 patch mid-corner and the switched ground, both gated at 0.35 |
| W8 | landing_tests | drops of 0.1, 0.5 and 2.0 m across hold hertz 30/60/120 and sub-steps 2/4/8; no energy gained |
| W9 | stability_tests | the drive over steps 1/15 to 1/240 by sub-steps 1/4/8; the 1 ms cell with 1 sub-step; rest at 1 ms; signed zeros told apart; the repeat and the 1-against-4-workers comparison |
| W10 | wheel_shape_tests | sphere against hulls; the tyre's rolling resistance as drag |
| W11 | obstacle_tests | 0.05 m wall, 0.02 m strip, 0.25 m step, continuous collision on and off |
| W12 | tilt_tests | tilt table against `t / 2h` |

**Rates.**
- The game steps at 240 Hz in 8 sub-steps (D-WLIIH7NBQGAYV46D). "The game's step" in a gate means the rate and sub-steps read from the shipped content through the one entry.
- "60 Hz" means 1/60 s with 4 sub-steps, the Goose scenario default.
- A gate the matrix does not place runs where the Goose scenario runs it.
- The eight sub-steps are content, so the tests reach them through the constructor and never hold their own copy. A change to the shipped rate then moves every game's-step gate with it.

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
  - W3.3 the rear-lock deceleration under the load transfer;
  - W3.4 the patch under the product, `0.775 x 0.4`, and its deceleration; and the default-mixing control's prediction, the geometric mean `sqrt(0.775 x 0.4) g`, printed beside the control's measured figure;
  - W5.3 the limit lateral acceleration;
  - W7 the patch's `0.775 x 0.35` limit;
  - W12 the slab's friction, chosen so the product still cannot slide.
- W3.2's lag at 0.8 of the pedal stays its own assertion, as Goose has it (0.2 at 60 Hz, 0.1 at the game's step). It does not depend on which load-transfer theory the owner picks.
- Predictions that do not depend on the tyre are not recomputed: spring, ring-down, torque to force, kinematic curvature, drops and tilt angle.

**Goose learnings, each claim tied to a named test.** A claim counts as confirmed only when its test passes on this line. One this line contradicts becomes a learning of its own, with the test.

| Claim (learning) | Test that confirms or contradicts it |
|---|---|
| axes: A's x slide, B's z spin, A's x steer (L-7GPZS5R3EZML2HV3) | W0 axes and signs |
| spring on the reduced mass; ring at 1.87 Hz and 0.69 (L-7G…) | W1 ring-down |
| spin clamp at a quarter turn per step (L-7G…) | W2 the clamp's negative control |
| doubled warm-start with steering off (L-7G…) | W2 constant drive with steering off, measured, against the steered wheels' 1.000 |
| `b3Joint_GetConstraintForce` is stale against the manifold load (L-7G…) | W1 at rest: the joint force against the manifold sum, both printed |
| manifold `totalNormalImpulse` overcounts about twice over a step (L-7G…) | W1 at rest: the total over the step against the weight, measured |
| a rolling wheel reads zero load on its last sub-step while grounded (L-7G…) | W2 coasting: the last sub-step's impulse against separation < 0, counted |
| joint-line error is the hub's distance off the joint line (L-7G…) | W6 stop run and W8: the hub's distance off the joint line, gated where Goose gates joint separation |
| a shape's friction change applies on the next step (L-7G…) | W7 switched ground |
| hold hertz 30 to 120 changes no landing; sink by step (L-FPJ7IBNPAAUNB2AN) | W8 matrix |
| ridge pull off the joint line by step (L-FP…) | W6 15 m/s ridge at both rates |
| 1 and 4 workers match bit for bit (L-FP…) | W9 determinism |
| wall and step with continuous collision on and off (L-FP…) | W11.1 and W11.3 |
| spinning sink at road speed by rate (L-FP…) | W2.5 |
| hull wheels lose speed; sphere's rolling resistance is clean drag (L-4PMAVJAW3V3UP36J) | W10 |
| a slide at the limit is a heavy brake (L-ZKHGBSKAS25GP6BY) | W5.3 |
| Ackermann against parallel steering by under 7 points (L-ZK…) | W5.2 parallel control, measured |
| independent corners leave the lightest wheel little load on crossed ground (L-ZK…) | W6.3 |
| lateral acceleration from per-step velocity changes (L-ZK…) | W5.3 and W7, per owner question 4b |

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
  - W2.4 if the owner places it there;
  - the box car, deleted when S4 moves the scenarios.

  The 4x4's own checks are S4's: multipart filtering and wheel shape (D-LSGJGT7RDXZBPSIH).
- **To the milestone:** a five-dimension learning (toolchain, development friction, FFI, correctness, performance).

## Alternatives considered
- **Install friction mixing per world by convention** (B's state). Lost, because one forgotten call site gives the default mixing silently, and W3.4 would be the only thing to notice.
- **Derive the boundary's permission from what the binding declares.** Lost, because any newly declared function would be admitted, the clock and file calls among them.
- **Keep the world settings as typed constants** in the tests' step entry (B's `SUB_STEPS`). Lost, because the game and the tests would hold two copies.
- **A C shim to keep Box3D out of the sim's symbol check.** Lost, because the binding is pure C3 by design (B), and the check can read the audited list instead.
- **A box car symmetric left to right.** Lost, because it can exercise neither W3.2's full pedal nor W2.1's centred control.
- **Start the scenarios on the 4x4 directly.** Lost, because the 4x4 is S4's. The PLAN has W start from the box car as its regression guard until S4.

## Owner questions
Each is a point where the Goose and pomar lines took different paths that W meets, or one only the owner can place. None is decided here, and no option is a default (D-5JO7DWGY6YPT64RZ). Each option states its cost. The sheet is c3-w-questions on the dert shelf (STATE's Next names it).

**Ruled before PR 1**

1. **Where the world settings live.**
   - a. In content/tuning.json beside `step_hz`, with only the fields darg sets: sub-steps and workers. Cost: when the stand-in's tuning is removed, the settings have to move out of that document; Box3D's other world defaults stay unlisted in content.
   - b. A content document of their own with every world field (pomar's D-77ZYY7K3P3I5ZF57). Cost: a second loader and document now, and fields that merely repeat Box3D's defaults have to be kept in step with a Box3D bump.
   - c. Code constants (Goose). Cost: values in code go against the content pillar, so this needs the owner's exception to that pillar; the tests would also need another way to reach the game's figures than through content.
2. **The binding's surface.**
   - a. One audited, fail-closed list of the Box3D functions the binding may declare, which src/sim may reach whole. This is pomar's shape: its list is the binding's declarations (pomar's D-SZCMDY3TVLSO7VHX). Cost: each new call S3 or S4 needs is one reviewed list entry.
   - b. That list, plus a narrower list of what src/sim may call, with the rest test-only. Cost: a second list to keep, and a third check rule; it keeps test-only reads such as `b3Joint_GetConstraintForce` out of the game.
   - c. Goose's shape: the package imported whole, held only by the forbidden roots. Cost: it fails open. A newly declared function, the clock and file calls among them, is admitted unseen, which this design's boundary criterion does not allow.

**Ruled before the scenario it touches**

3. **The box car's geometry beyond the golden mass distribution** (W6, W11).
   - a. Goose's tub (half-width 0.60) and test-only fender probes. Cost: the tub is wider than the golden car's body, but W6's filter checks and W11's chassis reach run as Goose states them, so they compare directly with Goose's figures.
   - b. Pomar's tub (half-width 0.30) and a separate fixture for the joint filter (W6.0). Cost: closer to the 4x4's body, but W6 and W11 then measure a different geometry from Goose's, so a difference cannot be told from the car's.
4. **How quantities are measured.** Each sub-question takes one method as the gate. The other can still run beside it as measured.
   - a. Load (W1.1, W6.3).
     - Manifold normal impulse over the sub-step (Goose). Cost: per-wheel loads, but the last sub-step reads zero on a rolling wheel, so a rolling figure can be invalid.
     - The whole car's momentum, with a suspension estimate per wheel (pomar's D-VYULNJ4BUTLR2Q4U). Cost: valid on a rolling car, but per-wheel load becomes an estimate and per-wheel friction is unavailable.
     - Either way, pomar's one-sub-step braking reference can run beside as a diagnostic. It is not a replacement rate.
   - b. Lateral acceleration (W5.3, W7).
     - Successive velocities (Goose). Cost: noisy step to step and needs a window, but needs no contact data.
     - Whole-car momentum against normal impulses (pomar). Cost: ties the figure to contact data and to 4a's choice.
   - c. Patch isolation (W3.4, W7).
     - A patch raised 2 mm, windows set by position (Goose). Cost: 2 mm is inside Box3D's 5 mm slop and 20 mm speculative distance, so a wheel off the patch can touch it and contaminate the window.
     - Flush butt-joined slabs, windows from contact occupancy (pomar). Cost: the seam between slabs can itself disturb a wheel, and windows depend on reading contacts.
   - d. W12 tilt.
     - 5 degree steps, the first angle that tips (Goose). Cost: the result is only known to 5 degrees.
     - Bisection (pomar). Cost: more runs per answer, and the result is not stepped as Goose's is.
5. **Load transfer theory.** It moves predictions, never thresholds, and these are two separate choices.
   - a. Squat and W3.1's dive.
     - The chassis's mass and centre height over the wheelbase (Goose's squat). Cost: it leaves out the wheels' share.
     - The whole car's `M h / L` (pomar's D-SXW2OFVCDNC5KF5E). Cost: it differs from Goose's prediction, so the two lines' squat and dive figures do not compare directly.
   - b. W3.2's rear grip torque and W3.3's rear-lock deceleration. Goose already uses whole-car quantities here.
     - Goose's form. Cost: it overstates the road torque the rear tyre must hold by the wheel's own spin-down torque, on a lock margin of only a few percent.
     - Pomar's form, which subtracts the wheel's rotational inertia from the road torque. Cost: the prediction differs from Goose's, and the lighter-rear margin it reports differs with it.
6. **W6.3 slab heights.**
   - a. Goose's 0.08 and 0.15 m. Cost: 0.15 m is past the spring's sag, so the 10 % floor is a known finding, not a pass.
   - b. Pomar's 0.06 m. Cost: comparable with pomar but not with Goose, and it no longer probes past the sag.
7. **Who carries W2.4** (the 4x4's engine curve, gearbox and pulling away).
   - a. S4, with the 4x4's drivetrain. Cost: W leaves that gate uncarried until S4, and the box car's constant drive stands in.
   - b. W, with a drivetrain stand-in on the box car. Cost: W builds a drivetrain S4 replaces, and the gate is then judged on a car that is not the 4x4.

## Risks & open questions
- B is not merged yet. PR 1 starts from it.
- **The boundary** now admits a C library that reads the clock and can start threads internally. The refused list holds only while it covers every call that exposes them; a Box3D bump re-reads it.
- **The manifold load reading** may not hold at the game's 8 sub-steps, as it did at 60 Hz in 4. W1 shows it, and that is why question 4a matters.
- **Gates failing on the box car.** Some gates were set on the Goose 4x4 and may not hold on a box car, W3.2 with its thin lighter-rear margin among them. Such a failure goes to the owner with its run.
- **The tyre reader** depends on S2's timing and on how the tests reach the verified cache; that is coordinated with S2 before PR 2.
