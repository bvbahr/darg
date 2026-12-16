# Plan

Step 0 can start at once. The rest starts once S5a (U-YBIF2NZT4IYC7AO6) is on main and step 0's pin bump has merged: steps 1 and 2 move the reverse latch S5a puts in sim, and the prop and pair gates subtract or disable S5a's drag. Coordinate with S5b (U-UDMA444MQHUP43DM): its gearbox and range state stay in each car, and its per-step checks and range edge run per vehicle through the seam step 2 makes, whichever slice lands second. car.goose is never changed. Each step is one commit, or a few, with the suite green. The bounds, their sources and the measured values are in DESIGN.md, Gates.

`sim::Sim.car` is the field this slice replaces. `scenario::Scenario.car`, the test rig's own car, is a different thing and stays as it is.

## Steps
- [ ] **0. The Box3D fix (a change of its own, before any S5c code).** In goose_physics, `b3CollideHulls`'s two cached face-axis branches also require the deepest vertex along the cached normal, which they already compute, to lie no more than the linear slop below the clipped points; otherwise they fall through to the full search (DESIGN, A Box3D fix comes first). A Box3D test there: two boxes rotated so a corner sinks under a cached face while the clipped points stay level, reported at the corner's depth. Then darg's goose_physics pin moves to that commit's full hash, alone, with the suite green (D-23IZ7YJAH4XQ4H5O), and `mise run pins` accepts it.
  - *Done when:* the goose_physics test fails before the change and passes after; darg's pin bump is its own merged change with the suite green and no bound moved.
- [ ] **1. Extract the vehicle (behaviour unchanged).** `sim::Vehicle { car, start, chassis_pose, wheel_poses, reverse_latch }`. The gearbox and range stay in `car::Car`. `Sim` holds `vehicles: Vehicle[..MAX_VEHICLES]` with exactly one, built where the car is built today, and `sim::player(s)` names it. Every caller of `s.car`, `s.start` and the poses (darg, view, overlay, render_check, the sim tests) goes through `sim::player(s)`. `step` keeps its single command.
  - *Done when:* the suite is green with no bound changed (S1), and a step-by-step comparison of a scripted 10 s drive gives identical poses before and after.
- [ ] **2. Several vehicles.** `create` takes the start indices, player first, and builds every vehicle before the course bodies. It refuses zero vehicles, more than `MAX_VEHICLES`, a start index out of range, a duplicate start, and two starts whose envelopes (`course.envelope` at each start's pose) overlap. `step(s, cmds: const command::Command[:])` aborts on a count mismatch. Each vehicle's controls come from its own command, its own reverse latch and its own car's speed. S5b's per-step checks (the airborne inhibit, the range request) run per car, on that car's own state. A reset (any command with `reset`) runs before that step's controls: it puts every vehicle on its start with its gearbox in 1st, no shift, inhibits cleared and range high, clears every latch, puts every prop back, and settles every pose history. It keeps the course tick, so targets carry on along their paths.
  - *Done when:* new sim tests pass.
    - S2: each vehicle obeys only its own command. One vehicle is throttled and the other is idle; then the commands are swapped, and the motion follows them.
    - Latch: one vehicle reverses on the brake while the other brakes at speed, so each latch is held only by its own vehicle.
    - Reset into reverse: with the brake held on the reset step, each vehicle re-enters reverse from rest in that step, as S5a's single-car test has it.
    - Air: one car held airborne mid-shift keeps its shift countdown frozen, while the other, grounded, finishes its shift.
    - Inhibits: setting one car's explicit inhibit leaves the other's untouched, and landing one car clears only its airborne reason, never its explicit one.
    - Range: one car crawling accepts a range request while the other, faster than 0.995 m/s, refuses it and publishes the refusal; a reset returns both to high range and clears the refusal indication.
    - S3: a reset restores both vehicles, the props, the poses and the latches. It is run mid-script, mid-shift, as the first step of a multi-step frame (where it reaches only that step), and with different commands per vehicle. The tick and the targets' poses carry on.
    - `create` refuses each bad list above.
- [ ] **3. Body identity.** `sim::owner(s, body) -> Owner { kind: Vehicle | Element | Target | Prop, index, part }`. A vehicle's part is its chassis or wheel i. A paved region's body answers with its first member element (the element `course_world` names it after), the region's one canonical identity.
  - *Done when:* a test names every body of a two-vehicle world on the shipped course, the paved regions' shared bodies and the wheels included.
- [ ] **4. Vehicle contact.** A sim-level module, run on each vehicle after `car::create`.
  - It sets the chassis as a bullet.
  - It gives the detail boxes DETAIL and the wheels WHEEL, both meeting only WORLD.
  - It adds the contact hull: 40 vertices from the chassis box corners, grown by 1.03 about its box centre (DESIGN, the shipped contact configuration), with density 0, `update_body_mass` false, and the chassis's own friction from tuning (`vehicle.chassis_friction`). Its category is HULL, meeting only HULL.
  - It gives every course shape WORLD: elements, the paved regions' mesh (`course_world.goose:152`), targets and props. The tests' own grounds and obstacles get the same.
  - *Done when:* new tests pass.
    - The filter matrix: every category pair meets or not as DESIGN's table says, read back from the shapes.
    - Every chassis box corner lies inside the hull, to within 1 mm.
    - Mass, local centre and inertia are unchanged, bit for bit.
    - The chassis is a bullet.
    - The paved crossing (30 m/s across the arena) shows the same contact, end speed and grounded count with and without the module, and its step cost is reported with `harness::measure`.
    - The suite stays green (S1).
- [ ] **5. Prop gates.** `prop_contact_tests.goose`, with P1 to P7 on the 18 prop runs. The props, materials and friction come from the shipped course, and the runs are built by `sim::create`. P2a is the face-flip detector on full-size boxes with the 0.05 mm mid-plane clamp; P2b tests chassis box corners against the prop's shape geometrically on every step; P3 uses the larger restitution of the pair and the first step's manifold normal, plus Box3D's contact speed; P5's μ is read from the materials active in the run, and its fixture counts (non-static contacts, tilted ground contacts) must be 0. S5a's drag is disabled in these worlds or its impulse subtracted in P5, as in C2.
  - *Done when:* every gate passes; P2a's detector passes its 12-case fixture (DESIGN, P2a), the 4 mm plates and the edge-on-edge bar included, before it is trusted on the runs; and the step cost in contact is reported.
- [ ] **6. Pair gates.** `vehicle_contact_tests.goose`, with engagement, C1 to C8 and the rollover record on the 19 pair scenarios. C4 is checked on every step of every pulse against V · Δt + slop, V fixed from both chassis's linear and angular velocities at the pulse's first step (DESIGN, C4). C5 holds the 30 mm peak and the 5 mm settled bound. Both vehicles come from step 2's list. S5a's drag is disabled in these worlds (tuning) or its impulse is subtracted in C2, whichever S5a's interface allows.
  - *Done when:* every gate passes. If a C4 or C5 bound fails, stop and report it to the owner before any bound moves. C7 follows the owner's answer to DESIGN's question 3, or the recommended answer until there is one. The cost cases in DESIGN, Cost, are timed around the rival's `car::apply` and `sim::step`, whole run and contact steps apart, three times each on an idle host, and meet its acceptance (worst 1 s mean ≤ 4.17 ms, no 60 Hz frame over 16.67 ms); otherwise stop and report the numbers to the owner.
- [ ] **7. Rival content and the looped script.**
  - `script::looped_command_at(s, frame)` wraps the frame modulo the script's length.
  - Tuning gains `rivals: [{ start, script }]`, checked at load: each start names a course start, none is the player's or another rival's, each script reads and has a length of at least one frame, and there are at most `MAX_VEHICLES − 1`. The shipped file lists none.
  - The start `s5c_yard_rival`, `content/scripts/yard_rival.json` and the override `content/yard.tuning.json`.
  - *Done when:* new tests pass.
    - The loop wraps.
    - Each bad rival entry is refused with its reason, and a script that cannot be read is refused.
    - An override's `rivals` replaces the base's.
    - Y1 passes, run from both authored starts (the player on `s5c_yard`, the rival on `s5c_yard_rival`) under S5a's merged drivetrain. If it fails there, the script is re-authored and its measurements redone before step 8.
- [ ] **8. Drive the rival.** `darg` keeps one step counter, reset-relative, shared by every rival. A rival's frame for step k since the reset is the largest f with `stepper::steps_by(f) ≤ k` at the rival script's own `frame_hz`, the convention `stepper::paced` uses. At 240/100 Hz, frame 0 covers 2 steps. The counter restarts on the step that carries the reset, so in a multi-step frame only the steps after it count from zero.
  - The step that carries the reset is step 0, and each rival gets its frame-0 command on it.
  - Per rival, the range request is an edge through S5b's helper: raised when the script turns it on, carried over frames that run no step, spent on the first step that delivers it, cleared by a reset.
  - Each step passes the player's command and the rivals' to `sim::step`.
  - A scripted player run keeps ignoring F5 and the reset key.
  - *Done when:* new tests pass.
    - The step-to-frame mapping matches `stepper::paced` at 240/60, 240/100, 240/144 and 240/50.
    - The commands handed to `sim::step` for a rival after a reset are, step for step, the sequence after a fresh start, at 240/60 and 240/100, with the reset in a one-step and in a multi-step frame.
    - A script segment holding `change_range` for 2 s requests it once, whether its frames run zero, one or several steps.
    - A two-vehicle scripted run of N steps gives the same poses twice.
    - A valid F5 reload rebuilds the world with its rivals.
    - A refused reload (a bad rival) keeps the running world and shows the refusal.
    - F5 and reset do nothing during a scripted player run.
    - A reset mid-loop restarts the rival's script: its pose N steps after the reset equals its pose N steps after a fresh start.
- [ ] **9. View, overlay, camera.** The library is uploaded once, with parts per vehicle. The rival is tinted, or not, per the owner's answer to question 2. The follow camera stays on the player. The overlay gains one line per rival with its speed and distance.
  - *Done when:* render_check passes; tests assert the overlay's rival lines (speed and distance from the sim) and that the camera follows the player with zero, one and three rivals; and a screenshot of the yard override with the rival in view is on a dert sheet for the owner.
- [ ] **10. Mutations.** Each mutation in DESIGN's Mutations table is applied once, temporarily, against the finished gates.
  - *Done when:* each is killed by the gate the table names, and that gate is recorded in Evidence. A mutation that survives means a gate is missing: add the gate rather than drop the mutation.
- [ ] **11. Owner's look.** The windowed build with `--tuning-override content/yard.tuning.json`, the player driving among the props and the rival.
  - *Done when:* the owner's verdict, and their answer to DESIGN's question 3, are in Evidence.

## Wall time
Measured on this host, one run at a time (DESIGN, Cost). The prop file is 18 runs of 720 steps at 1.0 to 1.8 ms, under 45 s with setup and the P2a fixture. The pair file is 19 scenarios of 2,160 steps at 0.8 to 2.2 ms mean, under 100 s. Y1 runs 4 loops from each of 2 starts (2 × 7,680 steps, 6.6 to 10.4 s each under load), not 60 (115,200 steps). Each new file reports its wall time through `harness::measure`. The budget the suite is held to is the measured time plus 50 %; past it, the file is split or its runs shortened, never its gates loosened.

## Children
None. The steps are this slice's tasks.

## Verification
- Props are pushed, at the game's step, with gated exchange, finiteness and no tunnelling: step 5 (P1 to P7).
- A second 4x4 runs on scripted input through the same command boundary, and the two are reset together: steps 1, 2, 7 and 8 (S2, S3, Y1 and the mapping test).
- Car-to-car head-on, side, rear and glancing impacts are gated for finiteness, momentum, penetration and recovery: step 6 (engagement, C1 to C8), with step 10 showing that the gates catch what they guard.
- The player drives among the props and the rival in the windowed build: steps 9 and 11.
