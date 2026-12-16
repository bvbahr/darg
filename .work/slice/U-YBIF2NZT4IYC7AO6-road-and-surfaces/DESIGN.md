# Design

Revised after replacing the rejected load-split assist with a per-axle differential (open default, locked mode; unit U-YBIF2NZT4IYC7AO6), following astra's fifth review of the earlier design. Skelly means commit 2fef84e1. Paths cite where a claim is checked. Everything runs at the game's step (240 Hz × 8 sub-steps, `scenario::the_games()`) with planar speed.

The numbers have three sources, and each is marked where it matters:
- **test**: asserted by `src/tests/baseline_tests.goose`, rerun at this revision;
- **probe**: measured by the removed probes of 4958aa5 or ff4720e and retained in STATE's Evidence, not re-measured;
- **predicted**: worked from a model, not yet measured. The gates measure these.

## Problem
The owner's first drive said four things:
- the car coasts too freely;
- it understeers on every surface;
- the engine power and gearing are off;
- it reaches 80 km/h in 1st.

They also asked how to stop the car drifting because of its off-centre centre of mass.

- **Coasting.** The car loses 0.143 m/s² at 100 km/h (test), which is rolling resistance alone. `vehicle_tuning` holds skelly's drag coefficient and air density, but nothing applies them. Skelly applies drag and engine braking (`driveline.ts`, `raycastModel.ts:634–641`, `vehicleDriveline.ts:731`); darg applies neither.
- **Gears.**
  - `car::best_gear` picks, every step, the gear with the most torque at the mean spin of the driven wheels. It does this off throttle too.
  - When the brakes slow the wheels, the spin drops and so does the gear. In a full-pedal stop from 100 km/h on dry, 1st shows at 87.9 km/h, 0.64 s in, while the slowest wheel's tread still turns at 0.48 of road speed: before any wheel locks (test). Under the handbrake 1st shows at 98.8 km/h (test); on wet at 97.4 km/h (probe).
  - At full throttle with nothing in the way, 1st ends at 72 km/h, as the gearing gives (probe).
  - These runs reproduce a way to see 1st near 80 km/h. Whether it is what the owner saw is not known; that is question 2.
  - Off throttle the box also takes 2nd at 100 km/h (probe).
- **Power.** The torque curve, ratios and final drive are the typed vehicle's, skelly's values (`src/tests/fixtures/classic_4x4_golden.json`). With them the car peaks near 163 kW, 96 W/kg on 1687 kg, and runs 0–100 km/h in 6.39 s (probe).
- **Understeer.**
  - **Half the lock at 72 km/h asks for far more steer than grip allows.** That is what a held key reaches there, through the shipped bindings, and it asks for a 9.3 m radius. The car does 60.3 m given the half lock directly, 61.0 m through the held right key (test), about the 62 m its 0.655 g allows. The front wheels scrub at 14.7° of slip angle (test) and the rear at 1.7° (probe).
  - **No steering can turn the car tighter than its grip.** Peak lateral acceleration is 0.92–0.98 of μ·g on every surface tried, where μ = 0.775 × the ground's friction (probe).
  - **Below the limit the balance is near neutral.** U is under 0.1° to 0.34 g at 72 km/h. The tyre's slip is 0.05° at 0.08 g, an order-of-magnitude cornering stiffness of 100·Fz per rad against the 4.17·Fz per rad of skelly's lateral law; one sample, not a measured derivative (probe).
  - **The car does understeer at the limit.** A constant steer for 30 m holds 30 m up to 0.4 g and opens to 39.9 m by 0.6 g; the front axle then slips far more than the rear (probe).
  - **Moving the centre of mass barely moves the limit**, 0.639 to 0.661 g (probe). Coulomb friction is linear in normal load, so load transfer alone does not change an axle's share of grip. It still matters once braking, drive and steering share a tyre's friction.
- **Drift.**
  - **The production drivetrain at full throttle for 9 s from rest** ends at a heading of −0.97° and x −2.23 m, to the right (test; negative x is right, as `drive_tests.goose:129–130` measures).
  - **At throttle 0.3, from its own rest start, it ends at −0.04°** (test). So the drift builds while the tyres spin: the wheels read 53 km/h with the car at 34 km/h at 2 s (probe).
  - **On ground 1.0 the wheelspin differs side to side**: the left wheels read 50.6 km/h and the right 42.3 at 2 s (probe). Equal commanded torques do not give equal ground forces.
  - **D-DU42U7DAXOV6LMZ7 and the backlog item quote 0.22° and 0.21 m.** That figure is W2.1's `scenario::constant_drive` (`scenario.goose:113–122`): 490 N·m at every wheel, no gears, no wheelspin. It measures −0.22° (test). The two figures measure different drives, and both are true.
  - **With the centre of mass centred, the drift is +0.013°** (probe).
- **Braking.** Skelly's 900/850 N·m per wheel spins the car. In a full-pedal stop from 100 km/h on dry (test):
  - the rear-left wheel locks first, at 0.85 s, with the car turned 2.4°;
  - the car then turns; the first front wheel locks at 1.98 s, with the car turned 37°, and the other two wheels after 79°;
  - it rests after 4.83 s and 67.6 m of path, 8.1 m off its line, turned 165°.

  With the centre of mass on the midline it still spins, 155° (test), so the off-centre centre is not needed for the spin. The order of the locks is the evidence that the rear locking first starts it.

  On wet and loose, every balance tried locks all four wheels at full pedal, and the car slides straight (probe).

## Approach
The rule (D-IY3CWO2YAVLHSFOH, PILLARS.md) decides where each value lives:
- upstream values come from the typed vehicle (`src/vehicle.goose`) through the rig;
- stand-ins for skelly code constants live in `vehicle_tuning`, each citing the pin;
- darg's own choices go in validated `tuning.json`, which takes partial overrides (`src/tuning.goose:58–66`).

F5 rebuilds the drive from the tuning (`src/darg.goose:111–181`), so every new tuning key takes effect on reload.

**Mechanisms and defaults are separate.** Every darg mechanism below (per-axle differential, brake override, steering aid, shift interruption) is built and gated in both of its settings. The differential ships in `open` mode (realistic default; no owner question). For the remaining darg mechanisms, the owner's answers only pick which setting ships (PLAN step 9). The gates use one **reference configuration** whatever the owner picks:
- brake scale 1.111/0.706 (1000/600 N·m);
- open per-axle differential (`vehicle.differential = "open"`);
- shift interruption off; G2 (b) and G3 run it on as well;
- the aid on the keys with a 3° window. Only G8 goes through the input side; every other gate steps `car::Controls` directly, so the aid is not part of its configuration.

The parity setting of each mechanism keeps its own regression test. PLAN orders the mechanisms so that each gate first runs once its configuration exists; where a gate runs earlier with part of it, PLAN names the provisional setting and the step that reruns it in full.

1. **Air drag, as skelly applies it.**
   - Force −½ρ·Cd·A·|v|·v at the centre of mass, against the full 3D velocity, in the air too (`raycastModel.ts:636–639`).
   - Cd and ρ are `vehicle_tuning`'s stand-ins.
   - A is the span of every fitting's collision boxes, across × up, from the typed vehicle as skelly derives it (`driveline.ts:37–41`, `carModel.ts:243`). For the 4x4 it is 3.91 m² (probe), which predicts 815 N at 100 km/h.
2. **Engine braking, as skelly applies it** (`vehicleDriveline.ts:731`).
   - braking = −sign(output)·(1−throttle)·brakingNm·rev·ratio.
   - rev = (revs−idle)/(redline−idle), with the revs clamped between idle and redline. It opposes the shaft's rotation, in reverse too.
   - brakingNm (70) comes from the typed vehicle's engine (`vehicle.goose:361–363`) through the rig. It is not copied into tuning.
3. **The automatic gearbox, as skelly's automatic** (`vehicleDriveline.ts:668–697`, `792–836`), with two darg additions.
   - **Pull compared.** pullIn(g) is the net torque on the wheels in gear g at the grounded wheels' output speed. It counts the throttle's drive at max(revs, launch revs), where launch revs are peak-torque revs, plus engine braking. It passes the redline limiter's share, the share of drive that keeps the engine at or under its redline at the end of the step, and it is never below zero.
   - **Rule under throttle.** Move up if pullIn(g+1) > (1 + margin)·pullIn(g), else down if pullIn(g−1) > (1 + margin)·pullIn(g).
   - **The margin.** A vehicle typed `Shift.Automatic { margin }` keeps its own margin (`vehicle.goose:82,388–396`). A vehicle typed `Shift.Manual`, as the classic 4x4 is, has none; for it alone the margin falls back to skelly's bench stand-in BENCH_SHIFT_MARGIN 0.05 (`spikeWorld.ts:69–80`), from `vehicle_tuning`.
   - **Rule off throttle.** Hold the gear; move up past the redline and down below idle.
   - **The interface S5b builds on.** The gearbox is its own state in the car:
     - the held gear;
     - the shift state, either idle or shifting with the time left;
     - an inhibit flag that, while set, holds the gear and refuses any shift, the over-rev guard's included.

     The car exposes reading all three and setting the inhibit. Nothing in S5a sets it except its own tests. A reset puts the gearbox in 1st, idle, with the inhibit cleared.
   - **Owned by S5b, built on that interface after S5a merges** (B-DTCOKS3Q6YYFOX7M): the in-air inhibit (skelly holds the gear while no wheel is grounded) and the low-range selector.
   - **Darg addition 1, over-rev guard.** No downshift to a gear whose redline speed is below the car's planar road speed. This keeps a car whose wheels the brakes have slowed out of 1st.
   - **Darg addition 2, shift interruption (a feel choice, question 2).**
     - Skelly's automatic shifts in zero time. The 0.25 s is the typed vehicle's manual `shiftSimSeconds` (`vehicles.jsonnet:68,1326`; `vehicle.goose:391–396`).
     - A tuning switch, `vehicle.shift_interruption`, applies the typed manual duration to the automatic, with the drive cut and the engine braking still acting.
     - A vehicle typed `Shift.Automatic` has no manual duration, so for it the switch changes nothing: its shifts stay instant.
     - Off by default, for skelly parity.
   - **When the rules disagree:**
     - an inhibit holds everything;
     - a shift in progress finishes first;
     - then the over-rev guard vetoes any downshift it forbids;
     - then the rule applies, one gear at a time;
     - each shift starts the interruption anew, so with interruption on, a second shift waits for the first to end;
     - a downshift the guard blocked takes place on the first step on which the guard allows it and the rule still asks for it, after any shift in progress.
   - The overlay shows the gear held, the engine revs and the shift state from the gearbox itself, not from the shaft's speed again (`overlay.goose:50–54`).
4. **Reverse: entered from near rest, then held.**
   - Today `sim::controls` reverses while the brake is held, the throttle is off and the *forward* speed is under `reverse_below` (`sim.goose:116–125`). A car spinning under the brakes passes through zero forward speed at road speed, so it would drive backwards. Swapping in planar speed alone would not do either: once reversing at `reverse_below`, the rule would brake again, and the car would hover there.
   - So reverse becomes a latch, part of the sim's state:
     - **Enter** when the brake is held, the throttle is off and the *planar* speed is under `reverse_below`. A sustained rest is not required: under 1 m/s of planar speed the car is no longer spinning at speed, which is the case the latch guards.
     - **Continue** while the brake stays held and the throttle stays off, at any speed.
     - **Leave** on releasing the brake or touching the throttle. Pressing the brake again while rolling backwards faster than `reverse_below` brakes, as it does going forwards.
     - **Reset** clears the latch as it places the car, before that step's controls are worked out. That step's controls then follow the entry rule as on any other step: with the brake still held the car is at rest at its start and enters reverse on the reset step itself, as a brake held from rest always does. No release is needed first, and no step is suppressed.
   - **Per step, not per frame.** `sim::step` evaluates the latch on every fixed step from that step's planar speed. A frame of several steps carries its command to each, and its reset only to the first (`darg.goose:202–209`), so the threshold is crossed at the step it is crossed on.
   - **The gear at the latch's edges.** Entering selects the reverse ratio; leaving selects the forward gear the gearbox rule gives at that speed, 1st near rest. Neither is a shift: no interruption, and any shift in progress is cleared, so the drive's direction follows the latch on the same step.
   - `sim::controls` takes the latch in and gives it back, so it stays pure and testable without a world.
   - The braking gates step `car::Controls` directly (`scenario::step`), so they never reverse.
5. **Per-axle differential: open (default) and locked.**
   - **Skelly's driveline data (2fef84e1).** Skelly's `classic_4x4_transfer_case` couples the front and rear prop shafts with no centre differential (`packages/mods/skelly.ground-vehicles/vehicles.jsonnet:77–81,1327–1329`, `coupledHalves = { split: { front: 0.5, rear: 0.5 }, coupled: true }`, LT230 `lowRange = 3.32 / 1.22`; exported to `classic_4x4_golden.json:255–276` as `couplings: [[[0], [1]]]`, enforced by `packages/engine/src/core/vehicleDriveline.ts:933–948`). Both axles (`classic_4x4_front_axle`, `classic_4x4_rear_axle`) use `liveAxle` (`vehicles.jsonnet:55–61,1333–1334`) with open differentials and no limited-slip or lock (`vehicleDriveline.ts:98–102,282,820–822,947`: "Only wheel ends sharing an axle are divided by an open differential"). Today's `car::wheel_command` gives each wheel an independent Box3D spin motor, so when one wheel hits its speed target on low grip, its partner on the axle still gets full torque.
   - **Switch and command boundary.** `vehicle.differential` in `tuning.json` takes `"open"` (default) or `"locked"`, validated at load, copied onto `rig::Rig`, and applied on F5 reload. Tests may also switch the field on a copied `rig::Rig`. No driver control, key binding or `command::Command` field exists in S5a, preserving D-F3G7J4PTL2L7V7IN (the simulation never reads a device); driver lock control is harvested for S5b on the low-range pattern.
   - **State and where it lives.** `car::Car` holds one `DiffAxle` per driven axle (`[2]`: front `{FRONT_LEFT, FRONT_RIGHT}`, rear `{REAR_LEFT, REAR_RIGHT}`):
     - `twist: f32` (rad): integrated speed difference `∫(ω_R − ω_L) dt` for locked mode, clamped to `±LOCK_MAX_TORQUE / K_i` against integrator wind-up;
     - `prev_driven: bool` and `prev_dir: f32` (`−1`, `0`, `+1`): whether the previous step drove the axle in direction `prev_dir`, so open mode reads `physics::spin_torque` only from a driving step in the same direction.
     Reset (`car::place`), any wheel brake on the axle, or an undriven axle clears `prev_driven`; reset and braking clear `twist` so locked mode never fights individual wheel brakes.
   - **Open mode (Box3D spin motors, 240 Hz × 8 sub-steps).** For axle `(L, R)` driven in direction `dir ∈ {−1, +1}` with total axle torque `T_axle` (`T_half = 0.5 · T_axle`) and wheel redline `ω_max`:
     - Carrier speed `(ω_L + ω_R)/2 ≤ ω_max`, so the faster wheel (`dir·ω_fast > dir·ω_slow`) gets speed target `dir · max(0, 2·ω_max − dir·ω_slow)` and full torque cap `T_half`.
     - The slower wheel keeps a forward speed target `dir · max(dir·ω_slow, ω_max)` (so its motor never brakes it) and, when `prev_driven && prev_dir == dir`, caps its torque to `clamp(dir · physics::spin_torque(fast.joint), 0, T_half)`. When the faster wheel hits the carrier ceiling on low grip, its solver torque drops to its ground resistance and the slower wheel is capped to the same torque on the next 4 ms step; when grip returns, the faster wheel still holds `T_half` and recovers immediately with no latch-up.
     - Engine braking (when `throttle == 0` and no wheel brake) splits equally (`0.5 · axle_braking`) to both wheels.
   - **Locked mode (Box3D spin motors, 240 Hz × 8 sub-steps).** A critically damped torsional axle shaft (PI controller on `Δω = ω_R − ω_L`) with natural frequency `LOCK_HZ = 15.0` Hz (`ω_n · dt = 0.39 < 2`, unconditionally stable at 240 Hz) and reduced wheel inertia `I_red = 0.5 · tyre.inertia.x`: `K_i = I_red · ω_n²`, `K_p = 2 · I_red · ω_n`, capped at `LOCK_MAX_TORQUE = 4000.0` N·m (named mechanism constants in `car.goose`):
     - `twist = clamp(twist + Δω · dt, −LOCK_MAX_TORQUE / K_i, LOCK_MAX_TORQUE / K_i)`;
     - `τ_lock = clamp(K_p · Δω + K_i · twist, −LOCK_MAX_TORQUE, LOCK_MAX_TORQUE)`;
     - `τ_L = 0.5 · T_net + τ_lock`, `τ_R = 0.5 · T_net − τ_lock` (so `τ_L + τ_R = T_net` identically, including while coasting with `T_net = 0` or engine braking).
     - Each wheel's motor targets `dir · ω_max` when `τ_i` drives in `dir`, the partner wheel's speed `ω_other` when `τ_i` opposes `dir` (so it never overshoots or reverses the wheel), and `0.5 · (ω_L + ω_R)` when coasting (`dir == 0`), with `max_spin_torque = |τ_i|`.
   - **Measured** (probe `U-YBIF2NZT4IYC7AO6_diff_probe`, uniform dry 0.9 unless stated; reproduced by `mise x -- /scratch/agent2/darg/U-YBIF2NZT4IYC7AO6/U-YBIF2NZT4IYC7AO6_diff_probe`):

     | Case | Independent (today) | Open diff | Locked diff |
     |---|---|---|---|
     | 9 s full throttle, heading / x | −0.97°, −2.23 m | −0.98°, −2.25 m | −0.47°, −0.73 m |
     | 9 s throttle 0.3, heading / x | −0.039°, −0.009 m | −0.039°, −0.009 m | −0.012°, −0.008 m |
     | Split grip 0.12 / 0.9, 5 s (z / v / hdg) | 25.2 m, 28.9 km/h, +47.2° | 19.7 m, 23.6 km/h, +0.26° | 19.3 m, 15.2 km/h, −70.7° (spun) |
     | Split grip 0.0 / 0.9, 5 s (z / v / hdg) | 17.9 m, 16.1 km/h, +55.6° | 10.4 m, 8.6 km/h, +0.61° | 17.1 m, 16.6 km/h, −82.0° (spun) |
     | Split grip 0.3 / 0.9, 5 s (z / v / hdg) | 37.5 m, 49.4 km/h, +31.6° | 30.5 m, 40.7 km/h, −0.10° | 30.2 m, 36.2 km/h, +131.2° (spun) |
     | Steady corner R30 at 36 km/h (R / U / ω_in:ω_out F) | 30.27 m, 0.03°, 26.02:27.34 | 30.27 m, 0.03°, 26.02:27.34 | 40.81 m, 1.27°, 26.95:26.95 |
     | Steady corner R30 at 46 km/h (R / U / ω_in:ω_out F) | 31.08 m, 0.16°, 33.30:34.96 | 31.08 m, 0.16°, 33.30:34.96 | 47.03 m, 1.75°, 34.37:34.37 |
     | Limit corner half-lock 72 km/h (R / a_lat / ω_in:ω_out F) | 60.15 m, 6.40 m/s², 53.65:52.63 | 60.31 m, 6.39 m/s², 54.04:52.65 | 63.33 m, 6.13 m/s², 52.72:52.72 |
     | Step cost (2160 steps at 240 Hz × 8) | 253.9 μs/step | 256.5 μs/step (+1.0 %) | 255.4 μs/step (+0.6 %) |

   - **Why open still drifts −0.98° at full throttle.** With the real off-centre centre of mass (`x = −0.023 m`, D-DU42U7DAXOV6LMZ7), equal half-shaft torque produces equal left/right tyre force at unequal lever arms (`0.766 m` left vs `0.720 m` right), giving a genuine rightward yaw moment while the tyres spin and have little lateral grip left to resist it. Locking the differentials halves that drift (−0.47°, −0.73 m) by letting the heavier right wheels take more torque, at the realistic cost of +35–51 % wider cornering radius and +1.2–1.6° understeer on dry asphalt.
6. **Brake balance: a validated darg override (question 1).**
   - The typed vehicle derives each wheel's pedal torque from the pinned parts (`vehicle.goose:802–814`). The override is `vehicle.brake_scale { front, rear }` in tuning: positive, applied by the rig, 1 and 1 for skelly parity.
   - The golden fixture and imported content stay as they are.
   - **Measured on dry from 100 km/h** (probe; the 900/850 row without extras is also a test):

     | Front/rear per wheel | Extras | Path to rest | Wheels lock | Turn |
     |---|---|---|---|---|
     | 900/850 (skelly) | none | 67.7 m | yes | 165° |
     | 900/850 (skelly) | drag, engine braking | 63.6 m | yes | 165° |
     | 900/595 (rear × 0.7) | none | 81.6 m | no | 0.16° |
     | 900/595 (rear × 0.7) | drag, engine braking | 75.0 m | no | 0.17° |
     | 1000/600 (scale 1.111/0.706) | none | 76.4 m | no | 0.17° |
     | 1000/600 (scale 1.111/0.706) | drag, engine braking | 70.6 m | no | 0.19° |

     - Without extras, the pedal-only estimate is 79.1 m and the measure 3.4 % shorter.
     - "Drag, engine braking" means drag and engine braking added by the probe, the latter in a held 3rd gear that steps down below idle.
   - **On wet (0.55) and loose (0.4), every balance tried locks all four wheels** and the car slides straight: 87.3 m and 117.7 m from 100 km/h, turning under 0.05° (probe).
   - **On ice (0.12) from 50 km/h**, all lock and slide straight; still moving at 15 s, 99 m on (probe), against 106 m predicted.
   - Locked fronts on low grip mean no steering under full pedal. ABS is the alternative, and it stays out of S5a.
7. **Steering to the grip, on the input side (question 3).**
   - D-F3G7J4PTL2L7V7IN puts steering assistance for digital input on the input side. `bindings::to_command` already takes the sim's speed as feedback. The aid adds one more sim reading and keeps the single steer value in `command::Command`. Recorded commands replay as they did: the aid acts before the command.
   - **The feedback.** After each step the sim publishes:
     - u, forward speed;
     - β_f, the front axle's course: the angle of the velocity of the point midway between the front wheels, from the chassis's forward, in its ground plane, left positive;
     - whether any front wheel is grounded.
   - **Conventions the law respects.** The key axis a = `key_axis(right, left)` is right-positive (`bindings.goose:31–42`); the command's steer is right-positive and `sim::controls` negates it into the car's left-positive steer (`sim.goose:124`); the rig scales the *tangent* of the centreline wheel's angle by the command (`rig.goose:231–235`). δ_lock is the centreline lock, `steering.centre_lock`.
   - **The window, W.** For a raw request r in command space (right-positive, −1 to 1), all angles left-positive:
     - δ_req = −atan(r·tan δ_lock), so a key's r = a gives δ_req = −a·δ_lock;
     - δ_target = clamp(clamp(δ_req, β_f − w, β_f + w), −δ_lock, δ_lock), with w = `input.aid_window` (3°);
     - W(r) = −tan(δ_target) / tan(δ_lock), back in command space.

     W gives a steering *target*: the wheels reach it through the smoothing, the rig and the joint, so their actual slip can sit above w (3.4–3.8° measured against a 3° window, probe).
   - **Aid conditions.** live = (r ≠ 0) and (u > `input.aid_speed`) and (a front wheel is grounded, or none is but one was since the last reset). u is the signed forward speed and `aid_speed` is 3 m/s, so reverse never makes the aid live; the airborne clause only chooses which β_f the window uses (the last published while grounded) and cannot make the aid live on its own. r is the request of the pipeline below, so with both devices assisted a stick alone brings the aid in.
   - **In the air** the window stays on that last grounded β_f. The wheels steer nothing in the air, and on landing they meet the road near the course they left it on; the first grounded step publishes the new course, and the steer follows it at the applicable smoothing rate.
   - **Pipeline (a): keys assisted, stick raw** (question 3's recommendation). Two parts, added once:
     - the key's held value k moves, at today's turn and centre rates (`bindings::key_steer`), to a target taken in this order, with r = a: if a = 0, 0; else if the aid is live, W(a); else a·`lock_share` (today's target, full lock standing still);
     - the stick's part s is its deadzoned reading, unsmoothed and never windowed;
     - steer = clamp(k + s, −1, 1). The stick may take the sum outside the window: it is the driver's own input.
     - Neutral and release: a = 0 targets 0 at the centring rate; the stick at rest adds 0. A stick alone gets no aid in this pipeline, by choice.
   - **Pipeline (b): keys and stick assisted.** One held value h, one window:
     - the raw request r = clamp(a + s, −1, 1) sums the key axis and the deadzoned stick before any smoothing or window;
     - h moves at the turn and centre rates to a target taken in this order: if r = 0, 0; else if the aid is live, W(r); else clamp(a·`lock_share` + s, −1, 1);
     - steer = h. W is applied once, to the unassisted sum, so nothing is windowed twice and the smoothing always acts on the windowed target.
     - Neutral and release come first: r = 0 (no key, the stick at rest, or the two cancelling, as the right key against the stick fully left) targets 0 at the centring rate, at any speed.
     - The cost: in (b) the stick is smoothed at the key's rates everywhere, so it lags by up to `steer_seconds` from centre to lock.
   - **Countersteer.** The window is centred on the axle's course, so steering the wheels along the path, which catches a slide, is within reach while that course is within the mechanical lock. A course beyond the lock leaves the wheels at lock. Opposite lock beyond the course plus w is cut, and while the course stays more than w to one side, the wheels cannot cross to the other. That trade is question 3.
   - **Frame cadence.** The bindings run per frame and read the feedback the last step left; the sim steps at 240 Hz. So the aid's smoothing and its feedback's age depend on the frame rate. G8 drives the bindings at representative frame rates against the fixed step.
   - **Why 3°.** It sits above the front slip at which lateral force stops rising in every sweep (probe): about 2.2° on dry at 36 km/h, 1.7° on wet at 72, 0.9° on ice at 36. So the window, as a target, does not cut grip in use. It is an operating-point value for this Coulomb tyre, not a property of the tyre.
   - **Measured against today's key** (probe), a 3° window, a held key for 4 s then release:

     | Ground | Speed | Steady lateral accel. | Front slip | Settle after release | Heading overshoot after release |
     |---|---|---|---|---|---|
     | dry | 72 km/h | unchanged (6.37 vs 6.33) | 3.4° vs 15.2° | 0.57 s vs 0.66 s | 4.0° vs 5.5° |
     | dry | 100 km/h | 0.97 of unaided | 3.4° vs 15.0° | | |
     | wet | 72 km/h | | | 0.38 s vs 0.48 s | 2.8° vs 4.0° |
     | ice | 36 km/h | | | 0.18 s vs 0.29 s | |

     - At 100 km/h on dry, the aid holds more lateral acceleration at 1 s (7.66 vs 6.14 m/s²), at the cost of peak side-slip 3.7° against 2.7°.
     - Dry to ice mid-corner at 72 km/h: the peak side-slip is 36° against 85°, and the heading change after release 23° against 70°. Both still slide; at 36 km/h both spin.
     - The probe fed the law's angle to the car directly; it did not run the bindings, so these are the law's numbers, not the shipped path's. G8 measures the shipped path.
   - **The aid does not raise the cornering limit; the radius is unchanged on every surface.** It stops the front tyres scrubbing at 15°, settles faster and cuts the excursion when grip drops.
8. **The tyre's slip curve: a follow-up spike, or part of S5a (question 4).**
   - Box3D's tyre is an isotropic Coulomb cone with no friction callback that Goose exposes. A slip curve can only come from game code setting each tyre's friction each step.
   - That is an isotropic approximation. Skelly's tyre (`vehicleTyres.ts:36–56`) has separate longitudinal and lateral coefficients and peak slips, combined in a normalised ellipse.
   - **The ff4720e spike** (probe) used μ·clamp(s, 0.05, 1), where s is skelly's normalised combined slip.
     - At 72 km/h, the front slip rose from 0.3° to 10.3° at 0.66 g.
     - 0–100 km/h took 7.19 s, against 6.39 s unscheduled: 12.5 % slower.
     - It drifted −3.75°.
     - It spun at full pedal, even with the rear at 0.7, and on a held key at 72 km/h (side-slip −45°).
     - The floor-free μ·min(1, s) is unmeasured, and differs most at zero slip.
   - The spike's kill criterion and pass condition are in PLAN's follow-up. Its pass condition separates the gates every tyre must pass from the calibrations tuned to the Coulomb tyre (Gates, "Invariants and calibrations").
   - D-RVOUF5ERZNJVVNK6 (wheel joints) stands. Superseding it still needs a reproduced failure of the wheel joint's envelope, and the spike failing does not show that. D-LSGJGT7RDXZBPSIH is about sphere wheel geometry, not friction, and is untouched.
9. **Low range and the S5a/S5b split.** S5a keeps reading the typed `lowRange` as now, and owns the gearbox mechanism, its state transitions and the interface in approach 3. S5b owns the low-range selector and the in-air shift inhibit, both built on that interface after S5a merges. Low range is not an owner question.

### Gates
- **Rate.** Every gate runs on `scenario::the_games()`. W3.2 stays at both rates (D-2DG5BJ2GEKOAFV5T).
- **Configuration.** Every gate runs in the reference configuration (Approach), and each darg mechanism's gate also runs with it in its parity setting, whatever the owner picks.
- **Fixtures.** "Uniform" means the scenario ground set to one course material's friction: asphalt_dry 0.9, asphalt_wet 0.55, loose_gravel 0.4, ice 0.12 (`content/course/surfaces.json`).
- **Course starts.** Gates on the course starts measure from where the car crosses onto the target material, not from spawn: the starts sit 60 m before it (`road.json:20–23`).
- **Lane bound.** A car in a 6 m lane with a 1.9 m track stays in it within ±2.05 m of the lane's centre line. That bound is used wherever a gate says "stays in its lane".
- **Lock.** A wheel is locked while its tread moves along the direction of travel at under 0.1 of the planar speed: (spin · radius · the sign of its forward-rolling spin) / planar speed < 0.1, sampled per wheel every step while the planar speed is above 2 m/s. A wheel spun backwards counts as locked.
- **Rest.** Planar speed under 0.05 m/s held 0.5 s.
- **Held speed.** A gate that holds speed does it with a throttle controller on planar speed (throttle = clamp(0.6 · (v_target − v), 0, 1), with v the planar speed; the baselines' corners use the same gain on signed forward speed, `motion::speed`, which a steady corner leaves within a fraction of a percent of it). A run whose speed leaves ±2 % of its target during its measurement window fails; it is never skipped.
- **Mutation checks.** Gates G1–G9 each name at least one change of the mechanism they must fail on. G10 is a measurement and has none.

**G1 Coast**
- **Scenario.** Uniform dry. The car rolls at 100 km/h with its wheels matched, in a seeded gear with the inhibit set so the gear cannot change (`car.gear` starts at 0, `car.goose:64`). It settles 0.5 s.
- **Provisional form (PLAN step 2).** Before the gearbox state and engine braking exist, the rolling-alone and drag runs go without a seeded gear or the inhibit: today's car picks its gear every step (`car.goose:169`), and at throttle 0 with no engine braking the gear transmits nothing. Step 5 reruns G1 in full.
- **Measures:**
  - deceleration averaged over 0.5–1.0 s against F(v)/m_eff, where F is rolling + drag + engine braking and m_eff = 1749 kg;
  - speed lost over 5 s against the same model integrated.
- **Contributions isolated.** Each within ±10 % of its own prediction:
  - rolling alone (drag and engine braking off): 0.147 m/s² predicted;
  - drag: the drag-on run less the rolling-alone run, 0.47 m/s² predicted;
  - engine braking: the run with engine braking less the run without, at throttle 0 in the same held gear (3rd, and again in 2nd), so drive and gear are identical and only engine braking differs.
- **Throttle scaling.** The engine-braking torque at throttle 0.3 is 0.7 of that at throttle 0, at the same revs and gear: a unit test of the wheel-command function, not a run, since a run at throttle 0.3 also drives.
- **Bound from.** Skelly's RESISTANCE and brakingNm.
- **Mutation.** Drag removed; engine braking removed; the (1 − throttle) scale removed.

**G2 Gears**
- **Legal gears.** A gear is legal at a road speed when its revs there lie between idle and redline. At 100 km/h 2nd–5th are legal (redline speeds 110, 150, 210, 262 km/h). The rule off throttle holds any legal gear, so each rolling case is run from each legal gear named below, seeded.
- **Scenarios:**
  - a) full throttle from rest, from 1st;
  - b) shift interruption on, then off, through the same upshifts as (a);
  - c) a coast from 100 km/h, from each of 2nd–5th;
  - d) full-pedal and handbrake stops from 100 km/h on dry and wet, from 2nd and 3rd, with skelly's brakes (the wheels slow and lock) and the reference brakes;
  - e) the car coming to rest after (d);
  - f) the inhibit set mid-run in (a) and (d).
- **Bounds:**
  - a) the gears run 1→2→3→4 in order, each upshift within ±2 % of theory's speed for pullIn(g+1) = (1 + margin)·pullIn(g);
  - b) the drive is cut for the typed `shiftSimSeconds` ± one step with the interruption on, and for zero steps with it off;
  - c) the gear holds while the revs stay between idle and redline;
  - d) at every step the gear's redline speed is at least the planar road speed;
  - d′) once the rule asks for a downshift the guard blocked, the downshift happens on the first step on which the guard allows it and the rule still asks for it, or at the end of a shift then in progress;
  - e) at rest the gear is 1st;
  - f) with the inhibit set, no shift and no change of shift state for as long as it is set.
- **Bound from.** Skelly's rule and the typed vehicle.
- **Mutation.** Gear stuck in 5th, which fails (a) and (e); no interruption, which fails (b); the guard removed, which fails (d); a downshift deferred one step, which fails (d′); the inhibit ignored, which fails (f).

**G3 0–100 km/h**
- **Scenario.** Uniform dry, full throttle from rest, with the interruption off and then on.
- **Bound.** Within ±3 % of `theory`'s step-wise integral. Hand-checked points at 30, 60 and 90 km/h.
- **The integral** takes the lesser of engine force and traction μ·m·g, where all four wheels drive. It uses the launch revs rule, the wheels' rotating inertia, drag, rolling resistance and the shift interruption of the run.
- **The interruption.** G2 (b) is the gate that must catch a missing interruption. ±3 % does not guarantee G3 also fails on it, since model residuals can offset it; the coder runs that mutation against G3 too and records the result.
- **Bound from.** The typed curve and ratios, and skelly's RESISTANCE.
- **Mutation.** Drag removed; traction ceiling ignored.

**G4 Straight line**
- **Scenario.** Uniform dry, production drivetrain. Two independent runs from rest in each differential mode (`open`, the reference configuration and shipped default; and `locked`): full throttle for 9 s; throttle 0.3 for 9 s.
- **Bound, open** (shipped default and regression guard, matching `baseline_tests::drifts_under_full_throttle`): |heading| ≤ 1.2° and |x| ≤ 2.7 m at full throttle (measured −0.98° and −2.25 m, rounded ~20 % above the physical CoM-offset drift); |heading| ≤ 0.1° at throttle 0.3 (measured −0.039°).
- **Bound, locked:** |heading| ≤ 0.65° and |x| ≤ 1.0 m at full throttle (measured −0.47° and −0.73 m); |heading| ≤ 0.05° at throttle 0.3 (measured −0.012°); locked full-throttle |heading| < open's.
- **Secondary bound.** |yaw rate| ≤ 0.01 rad/s after 1 s. Skelly's threshold is from a different raycast test, so it is not the gate.
- **Bound from.** The real off-centre centre of mass (`x = −0.023 m`, D-DU42U7DAXOV6LMZ7) under equal half-shaft torque (open) vs equal wheel speed (locked), measured by `U-YBIF2NZT4IYC7AO6_diff_probe`.
- **Mutation.** Open mode run against the locked bound (fails |heading| ≤ 0.65° and |x| ≤ 1.0 m); or locked mode's torsional lock disabled (`K_p = K_i = 0`), which fails the locked bound.

**G4b Per-axle differential (split grip and cornering)**
- **Scenarios:**
  - a) **Split grip from rest (5 s, full throttle):** two ground slabs meeting at `x = 0`, left wheels on ice (0.12) and right wheels on dry asphalt (0.9), in `open` and `locked`;
  - b) **Zero-grip split from rest (5 s, full throttle):** left slab friction 0.0, right slab 0.9, in `open` and `locked`;
  - c) **Steady cornering on uniform dry (0.9):** constant steer for geometric R = 30 m at 36 km/h (10 m/s, ~0.34 g), speed held 5 s, averaged over the last 1 s, in `open` and `locked`.
- **Bounds:**
  - a) **open:** |heading| ≤ 2°, |x| ≤ 0.5 m (measured +0.26°, 0.12 m), and left wheels spin far faster than right (`w_FL > 3 · w_FR` and `w_RL > 3 · w_RR`; measured 371 vs 17.5 rad/s). **locked:** equal wheel speed on both axles (`|w_L − w_R| ≤ 0.5 rad/s`; measured < 0.001 rad/s) and asymmetric right-side drive pulls the car strongly left (`|x| ≥ 3 m`; measured 11.2 m);
  - b) **open:** |heading| ≤ 2° (measured 0.61°), final speed ≤ 12 km/h (measured 8.6 km/h, from left-wheel spin-up inertia reaction alone once the left wheels hit the carrier ceiling), `w_FL > 10 · w_FR`. **locked:** `|w_L − w_R| ≤ 0.5 rad/s` on both axles and `|x| ≥ 3 m` (measured 9.8 m);
  - c) **open:** radius within ±5 % of 30 m (28.5–31.5 m; measured 30.27 m), understeer U ≤ 0.2° (measured 0.03°), outside wheels faster than inside by ≥ 3 % on both axles (measured 5.1 %). **locked:** `|w_L − w_R| ≤ 0.5 rad/s` on both axles (measured < 0.001 rad/s), radius widens by at least 20 % over open (`R_locked ≥ 1.20 · R_open`; measured 40.81 m, +35 %), understeer U ≥ 0.8° (measured 1.27°).
- **Bound from.** The kinematic and torque laws of an open differential (`τ_L = τ_R`, `ω_c = (ω_L + ω_R)/2`) and a locked differential (`ω_L = ω_R`, `τ_L + τ_R = T_axle`), measured by `U-YBIF2NZT4IYC7AO6_diff_probe`.
- **Mutation.** Independent per-wheel motors (open torque coupling removed) against (a) open: fails |heading| ≤ 2° (+47.2°) and `w_FL > 3 · w_FR`; open mode against (c) locked: fails `|w_L − w_R| ≤ 0.5 rad/s` (1.32 rad/s) and `R_locked ≥ 1.20 · R_open`.

**G5 Dry stop**
- **Scenario.** Uniform dry, 100 km/h, full pedal, drag and engine braking on, reference brakes.
- **Bounds:**
  - **Rest** before 10 s.
  - **Distance.** Path to rest within ±7 % of `theory`'s integral. The integral uses pedal torques over the radius, engine braking in the held gear, drag, rolling resistance and m_eff.
  - **Direction.** Maximum heading excursion ≤ 2°; maximum lateral displacement ≤ 1 m.
  - **No lock.** No wheel locks (Lock, above). The run must give at least 2 s of lock samples per wheel; fewer fails the gate.
- **The parity regression.** Skelly's 900/850 keeps its own test, the baseline spin's measures: rear-first lock, then the turn.
- **Bound from.** The brake values and the override.
- **Mutation.** Skelly's 900/850, which fails direction and no-lock; no lock samples taken, which fails the sample count.

**G6 Stop on each material**
- **Scenario.** Reference brakes, drag and engine braking on. Uniform wet and loose from 100 km/h, ice from 50 km/h; then the course's `s5a_brake_dry_100`, `s5a_brake_wet_100`, `s5a_brake_loose_100` and `s5a_brake_ice_50` starts.
- **The force balance** `theory` integrates, step by step:
  - each axle's tyre force is min(D_axle, μ·N_axle(a)), where D_axle is the axle's demanded force: (pedal torque + its share of engine braking + its rolling resistance) / r. Engine braking and rolling resistance act through the tyres, so a saturated axle transmits nothing beyond μ·N;
  - N_axle(a) carries the load transfer for the deceleration a, solved with it;
  - drag acts on the body, outside the tyres, and adds to the decelerating force whether or not the wheels lock;
  - m_eff counts a wheel's rotating inertia only while it rolls; a locked axle's wheels add nothing.

  Where both axles saturate, a = μ·g + drag/m: more than μ·g at speed.
- **Bounds, uniform runs:**
  - **Rest** within 1.5× the model's time to rest; a run that does not rest fails.
  - **Distance.** Within ±7 % of the model.
  - **Direction.** Heading excursion ≤ 2°, lateral displacement ≤ 1 m, over at least 1 s of samples above 2 m/s.
- **Bounds, course runs:**
  - the car stays in its lane;
  - the distance past the material line is within ±10 % of the uniform run from the measured entry speed.
- **Bound from.** MIX_MULTIPLY (D-D6H3QNYNRVQ63EBN) and the brake values.
- **Mutation.** Ground friction ignored; drag left out of the locked case.

**G7 Cornering**
- **Steady scenario.** Uniform dry, wet, loose and ice at 36, 72 and 100 km/h, speed held. A first run ramps the steer as G10 does and finds the plateau's steer angle by G10's detection; a second run from the same start replays that ramp up to the plateau angle and holds it 2 s.
- **Friction circle.** Holding speed takes a longitudinal force F_x = drag + rolling resistance, shared over the four driven wheels. It leaves each tyre √(1 − (F_x / μ·m·g)²) of its grip for the lateral force. At 100 km/h F_x is about 1063 N (815 N drag, 248 N rolling; predicted): on dry, against μ·m·g = 11 540 N, that is 0.092, leaving 0.996; on ice, against 1540 N, 0.69, leaving 0.72.
- **Bound.** The plateau's 2 s mean |lateral acceleration| is at least that share less 0.10, all in units of μ·g, and at most 1.0 μ·g. The 0.10 μ·g allowance is an empirical calibration, not derived: it covers the measured shortfall from the circle, 0.02–0.08 μ·g (probe, 0.92–0.98 of μ·g), which comes mostly from the tyre forces pointing off the car's lateral (the steered fronts, the rear's side-slip), rounded up for headroom. Floors, predicted: about 0.90 μ·g on dry at 72 and 100 km/h, 0.62 μ·g on ice at 100 km/h.
- **Transition scenario.** The R30 crossing of the wet stripe and the R45 crossing of the ice patch (`handling.json:79–82`):
  - **approach** on dry at 0.8 of the dry limit for the radius, 5.47 m/s²: 46 km/h on R30, 56 km/h on R45 (predicted), speed held;
  - **steering** held at the value that settled the car on the circle in a dry run of the same approach, found by that run's ramp and then fixed;
  - **entry and exit** are found from the material under the front and rear axles. Both must occur, the front entry within 1.5× the time the circle predicts. A car that leaves the circle and misses a patch fails.
- **Bounds, transitions:**
  - |lateral acceleration| falls within 0.3 s of the front axle's entry to under 1.1 of the patch's μ·g;
  - on the wet stripe, it returns within 1 s of the rear axle's exit to at least 0.9 of the pre-patch value: its mean over the 1 s before the front axle's entry, at the same steer and speed;
  - nothing blows up;
  - no bound on spin, nor on the return from ice, where a spin is possible: the owner judges it.
- **Bound from.** Coulomb's ceiling, μ·N per tyre.
- **Mutation.** Tyre friction halved.

**G8 Steering aid**
All G8 runs go through the shipped bindings, `sim::controls` and the sim, with the aid and with today's key, each turning left and then right. Accelerations are compared as magnitudes, |lateral acceleration|, each direction against the unaided run in the same direction.

- **Uniform-road cases.** Uniform dry, wet and ice at 36, 72 and 100 km/h; a held key for 4 s, then release. Speed is held at the named speed throughout, hold and release, by the held-speed controller, aided and unaided alike.
  - Windows, from key-down at t = 0 to release at t_r = 4 s:
    - front slip: max over [0.5 s, t_r] of |(slip_FL + slip_FR) / 2|, each the projected slip angle, sampled every step;
    - steady lateral acceleration: the mean of |a_lat| over [t_r − 1 s, t_r];
    - lateral acceleration at 1 s: the mean of |a_lat| over [0.9 s, 1.1 s];
    - settling: the time from t_r until |yaw rate| stays under 0.02 rad/s for 0.5 s.
  - Bounds, invariant: steady and 1 s lateral acceleration each ≥ 0.95 × unaided; settling ≤ unaided.
  - Bound, calibrated to the Coulomb tyre: front slip ≤ 5°, the **slip limit** (it also bounds the stick-alone case below, and is re-derived with it for a new tyre). It is absolute, not tied to the window: today's key reaches 14.7° (test), the aid's law 3.4–3.8° (probe), and the sweeps' plateau slips are at most 2.2° (probe).
- **Grip-drop case.** A held key on dry starting at 72 km/h, speed held until the ground drops to ice at 2.5 s and the throttle off from then (holding speed in a slide on ice would only add drive to it); release at 4 s. The slip limit does not apply: the axle's course swings faster than the steer can follow, and the probe saw 36° of side-slip with the aid.
  - Bound: the largest |side-slip| over [2.5 s, 5.5 s] ≤ 0.6 × unaided (probe: 36° against 85°, 0.42); every sample finite. The probe fed angles directly, so the bound is confirmed through the bindings in both directions and both pipelines before it is claimed.
- **Countersteer case.** As the grip-drop case, speed handled the same way, with the opposite key held over [3 s, 4.5 s), then released. The window may keep the wheels on the original side while the course is more than w that way, and its target moves every frame with the slide, so the gate asserts the law frame by frame, not a sign change or a deadline:
  - every frame over [3 s, 4.5 s), the command's update equals one smoothing step towards that frame's target T, chosen by the pipeline's own selection (neutral first, then W(r) while the aid is live, else the fallback, as when the slide drops u under `aid_speed`): new = old + clamp(T − old, −reach, reach), reach = rate × frame seconds, the rate the centring one when T is nearer centre than the command or across it, else the turning one; within 1e-4. From 4.5 s, release, the same check runs with T = 0;
  - convergence is tested with the target held fixed: in a law test with β_f and u held constant, the command reaches T and stays there within a deadline plus one frame. For T on the same side as the command, or the command at 0, the deadline is |T − old| / rate with the rate as above; for T across centre, it is |old| / centre_rate + |T| / turn_rate, since the command centres at one rate and turns out at the other (shipped tuning, +0.5 to −0.5: 0.1 s + 0.175 s = 0.275 s);
  - the centreline wheel angle is within 1° of the angle the command gives, over every span in which the command has stayed within 0.01 of one value for at least 0.1 s; spans where it moves are excluded.
- **Pipelines.** Each case runs in pipeline (a) and in (b). Plus input cases at 72 km/h on dry, speed held:
  - the stick alone at full right: raw under (a); under (b) windowed and smoothed, its front slip within the slip limit;
  - the right key against the stick at full left: under (a) the sum of the assisted key and the raw stick; under (b) r = 0, so the target is 0 and the steer centres at the centring rate, reaching 0.
- **Frame rates.** The dry 72 km/h uniform case, speed held, runs with frames at 30, 60 and 144 Hz against the 240 Hz step. These paths are unmeasured: the probe fed angles to the car directly. Each must meet the uniform-road bounds; the proposed further bound, steady lateral acceleration within 3 % of the 240 Hz frame case, is a prediction. Step 8 measures the frame-rate paths first and records them; if one misses, it returns to the design rather than loosening the bound in the code.
- **The parity setting** (aid off): today's key path, with the half-lock share, keeps the held-key baseline's test.
- **Bound from.** The aid's purpose, the unaided car and the sweeps.
- **Mutation.** Window 0, which barely steers and fails the lateral-acceleration bounds; window at full lock, which fails the 5° bound; β_f taken with its sign flipped, which fails both; the aid live only for a ≠ 0, which fails the stick-alone case under (b).

**G9 Lean**
- **Scenario.** Uniform dry at 72 km/h; steer held at commands for 0.1 g steps up to 0.6 g, 2 s each, turning left and right.
- **Measure.** Each step's roll and lateral acceleration are the means over its last 1 s, leaving out the first 1 s as the previous step's transient.
- **Bounds:**
  - roll, less the straight-line roll of the off-centre mass, within ±15 % of `theory::roll`, or ±0.1° under 0.3°;
  - roll rises with lateral acceleration from each step to the next.
- **Bound from.** `theory::roll` (springs and anti-roll).
- **Mutation.** Anti-roll doubled.

**G10 Slip sweep (B-XOIRITSN4EDKGIRA)**
- **Scenario.** Uniform dry at 36, 72 and 100 km/h, in the reference configuration, speed held. The centreline wheel angle is ramped at 0.5°/s from straight, slow against the car's yaw response of about 0.3 s. The ramp ends 2 s past the peak, or at the centreline lock, or after 60 s, whichever comes first. Lateral acceleration, front and rear slip and side-slip are recorded every step.
- **Noise.** Each recorded series is taken as a 0.25 s moving mean.
- **Detection:**
  - the peak is the largest filtered |lateral acceleration|, and counts only if no larger value follows within the 2 s after it; a sweep that ends at the lock or at 60 s without such a peak fails;
  - the plateau starts at the first sample reaching 0.98 of the peak;
  - progression = front slip at the first sample reaching 0.9 of the peak, divided by front slip at the peak (Coulomb today: well under 1).
- **Bounds:**
  - sampled every 0.5 s up to the plateau, filtered lateral acceleration never falls by more than 2 % of the peak from one sample to the next;
  - the progression ratio and G8's settling time are recorded as the baseline the follow-up spike must beat.
- **Bound from.** The measurement itself; it gates no feel.

**Invariants and calibrations.** A different tyre (question 4) must pass the invariants as they stand; the calibrations were tuned to the Coulomb tyre and are re-derived from its measured curve before they gate it.
- **Invariants:** G1–G4b; G5 and G6 rest, direction, lane and no-lock; G7's ceiling and the transitions' entry, exit and finiteness; G8's invariant bounds, its grip-drop bound, its countersteer case and its input cases except their slip limit; G9; G10's detection and its no-fall bound.
- **Calibrations:** the aid's 3° window and G8's 5° slip limit, for the held keys and the stick alone (the new tyre peaks near 10°); G7's friction-circle floor and its empirical 0.10 μ·g allowance; G5 and G6's ±7 % distance model, which assumes Coulomb saturation.

## Alternatives considered
- **Load-split torque assist.** Split each axle's drive by static wheel load (+0.11° straight, +26.7° on 0.3 split grip). Rejected by the owner in favour of a realistic per-axle differential (open default, locked mode).
- **Centre the centre of mass in content.** +0.013°, but D-DU42U7DAXOV6LMZ7 keeps the real off-centre centre on purpose; this would reverse that decision.
- **A yaw-damping steer aid against drift.** −0.37° at k = 2 s and −0.26° at k = 8 s. It treats the symptom, inside the car.
- **More sub-steps or stiffer contacts.** −0.70° and −1.19°.
- **Skelly's brakes plus ABS.** It keeps upstream parity, but needs a controller skelly lacks. It is the brake question's second option.
- **The gear from road speed alone.** It lies when the wheels spin at launch or on ice. Skelly's shaft-speed rule with a road-speed guard keeps both.
- **Reverse by planar speed, stateless.** It hovers at `reverse_below` once reversing. The latch tells entering from continuing.
- **The steering aid in the car, through a command extension.** Device-independent, but it needs a revised D-F3G7J4PTL2L7V7IN. The car could not tell a key from a stick, and the input side already has feedback.
- **Slip-curve option A, cast wheels.** This supersedes D-RVOUF5ERZNJVVNK6 and needs that decision's failure reproduced first.
- **Slip-curve option B, joint wheels with near-zero friction and darg's own tyre impulses.** Explicit force at 240 Hz goes unstable at low speed, and it duplicates the contact solver.

## Risks & open questions
- **On wet and loose, full pedal locks every wheel** with every fixed balance tried, so steering is lost while braking. Only ABS or pedal modulation changes that.
- **A sudden grip drop mid-corner spins the car**, with or without the aid. The aid halves the excursion (probe).
- **The aid's 3° window is tuned to the Coulomb tyre.** It changes if the slip curve lands.
- **The aid's numbers are the law's, not the shipped path's.** The probe fed angles directly; G8 is the first measure through the bindings and at frame rates.
- **Top speed.** With drag, the predicted top speed is about 186 km/h in 4th: 5th pulls less there, so the box holds 4th. The top-speed test derives the gear and speed from `theory` and needs a ground long enough to reach them.
- **J1's lip speed** (B-FT6UP4XCLR5DH2AK) falls once drag lands. S5b re-reads it.
- **Moving contact is S5c's.** Drag uses world velocity until S5c defines the air over a moving deck.

## For the owner
Only what the owner alone can judge. The recommended option comes first. The questions go on a decision sheet, s5a-decisions, before PLAN step 9; the feel check is a later sheet. (The drift question is closed: the load-split assist is replaced by the per-axle differential, open by default, with measured figures reported after review.)

1. **Braking: predictable stops or strict skelly parity?**
   - Skelly's 900/850 N·m per wheel locks a rear wheel first and turns the car 165° in a full stop from 100 km/h.
   - **(a) Recommended:** a darg override moving braking forward. Measured on dry, 1000/600 stops straight in 70.6 m with drag and engine braking (76.4 m without), and 900/595 in 75.0 m.
   - (b) Skelly's values plus ABS, later. Until ABS lands, what ships is (c), unless you take (a) as the interim.
   - (c) Skelly's values and the spin.
   - On wet and loose, every tested fixed balance without ABS locks all four wheels and slides straight.
2. **Vehicle character, and where you saw 80 km/h in 1st.**
   - The typed engine gives 0–100 km/h in 6.4 s today. Drag adds a little.
   - **(a) Recommended:** keep skelly's curve and judge it after drag and engine braking are in.
   - (b) A slower car, by asking skelly to change its curve (B-ESQVQ5ZIV47TI7JW).
   - Separately, the shift interruption: **(a) recommended**, a 0.25 s cut at each shift, taken from the vehicle's manual box, as a feel choice; or (b) instant shifts, as skelly's automatic.
   - And: when you saw 1st at about 80 km/h, were you accelerating, braking, or sliding?
3. **Steering help: less scrub, or unrestricted recovery?**
   - The aid stops the front tyres scrubbing (15° → 3.4°) and settles the car faster. It does not let the car turn tighter: the limit is grip.
   - The cost: it limits the wheels to within 3° of the front axle's course. That allows steering along the slide's path while the path is within the steering lock, but not opposite lock beyond it, nor steering past the lock when the slide is wider than the lock.
   - Which comes first for you: reduced scrub, or unrestricted recovery inputs?
   - **(a) Recommended:** the aid on the keys; the stick steers raw, so the stick keeps unrestricted recovery.
   - (b) The aid on both keys and stick.
   - (c) No aid; keep the speed-based share.
4. **Is a progressive slide required for S5a's acceptance?**
   - Today's tyre grips to a hard ceiling with little warning.
   - **(a) Recommended:** defer it. S5a gates the lean (G9) and measures the slip sweep (G10) as a baseline; a follow-up spike tries a progressive tyre against it. S5a's success criterion then reads that lean is progressive by G9 and that grip and slide are measured by G10, and the slice closes without the spike.
   - (b) Keep it in S5a's acceptance. The spike becomes part of S5a, and the slice stays open until it passes; if it is killed, the question comes back to you. The spike's stability is judged on the reference brakes, so your answer to question 1 cannot make it fail by itself.

### Next feel check (s5a-feel)
Judge against the build and tuning named on the sheet:
- **Coast.** Lift off at 100 km/h. Does the car slow as a heavy 4x4 should? Is the engine braking present but gentle?
- **Gears.**
  - Does the gear shown ever disagree with the speed, under braking, the handbrake or a slide?
  - Are the shifts felt as you want?
- **Power.** Does 0–100 km/h suit the car you want?
- **Straight line.** At full throttle, is any drift left acceptable?
- **Braking.**
  - A full stop from 100 km/h on dry, wet and loose: is it straight, is the distance believable, and is the loss of steering on wet acceptable?
- **Reverse.** From rest, does holding the brake back the car away steadily, and does releasing it stop that?
- **Steering, every surface.** A held key at 40, 70 and 100 km/h on dry, wet, gravel and ice:
  - Does the car still feel as if it ploughs?
  - Is the steering laggy or twitchy?
  - Can you catch a slide?
- **The limit.** On the skidpads: does grip end too suddenly?
- **Patches.** Crossing the wet stripe and the ice patch mid-turn: is the change readable and fair?
- **Lean.** Does the body lean progressively?
