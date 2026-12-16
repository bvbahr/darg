# Design

Revised after astra's review of ff4720e (FIX, `/opt/coding/share/darg/agent-herder/darg.s5a-design.01M9ZAEK1MAG1A8PS6ES3VXH6N.7.md`). Every number here was measured again at the game's step (240 Hz × 8 sub-steps, `scenario::the_games()`) with planar speed, unless a line says otherwise. Skelly means commit 2fef84e1. Paths cite where a claim is checked.

## Problem
The owner's first drive said four things:
- the car coasts too freely;
- it understeers on every surface;
- the engine power and gearing are off;
- it reaches 80 km/h in 1st.

They also asked how to stop the car drifting because of its off-centre centre of mass.

- **Coasting.** The car loses 0.143 m/s² at 100 km/h, which is rolling resistance alone. `vehicle_tuning` holds skelly's drag coefficient and air density, but nothing applies them. Skelly applies drag and engine braking (`driveline.ts`, `raycastModel.ts:634–641`, `vehicleDriveline.ts:731`); darg applies neither.
- **Gears.**
  - `car::best_gear` picks, every step, the gear with the most torque at the mean spin of the driven wheels. It does this off throttle too.
  - When wheels lock, the spin drops and so does the gear: 1st at 87.9 km/h 0.64 s into a full-pedal stop from 100 km/h on dry, 1st at 97.4 km/h on wet, and 1st at 98.8 km/h under the handbrake.
  - At full throttle with nothing in the way, 1st ends at 72 km/h, as the gearing gives.
  - These runs reproduce a way to see 1st near 80 km/h. Whether it is what the owner saw is not known; that is question 3.
  - Off throttle the box also takes 2nd at 100 km/h.
- **Power.** The torque curve, ratios and final drive are the typed vehicle's, skelly's values (`src/tests/fixtures/classic_4x4_golden.json`). With them the car peaks near 163 kW, 96 W/kg on 1687 kg, and runs 0–100 km/h in 6.39 s.
- **Understeer.**
  - **A held key asks for far more steer than grip allows.** It asks for half lock at 72 km/h, a 9.3 m radius. The car does 60.7 m, about the 62 m its 0.655 g allows. The front wheels scrub at 15° of slip angle and the rear at 1.7°.
  - **No steering can turn the car tighter than its grip.** Peak lateral acceleration is 0.92–0.98 of μ·g on every surface tried, where μ = 0.775 × the ground's friction.
  - **Below the limit the balance is near neutral.**
    - U is under 0.1° to 0.34 g at 72 km/h.
    - The tyre's slip is tiny: 0.05° at 0.08 g. From that one sample, the cornering stiffness is on the order of 100·Fz per rad, against the 4.17·Fz per rad of skelly's lateral law. This is an order-of-magnitude comparison, not a measured derivative.
  - **The car does understeer at the limit.** A constant steer for 30 m holds 30 m up to 0.4 g and opens to 39.9 m by 0.6 g. The front axle then slips far more than the rear.
  - **Moving the centre of mass barely moves the limit**, 0.639 to 0.661 g. Coulomb friction is linear in normal load, so load transfer alone does not change an axle's share of grip. It still matters once braking, drive and steering share a tyre's friction.
- **Drift.**
  - **The production drivetrain at full throttle for 9 s** ends at a heading of −0.97° and x −2.23 m, to the right (negative x is right, as `drive_tests.goose:129–130` measures).
  - **At throttle 0.3 it ends at −0.04° and −0.01 m.** So the drift builds while the tyres spin: the wheels read 53 km/h with the car at 34 km/h at 2 s.
  - **On ground 1.0 the wheelspin differs side to side.** The left wheels read 50.6 km/h and the right 42.3 at 2 s. So equal commanded torques do not give equal ground forces.
  - **D-DU42U7DAXOV6LMZ7 and the backlog item quote 0.22° and 0.21 m.** That figure is W2.1's `scenario::constant_drive` (`scenario.goose:113–122`): 490 N·m at every wheel, with no gears and no wheelspin. It measures −0.223° on ground 1.0 and on 0.9. The two figures measure different drives, and both are true.
  - **With the centre of mass centred, the drift is +0.013°.**
- **Braking.** Skelly's 900/850 N·m per wheel spins the car.
  - From 100 km/h at full pedal on dry, the first wheel locks at 0.85 s. The car turns 165°, ends 8.1 m off its line, and rests after 4.83 s and 67.7 m of path.
  - The centred-mass control spins too, so the cause is the rear locking first, not the off-centre centre.
  - The ff4720e figures of 3.14 s and 60 m came from signed forward speed: a spinning car passes through zero forward speed while still moving. They are void.
  - On wet and loose, every balance locks all four wheels at full pedal. The car then slides straight.

## Approach
The rule (D-IY3CWO2YAVLHSFOH, PILLARS.md) decides where each value lives:
- upstream values come from the typed vehicle (`src/vehicle.goose`) through the rig;
- stand-ins for skelly code constants live in `vehicle_tuning`, each citing the pin;
- darg's own choices go in validated `tuning.json`, which takes partial overrides (`src/tuning.goose:58–66`).

F5 rebuilds the drive from the tuning (`src/darg.goose:111–181`), so every new tuning key takes effect on reload.

1. **Air drag, as skelly applies it.**
   - Force −½ρ·Cd·A·|v|·v at the centre of mass, against the full 3D velocity, in the air too (`raycastModel.ts:636–639`).
   - Cd and ρ are `vehicle_tuning`'s stand-ins.
   - A is the span of every fitting's collision boxes, across × up, from the typed vehicle as skelly derives it (`driveline.ts:37–41`, `carModel.ts:243`). For the 4x4 it is about 3.91 m², which gives 815 N at 100 km/h.
2. **Engine braking, as skelly applies it** (`vehicleDriveline.ts:731`).
   - braking = −sign(output)·(1−throttle)·brakingNm·rev·ratio.
   - rev = (revs−idle)/(redline−idle), with the revs clamped between idle and redline. It opposes the shaft's rotation, in reverse too.
   - brakingNm (70) comes from the typed vehicle's engine (`vehicle.goose:361–363`) through the rig. It is not copied into tuning.
3. **The automatic gearbox, as skelly's automatic** (`vehicleDriveline.ts:668–697`, `792–836`), with two darg additions.
   - **Pull compared.** pullIn(g) is the net torque on the wheels in gear g at the grounded wheels' output speed. It counts the throttle's drive at max(revs, launch revs), where launch revs are peak-torque revs, plus engine braking. It passes the redline limiter's share, the share of drive that keeps the engine at or under its redline at the end of the step, and it is never below zero.
   - **Rule under throttle.** Move up if pullIn(g+1) > (1 + margin)·pullIn(g), else down if pullIn(g−1) > (1 + margin)·pullIn(g). The margin is skelly's BENCH_SHIFT_MARGIN 0.05 (`spikeWorld.ts:69–80`), a code constant and so a `vehicle_tuning` stand-in.
   - **Rule off throttle.** Hold the gear; move up past the redline and down below idle.
   - **The interface S5b builds on.** The gearbox is its own state in the car:
     - the held gear;
     - the shift state, either idle or shifting with the time left;
     - an inhibit flag that, while set, holds the gear and refuses any shift, the over-rev guard's included.

     The car exposes reading all three and setting the inhibit. Nothing in S5a sets it except its own tests.
   - **Owned by S5b, built on that interface after S5a merges** (B-DTCOKS3Q6YYFOX7M): the in-air inhibit (skelly holds the gear while no wheel is grounded) and the low-range selector.
   - **Darg addition 1, over-rev guard.** No downshift to a gear whose redline speed is below the car's planar road speed. This is what keeps a car with locked wheels out of 1st.
   - **Darg addition 2, shift interruption (a feel choice, question 3).**
     - Skelly's automatic shifts in zero time. The 0.25 s is the typed vehicle's manual `shiftSimSeconds` (`vehicles.jsonnet:68,1326`; `vehicle.goose:391–396`).
     - A tuning switch, `vehicle.shift_interruption`, applies that duration to the automatic, with the drive cut and the engine braking still acting.
     - Off by default, for skelly parity.
   - **When the rules disagree:**
     - an inhibit holds everything;
     - a shift in progress finishes first;
     - then the over-rev guard vetoes any downshift it forbids;
     - then the rule applies, one gear at a time;
     - each shift starts the interruption anew, so with interruption on, a second shift waits for the first to end;
     - once the guard clears (the car has slowed), the pending downshift takes place on the next step.
   - The overlay shows the gear held, the engine revs and the shift state from the gearbox itself, not from the shaft's speed again (`overlay.goose:50–54`).
4. **Reverse by planar speed.**
   - `sim::controls` engages reverse when the brake is held, the throttle is off and the *forward* speed is under 1 m/s (`sim.goose:114–120`).
   - A car spinning under the brakes passes through zero forward speed at road speed and would drive backwards. Reverse should need the planar speed under `reverse_below`.
   - The braking gates step `car::Controls` directly (`scenario::step`), so they never reverse. A sim-level test holds the brake through a spin and through a straight stop, and asserts reverse engages only after a sustained rest.
5. **Drive split: an assist, by choice (question 1).**
   - Skelly couples the front and rear shafts and leaves each axle open; every ordinary wheel gets equal drive (`vehicles.jsonnet:77–80,1327–1334`; `vehicleDriveline.ts:100,282,820–822`; `wheelDrive.ts:35–46`). So darg's equal split is faithful to skelly.
   - Splitting each axle's drive by its wheels' static load share is a darg torque-bias assist, not a differential model.
   - **Measured:**

     | Case | Equal split | Load split |
     |---|---|---|
     | full throttle, 9 s | −0.97°, −2.23 m | +0.11°, +0.21 m |
     | throttle 0.3, 9 s | −0.039° | +0.006° |
     | left tyres at 0.3 grip, 5 s | +22.1° | +26.7° (21 % worse) |
     | steady corner at 72 km/h | 6.33 m/s² | 6.35 m/s² |

   - It lives behind a tuning switch, `vehicle.drive_by_load`. It is off for skelly parity until the owner chooses.
6. **Brake balance: a validated darg override (question 2).**
   - The typed vehicle derives each wheel's pedal torque from the pinned parts (`vehicle.goose:802–814`). The override is `vehicle.brake_scale { front, rear }` in tuning: positive, applied by the rig, 1 and 1 for skelly parity.
   - The golden fixture and imported content stay as they are.
   - **Measured on dry from 100 km/h:**

     | Front/rear per wheel | Extras | Path to rest | Wheels lock | Turn |
     |---|---|---|---|---|
     | 900/850 (skelly) | none | 67.7 m | yes | 165° |
     | 900/850 (skelly) | drag, engine braking | 63.6 m | yes | 165° |
     | 900/595 (rear × 0.7) | none | 81.6 m | no | 0.16° |
     | 900/595 (rear × 0.7) | drag, engine braking | 75.0 m | no | 0.17° |
     | 1000/600 (scale 1.111/0.706) | none | 76.4 m | no | 0.17° |
     | 1000/600 (scale 1.111/0.706) | drag, engine braking | 70.6 m | no | 0.19° |

     - Without extras, the pedal-only estimate is 79.1 m and the measure 3.4 % shorter.
     - With extras, the car stays 0.1 m off its line.
     - "Drag, engine braking" means drag and engine braking added by the probe, the latter in a held 3rd gear that steps down below idle.
   - **On wet (0.55) and loose (0.4), all three balances lock all four wheels.** The car slides straight: 87.3 m and 117.7 m from 100 km/h, turning under 0.05°.
   - **On ice (0.12) from 50 km/h**, all lock and slide straight; still moving at 15 s, 99 m on. Theory gives about 106 m.
   - Locked fronts on low grip mean no steering under full pedal. ABS is the alternative, and it stays out of S5a.
7. **Steering to the grip, on the input side (question 4).**
   - D-F3G7J4PTL2L7V7IN puts steering assistance for digital input on the input side. `bindings::to_command` already takes the sim's speed as feedback. The aid adds one more sim reading, keeps the single steer value in `command::Command`, and needs no change to the decision.
   - **Measured, the feedback.** After each step the sim publishes:
     - u, forward speed;
     - β_f, the front axle's course: the angle of the velocity of the point midway between the front wheels, from the chassis's forward, in its ground plane, left positive;
     - whether any front wheel is grounded.

     All three come from the sim's own state, so the same commands give the same aid.
   - **Control law, per frame:**
     - The keys ask a = −1, 0 or 1, from today's `key_axis`. With the car's steer left-positive, the requested angle is δ_req = a·δ_lock.
     - If u > `input.aid_speed` (3 m/s), a ≠ 0 and a front wheel is grounded, the target is clamp(δ_req, β_f − w, β_f + w), then clamped to ±δ_lock. w is `input.aid_window` (3°).
     - Otherwise the target is δ_req: full lock at low speed and in reverse.
     - In the air, the last published β_f is held.
     - The key's steer value moves to target/δ_lock at today's turn and centre rates.
   - **Why 3°.** It sits above the front slip at which lateral force stops rising in every sweep: about 2.2° on dry at 36 km/h, 1.7° on wet at 72, 0.9° on ice at 36. So the window never cuts grip in use. It is an operating-point value for this Coulomb tyre, not a property of the tyre.
   - **Release and countersteer.** Release (a = 0) is not limited. The window is centred on the axle's own course, so steering the wheels along the path, the countersteer that catches a slide, is always within reach. Lock past it is cut.
   - The speed-based `half_lock_speed` share goes where the aid applies. Whether the stick gets the aid too is question 4.
   - **Measured against today's key**, with a 3° window and a held key for 4 s then release:

     | Ground | Speed | Steady lateral accel. | Front slip | Settle after release | Heading overshoot after release |
     |---|---|---|---|---|---|
     | dry | 72 km/h | unchanged (6.37 vs 6.33) | 3.4° vs 15.2° | 0.57 s vs 0.66 s | 4.0° vs 5.5° |
     | dry | 100 km/h | 0.97 of unaided | 3.4° vs 15.0° | | |
     | wet | 72 km/h | | | 0.38 s vs 0.48 s | 2.8° vs 4.0° |
     | ice | 36 km/h | | | 0.18 s vs 0.29 s | |

     - At 100 km/h on dry, the aid holds more lateral acceleration at 1 s (7.66 vs 6.14 m/s²), at the cost of peak side-slip 3.7° against 2.7°.
     - Dry to ice mid-corner at 72 km/h: the peak side-slip is 36° against 85°, and the heading change after release 23° against 70°. Both still slide; at 36 km/h both spin.
   - **The aid does not raise the cornering limit; the radius is unchanged on every surface.** It stops the front tyres scrubbing at 15°, settles faster and cuts the excursion when grip drops.
8. **The tyre's slip curve: deferred to a follow-up spike (question 5).**
   - Box3D's tyre is an isotropic Coulomb cone with no friction callback that Goose exposes. A slip curve can only come from game code setting each tyre's friction each step.
   - That is an isotropic approximation. Skelly's tyre (`vehicleTyres.ts:36–56`) has separate longitudinal and lateral coefficients and peak slips, combined in a normalised ellipse.
   - **The ff4720e spike** used μ·clamp(s, 0.05, 1), where s is skelly's normalised combined slip.
     - At 72 km/h, the front slip rose from 0.3° to 10.3° at 0.66 g.
     - 0–100 km/h took 7.19 s, against 6.39 s unscheduled: 12.5 % slower.
     - It drifted −3.75°.
     - It spun at full pedal, even with the rear at 0.7, and on a held key at 72 km/h (side-slip −45°).
     - The floor-free μ·min(1, s) is unmeasured, and differs most at zero slip.
   - The spike becomes a follow-up task with a concrete kill criterion (PLAN, follow-up). D-RVOUF5ERZNJVVNK6 (wheel joints) stands. Superseding it still needs a reproduced failure of the wheel joint's envelope, and the spike failing does not show that.
   - D-LSGJGT7RDXZBPSIH is about sphere wheel geometry, not friction, and is untouched.
9. **Low range and the S5a/S5b split.** S5a keeps reading the typed `lowRange` as now, and owns the gearbox mechanism, its state transitions and the interface in approach 3. S5b owns the low-range selector and the in-air shift inhibit, both built on that interface after S5a merges. Low range is not an owner question.

### Gates
- **Rate.** Every gate runs on `scenario::the_games()`. W3.2 stays at both rates (D-2DG5BJ2GEKOAFV5T).
- **Fixtures.** "Uniform" means the scenario ground set to one course material's friction: asphalt_dry 0.9, asphalt_wet 0.55, loose_gravel 0.4, ice 0.12 (`content/course/surfaces.json`).
- **Course starts.** Gates on the course starts measure from where the car crosses onto the target material, not from spawn: the starts sit 60 m before it (`road.json:20–23`).
- **Lane bound.** A car in a 6 m lane with a 1.9 m track stays in it within ±2.05 m of the lane's centre line. That bound is used wherever a gate says "stays in its lane".
- **Mutation checks.** Each gate names one: a change of the mechanism that the gate must fail on.

**G1 Coast**
- **Scenario.** Uniform dry. The car rolls at 100 km/h with its wheels matched. The gear is seeded to the one the rule holds there (3rd); a scenario helper seeds a legal gear, since `car.gear` starts at 0 (`car.goose:64`). It settles 0.5 s.
- **Measures:**
  - deceleration averaged over 0.5–1.0 s against F(v)/m_eff, where F is rolling + drag + engine braking and m_eff = 1749 kg;
  - speed lost over 5 s against the same model integrated.
- **Contributions isolated by paired runs.** Each must be within ±10 % of its own prediction:
  - drag off and engine braking off: rolling alone, 0.147 m/s²;
  - drag on alone: +0.47 m/s²;
  - engine braking on alone, in 3rd;
  - throttle 0.3, where engine braking scales by 1 − throttle.
- **Bound from.** Skelly's RESISTANCE and brakingNm.
- **Mutation.** Drag removed; engine braking removed.

**G2 Gears**
- **Scenarios:**
  - a) full throttle from rest;
  - b) shift interruption on, then off;
  - c) a coast from 100 km/h;
  - d) full-pedal and handbrake stops from 100 km/h on dry and wet;
  - e) the car coming to rest after (d).
- **Bounds:**
  - a) the gears run 1→2→3→4 in order, each upshift within ±2 % of theory's speed for pullIn(g+1) = 1.05·pullIn(g);
  - b) the drive is cut for the typed `shiftSimSeconds` ± one step with interruption on, and for zero steps with it off;
  - c) the gear holds while the revs stay between idle and redline;
  - d) at every step the gear's redline speed is at least the planar road speed;
  - e) within 1 s of rest the gear is 1st;
  - f) with the inhibit set, no shift and no change of shift state for as long as it is set.
- **Bound from.** Skelly's rule and the typed vehicle.
- **Mutation.** Gear stuck in 5th, which fails (a) and (e); no interruption, which fails (b); the guard removed, which fails (d); the inhibit ignored, which fails (f).

**G3 0–100 km/h**
- **Scenario.** Uniform dry, full throttle from rest.
- **Bound.** Within ±3 % of `theory`'s step-wise integral. Hand-checked points at 30, 60 and 90 km/h.
- **The integral** takes the lesser of engine force and traction μ·m·g, where all four wheels drive. It uses the launch revs rule, the wheels' rotating inertia, drag, rolling resistance and the chosen shift interruption.
- **Why ±3 %.** It is under the 0.25 s shift's 3.5 % of 7 s, so a missing interruption fails this gate as well as G2(b).
- **Bound from.** The typed curve and ratios, and skelly's RESISTANCE.
- **Mutation.** Drag removed; traction ceiling ignored.

**G4 Straight line**
- **Scenario.** Uniform dry, production drivetrain, full throttle 9 s, then throttle 0.3 for 9 s.
- **Bound.** Accumulated heading and lateral displacement, both left positive. With the assist chosen: |heading| ≤ 0.25° and |x| ≤ 0.5 m at full throttle, and ≤ 0.05° at throttle 0.3.
- **Secondary bound.** |yaw rate| ≤ 0.01 rad/s after 1 s. Skelly's threshold is from a different raycast test, so it is not the gate.
- **Proof.** The equal split fails: −0.97° and −2.23 m.
- **With the budget chosen instead (question 1):** |heading| ≤ 1.2° and |x| ≤ 2.7 m, today's figure plus 25 %, as a regression guard.
- **Bound from.** The owner's tolerance.
- **Mutation.** Equal split while the assist is chosen.

**G4b Assist side effects** (only with the assist chosen)
- **Scenario.** Left tyres at 0.3 of grip; and a steady corner at 72 km/h.
- **Bound.** The split-grip heading is no more than 1.3× the equal split's (21 % worse measured). The steady corner's lateral acceleration is within 2 % of the equal split's.
- **Bound from.** The assist must not trade straight-line drift for worse handling elsewhere.

**G5 Dry stop**
- **Scenario.** Uniform dry, 100 km/h, full pedal, drag and engine braking on.
- **Bounds:**
  - **Rest.** A true rest (planar speed < 0.05 m/s held 0.5 s) before 10 s.
  - **Distance.** Path to rest within ±7 % of `theory`'s integral. The integral uses pedal torques over the radius, engine braking in the held gear, drag, rolling resistance and m_eff.
  - **Direction.** Maximum heading excursion ≤ 2°; maximum lateral displacement ≤ 1 m.
  - **No lock.** No wheel locks, with lock meaning surface speed < 0.1 × planar speed while above 2 m/s. At least 2 s of such samples are required.
- **Bound from.** The brake values and the override.
- **Mutation.** Skelly's 900/850 fails (165°).

**G6 Stop on each material**
- **Scenario.** Uniform wet and loose from 100 km/h, ice from 50 km/h; then the course's `s5a_brake_dry_100`, `s5a_brake_wet_100`, `s5a_brake_loose_100` and `s5a_brake_ice_50` starts.
- **Bounds, uniform runs:**
  - **Distance.** Within ±7 % of `theory`'s axle-limited model: each axle's force is min(pedal_axle / r, μ·N_axle(a)), with load transfer solved for a, plus drag, rolling resistance and engine braking. Where both axles saturate this gives a = μg.
  - **Direction.** Heading excursion ≤ 2°, lateral displacement ≤ 1 m.
- **Bounds, course runs:**
  - the car stays in its lane;
  - the distance past the material line is within ±10 % of the uniform run from the measured entry speed.
- **Bound from.** MIX_MULTIPLY (D-D6H3QNYNRVQ63EBN) and the brake values.
- **Mutation.** Ground friction ignored.

**G7 Cornering**
- **Scenario.** Uniform dry, wet, loose and ice at 36, 72 and 100 km/h. Speed held, the steer ramped until the plateau, then held 2 s.
- **Bound.** The plateau's 2 s mean lateral acceleration is at least the friction-circle share left after holding speed, less 0.05 for the tyre forces' direction off the lateral; at most 1.0 of μ·g. On dry at 100 km/h that floor is 0.946; the measured value is 0.92–0.98.
- **Course transitions are separate.** The R30 crossing of the wet stripe and the R45 crossing of the ice patch (`handling.json:79–82`):
  - lateral acceleration falls within 0.3 s to under the patch's μ·g + 0.05·g;
  - it returns to 0.9 of the dry plateau within 1 s of leaving;
  - nothing blows up;
  - no bound on spin: the owner judges it.
- **Bound from.** Coulomb's ceiling, μ·N per tyre.
- **Mutation.** Tyre friction halved.

**G8 Steering aid** (only with the aid chosen)
- **Scenario.** Uniform dry, wet and ice at 36, 72 and 100 km/h; a held key 4 s, then release. Plus dry to ice at 2.5 s, at 72 km/h. Each case is compared with unaided steer.
- **Bounds:**
  - maximum front slip ≤ window + 1°;
  - steady lateral acceleration ≥ 0.95 × unaided;
  - lateral acceleration at 1 s ≥ 0.95 × unaided;
  - settling after release ≤ unaided;
  - dry-to-ice peak side-slip ≤ 0.6 × unaided.
- **Bound from.** The aid's purpose and the unaided car.
- **Mutation.** Window 0, which barely steers and fails the lateral-acceleration bound; window at full lock, which fails the slip bound.

**G9 Lean**
- **Scenario.** Uniform dry at 72 km/h; steer held at commands for 0.1 g steps up to 0.6 g, 2 s each, turning left and right.
- **Bounds:**
  - roll, less the straight-line roll of the off-centre mass, within ±15 % of `theory::roll`, or ±0.1° under 0.3°;
  - roll rises with lateral acceleration at every step.
- **Bound from.** `theory::roll` (springs and anti-roll).
- **Mutation.** Anti-roll doubled.

**G10 Slip sweep (B-XOIRITSN4EDKGIRA)**
- **Scenario.** Uniform dry at 36, 72 and 100 km/h, on the final configuration. The steer is ramped slowly, and lateral acceleration, front and rear slip and side-slip are recorded.
- **Measures:**
  - progression: front slip at 90 % of peak divided by front slip at peak (Coulomb today: well under 1, measured as the baseline);
  - recovery: the settling time after release.
- **Bounds:**
  - lateral acceleration rises monotonically to the plateau;
  - the progression ratio and settling time are recorded as the baseline the follow-up spike must beat.
- **Bound from.** The measurement itself; it gates no feel.
- **Mutation.** None. It is a measurement gate.

## Alternatives considered
- **Centre the centre of mass in content.** +0.013°, but D-DU42U7DAXOV6LMZ7 keeps the real off-centre centre on purpose.
- **A yaw-damping steer aid against drift.** −0.37° at k = 2 s and −0.26° at k = 8 s. It treats the symptom, inside the car.
- **More sub-steps or stiffer contacts.** −0.70° and −1.19°.
- **Skelly's brakes plus ABS.** It keeps upstream parity, but needs a controller skelly lacks. It is the brake question's second option.
- **The gear from road speed alone.** It lies when the wheels spin at launch or on ice. Skelly's shaft-speed rule with a road-speed guard keeps both.
- **The steering aid in the car, through a command extension.** Device-independent, but it needs a revised D-F3G7J4PTL2L7V7IN. The car could not tell a key from a stick, and the input side already has feedback.
- **Slip-curve option A, cast wheels.** This supersedes D-RVOUF5ERZNJVVNK6 and needs that decision's failure reproduced first.
- **Slip-curve option B, joint wheels with near-zero friction and darg's own tyre impulses.** Explicit force at 240 Hz goes unstable at low speed, and it duplicates the contact solver.

## Risks & open questions
- **On wet and loose, full pedal locks every wheel** with any balance, so steering is lost while braking. Only ABS or pedal modulation changes that.
- **A sudden grip drop mid-corner spins the car**, with or without the aid. The aid halves the excursion.
- **The aid's 3° window is tuned to the Coulomb tyre.** It changes if the slip curve lands.
- **Top speed.** With drag, the hand estimate is about 186 km/h in 4th: 5th pulls less there, so the box holds 4th. The top-speed test derives the gear and speed from `theory` and needs a ground long enough to reach them.
- **J1's lip speed** (B-FT6UP4XCLR5DH2AK) falls once drag lands. S5b re-reads it.
- **Moving contact is S5c's.** Drag uses world velocity until S5c defines the air over a moving deck.

## For the owner
Only what the owner alone can judge. The recommended option comes first.

1. **How much straight-line drift is acceptable?**
   - Skelly's 4x4 drives each wheel of an axle equally. With darg's off-centre centre of mass, a 9 s full-throttle launch ends 0.97° and 2.23 m to the right. At part throttle it is 0.04°.
   - **(a) Recommended:** a darg assist that splits each axle's drive by wheel load. +0.11° and 0.21 m. A departure from skelly, and 21 % worse when one side has less grip.
   - (b) Keep skelly's equal split and accept a drift budget of about 1° per full-throttle launch.
   - (c) Centre the centre of mass (+0.013°), which drops the real off-centre centre.
2. **Braking: predictable stops or strict skelly parity?**
   - Skelly's 900/850 N·m per wheel locks the rear and turns the car 165° in a full stop from 100 km/h.
   - **(a) Recommended:** a darg override moving braking forward. Measured on dry, 1000/600 stops straight in 70.6 m with drag and engine braking (76.4 m without), and 900/595 in 75.0 m.
   - (b) Skelly's values plus ABS, later.
   - (c) Skelly's values and the spin.
   - On wet and loose every option locks all four wheels and slides straight.
3. **Vehicle character, and where you saw 80 km/h in 1st.**
   - The typed engine gives 0–100 km/h in 6.4 s today. Drag adds a little.
   - **(a) Recommended:** keep skelly's curve and judge it after drag and engine braking are in.
   - (b) A slower car, by asking skelly to change its curve (B-ESQVQ5ZIV47TI7JW).
   - Separately, the shift interruption: **(a) recommended**, a 0.25 s cut at each shift, taken from the vehicle's manual box, as a feel choice; or (b) instant shifts, as skelly's automatic.
   - And: when you saw 1st at about 80 km/h, were you accelerating, braking, or sliding?
4. **Steering help.**
   - The aid stops the front tyres scrubbing (15° → 3.4°) and settles the car faster. It does not let the car turn tighter: the limit is grip.
   - **(a) Recommended:** the aid on the keys; the stick steers raw.
   - (b) Both keys and stick.
   - (c) No aid; keep the speed-based share.
   - Must countersteer stay unrestricted? The aid always allows steering along the car's path, which is the countersteer that catches a slide, but not opposite lock beyond it.
5. **Is a progressive slide required for S5a's acceptance?**
   - Today's tyre grips to a hard ceiling with little warning.
   - **(a) Recommended:** defer it. S5a gates the lean (G9), measures the slip sweep (G10) as a baseline, and a follow-up spike tries a progressive tyre against it.
   - (b) Keep it in S5a's acceptance, which holds the slice open for the spike.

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
- **Steering, every surface.** A held key at 40, 70 and 100 km/h on dry, wet, gravel and ice:
  - Does the car still feel as if it ploughs?
  - Is the steering laggy or twitchy?
  - Can you catch a slide?
- **The limit.** On the skidpads: does grip end too suddenly?
- **Patches.** Crossing the wet stripe and the ice patch mid-turn: is the change readable and fair?
- **Lean.** Does the body lean progressively?
