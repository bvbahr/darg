# Plan

Start once S5a (U-YBIF2NZT4IYC7AO6) is on main: steps 1 and 2 move the reverse latch S5a puts in sim, and the pair gates subtract or disable S5a's drag. Coordinate with S5b (U-UDMA444MQHUP43DM): its reset, range and gearbox state land on the `Vehicle` seam that step 1 makes, whichever slice lands second. car.goose is never changed. Each step is one commit, or a few, with the suite green. The bounds, their sources and the measured values are in DESIGN.md, Gates.

`sim::Sim.car` is the field this slice replaces. `scenario::Scenario.car`, the test rig's own car, is a different thing and stays as it is.

## Steps
- [ ] **1. Extract the vehicle (behaviour unchanged).** `sim::Vehicle { car, start, chassis_pose, wheel_poses, reverse_latch }`, plus S5b's range state if it has landed. `Sim` holds `vehicles: Vehicle[..MAX_VEHICLES]` with exactly one, built where the car is built today, and `sim::player(s)` names it. Every caller of `s.car`, `s.start` and the poses (darg, view, overlay, render_check, the sim tests) goes through `sim::player(s)`. `step` keeps its single command.
  - *Done when:* the suite is green with no bound changed (S1), and a step-by-step comparison of a scripted 10 s drive gives identical poses before and after.
- [ ] **2. Several vehicles.** `create` takes the start indices, player first, and builds every vehicle before the course bodies. It refuses zero vehicles, more than `MAX_VEHICLES`, a start index out of range, a duplicate start, and two starts whose envelopes (`course.envelope` at each start's pose) overlap. `step(s, cmds: const command::Command[:])` aborts on a count mismatch. Each vehicle's controls come from its own command and its own reverse latch. S5b's range and gearbox checks run for every vehicle. A reset (any command with `reset`) puts every vehicle on its start, clears every vehicle's latch (and S5b's gearbox state) before that step's controls, puts every prop back, and settles every pose history. It keeps the course tick, so targets carry on along their paths.
  - *Done when:* new sim tests pass.
    - S2: each vehicle obeys only its own command. One vehicle is throttled and the other is idle; then the commands are swapped, and the motion follows them.
    - Latch: one vehicle reverses on the brake while the other brakes at speed, so each latch is held only by its own vehicle.
    - S3: a reset restores both vehicles, the props, the poses and the latches. It is run mid-script, mid-shift (if S5a's gearbox is there), as the first step of a multi-step frame (where it reaches only that step), and with different commands per vehicle. The tick and the targets' poses carry on.
    - `create` refuses each bad list above.
- [ ] **3. Body identity.** `sim::owner(s, body) -> Owner { kind: Vehicle | Element | Target | Prop, index, part }`. A vehicle's part is its chassis or wheel i. A paved region's body answers with its first member element (the element `course_world` names it after), the region's one canonical identity.
  - *Done when:* a test names every body of a two-vehicle world on the shipped course, the paved regions' shared bodies and the wheels included.
- [ ] **4. Vehicle contact.** A sim-level module, run on each vehicle after `car::create`.
  - It sets the chassis as a bullet.
  - It gives the detail boxes DETAIL, meeting WORLD, and the wheels WHEEL, meeting WORLD, HULL and WHEEL.
  - It adds the contact hull: 40 vertices from the chassis box corners, grown by 1.03 about its box centre (DESIGN, the shipped contact configuration), with density 0, `update_body_mass` false, and the chassis's own friction from tuning (`vehicle.chassis_friction`). Its category is HULL, meeting HULL and WHEEL.
  - It gives every course shape WORLD: elements, the paved regions' mesh (`course_world.goose:152`), targets and props. The tests' own grounds and obstacles get the same.
  - *Done when:* new tests pass.
    - The filter matrix: every category pair meets or not as DESIGN's table says, read back from the shapes.
    - Every chassis box corner lies inside the hull, to within 1 mm.
    - Mass, local centre and inertia are unchanged, bit for bit.
    - The chassis is a bullet.
    - The paved crossing (30 m/s across the arena) shows the same contact, end speed and grounded count with and without the module, and its step cost is reported with `harness::measure`.
    - The suite stays green (S1).
- [ ] **5. Prop gates.** `prop_contact_tests.goose`, with P1 to P7 on the 18 prop runs. The props, materials and friction come from the shipped course, and the runs are built by `sim::create`.
  - *Done when:* every gate passes, and the mean and p99 step cost in contact are reported.
- [ ] **6. Pair gates.** `vehicle_contact_tests.goose`, with engagement, C1 to C8 and the rollover record on the 15 pair scenarios. C4a computes each pulse's own contact-point closing speed; if a later pulse still exceeds its bound, stop and report it to the owner before any bound moves. Both vehicles come from step 2's list. S5a's drag is disabled in these worlds (tuning) or its impulse is subtracted in C2, whichever S5a's interface allows.
  - *Done when:* every gate passes. C7 follows the owner's answer to DESIGN's question 3, or the recommended answer until there is one.
- [ ] **7. Rival content and the looped script.**
  - `script::looped_command_at(s, frame)` wraps the frame modulo the script's length.
  - Tuning gains `rivals: [{ start, script }]`, checked at load: each start names a course start, none is the player's or another rival's, each script reads and has a length of at least one frame, and there are at most `MAX_VEHICLES − 1`. The shipped file lists none.
  - The start `s5c_yard_rival`, `content/scripts/yard_rival.json` and the override `content/yard.tuning.json`.
  - *Done when:* new tests pass.
    - The loop wraps.
    - Each bad rival entry is refused with its reason, and a script that cannot be read is refused.
    - An override's `rivals` replaces the base's.
    - Y1 passes.
- [ ] **8. Drive the rival.** `darg` keeps one step counter, reset-relative, shared by every rival. A rival's frame for step k since the reset is the largest f with `stepper::steps_by(f) ≤ k` at the rival script's own `frame_hz`, the convention `stepper::paced` uses. At 240/100 Hz, frame 0 covers 2 steps. The counter restarts on the step that carries the reset, so in a multi-step frame only the steps after it count from zero.
  - Each step passes the player's command and the rivals' to `sim::step`.
  - A scripted player run keeps ignoring F5 and the reset key.
  - *Done when:* new tests pass.
    - The step-to-frame mapping matches `stepper::paced` at 240/60, 240/100, 240/144 and 240/50.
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
Measured on this host, one run at a time (DESIGN, Cost). The prop file is 18 runs of 720 steps at about 1.2 ms, under 25 s with setup. The pair file is 15 scenarios of 2,160 steps at 0.8 to 3.05 ms, under 100 s. Y1 runs 4 loops (7,680 steps, 8.2 s), not 60 (115,200 steps, 121 s). Each new file reports its wall time through `harness::measure`. The budget the suite is held to is the measured time plus 50 %; past it, the file is split or its runs shortened, never its gates loosened.

## Children
None. The steps are this slice's tasks.

## Verification
- Props are pushed, at the game's step, with gated exchange, finiteness and no tunnelling: step 5 (P1 to P7).
- A second 4x4 runs on scripted input through the same command boundary, and the two are reset together: steps 1, 2, 7 and 8 (S2, S3, Y1 and the mapping test).
- Car-to-car head-on, side, rear and glancing impacts are gated for finiteness, momentum, penetration and recovery: step 6 (engagement, C1 to C8), with step 10 showing that the gates catch what they guard.
- The player drives among the props and the rival in the windowed build: steps 9 and 11.
