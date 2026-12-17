# Design

Revised after replacing the rejected load-split assist with a per-axle differential (open default, locked mode; unit U-YBIF2NZT4IYC7AO6), answering astra's fifth review, and folding in the owner's S5a decisions. Skelly means commit 2fef84e1. Paths cite where a claim is checked. Everything runs at the game's step (240 Hz × 8 sub-steps, `scenario::the_games()`) with planar speed.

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
  - **Under acceleration (owner's report — not reproduced under uninterrupted acceleration).** Probed by `U-YBIF2NZT4IYC7AO6_first_gear_probe` across uninterrupted launches (dry 0.9, wet 0.55, loose 0.4, ice 0.12; half-throttle dry; steered dry and loose), brake/handbrake release into full throttle, and uneven ground/landings/interrupted contact (washboard ridges at 65 and 82 km/h, 0.45 m drop/landing at 82 km/h, 3 m pit + 0.15 m lip at 82 km/h), recording signed overlay speed, planar speed, instantaneous and 0.1 s acceleration, all four wheel speeds, contact, throttle/brake, and gear together:
    - **Tall gearing (plausible contributor):** skelly's `classic_4x4` uses `gearboxInline` (`[2.9, 1.9, 1.4, 1.0, 0.8]`) × `finalDrive = 3.5` with `redline = 5200 rpm` and `radius = 0.375 m`, putting 1st gear's **no-slip rolling equivalent of redline** at **72.43 km/h** (vs ~45–50 km/h on a traditional 4x4; this is a wheel-speed equivalent, not a mathematical bound on chassis speed, because `car::best_gear` selects from wheel spin before the physics step while `overlay.goose` displays chassis-forward speed afterward). At 1st-gear redline (3407 rpm in 2nd), interpolated 2nd-gear engine torque is approximately **390 N·m** (`389.8 × 1.9 = 740.7 N·m` vs `290 × 2.9 = 841.0 N·m`), so without engine braking `best_gear` holds 1st all the way to **72.0–72.1 km/h** on dry (`72.08`), wet (`72.05`), loose (`72.02`), and even half-throttle dry (`71.99 km/h`).
    - **Not reproduced under uninterrupted acceleration:** none of the flat launches or uneven-ground/airborne/landing cases (all reaching `min_gnd = 0` airborne) produced a single step in 1st above `72.43 km/h` (`max_v_ovr_in_1st = 72.09 / 72.16 km/h` on washboard; drop and pit at 82 km/h never entered 1st). On ice (`mu = 0.12`), today's Box3D spin motor caps wheel spin at `53.65 rad/s` (`5200 rpm`), so the car reaches `39.41 km/h` after 12 s in 1st — establishing sustained wheelspin, not the cause of an 80 km/h observation.
    - **Brake/handbrake release into throttle:** after the measured braking downshift at 87.9 km/h (or handbrake at 98.8 km/h), reapplying full throttle selects from the still-slow wheels, so 1st gear persists briefly under `throttle = 1.0` above `72.43 km/h`: `1 step` (`4.2 ms`, `v_ovr = 87.81 km/h`, `v_pln = 87.83 km/h`, `a_inst = −5.01 m/s²`, `a_01s = −5.27 m/s²`) on immediate brake release, `5 steps` (`20.8 ms`, `v_ovr = 85.90 → 85.61 km/h`, `a_inst = −5.14 → −4.85 m/s²`, `a_01s = −5.30 → −5.22 m/s²`) after +0.10 s of braking, and `1 step` (`4.2 ms`, `v_ovr = 98.75 km/h`, `a_inst = −4.38 m/s²`, `a_01s = −3.13 m/s²`) on immediate handbrake release. Acceleration remains negative throughout every 1st-gear step (`0` steps with positive `a_inst` or `a_01s`) and turns positive only after upshifting to 2nd.
    - The owner's 80 km/h observation therefore remains **not reproduced under uninterrupted acceleration**; tall gearing is retained as a plausible contributor, and the new overlay acceleration readout plus focus-loss pause will capture the exact state if it recurs on `s5a-feel`.
  - **Under braking and handbrake.** When the brakes slow the wheels, the spin drops and so does the gear. In a full-pedal stop from 100 km/h on dry, 1st shows at 87.9 km/h, 0.64 s in, while the slowest wheel's tread still turns at 0.48 of road speed: before any wheel locks (test). Under the handbrake 1st shows at 98.8 km/h (test); on wet at 97.4 km/h (probe).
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

**Mechanisms and defaults are separate.** Every darg mechanism below (per-axle differential, brake override, steering aid, shift interruption) is built and gated in both of its settings. The owner has decided the shipped defaults (see "Owner decisions" below):
- `vehicle.differential = "open"`;
- `vehicle.brake_scale = { front: 1.0, rear: 1.0 }` (skelly's 900/850 N·m with coupled shafts, tunable via `content/tuning.json`);
- `vehicle.shift_interruption = true` (skelly's 0.25 s open-clutch shift);
- `input.steering_aid = "keys"` (pipeline (a): aid on the keys with a 3° window, stick raw).

The gates use one **reference configuration** for cross-gate consistency:
- brake scale 1.111/0.706 (1000/600 N·m) for provisional uncoupled step 3 and as the override regression; once step 4 lands centre coupling, G5 and G6 also gate the shipped 1.0/1.0 (900/850 N·m) parity balance;
- open per-axle differential (`vehicle.differential = "open"`);
- shift interruption off for the parity baseline; G2 (b), G2 (g) and G3 gate it on (shipped) and off (and G2 (b′) gates it on);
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
   - **Darg addition 2, open-clutch shift interruption (decided: on by default) and anti-hunting recovery rule.**
     - **What skelly actually does (`2fef84e1`).** Checked `packages/engine/src/core/vehicleDriveline.ts:471–482,606–626,657–660,715–786` and `packages/mods/skelly.ground-vehicles/vehicles.jsonnet:66–71,1326`. Skelly **does** simulate an automatic clutch on manual-typed gearboxes (`shift: 'manual', shiftSimSeconds: 0.25, slipSimSeconds: 1.5`, which `classic_4x4_gearbox` uses): during a shift (`this.shifting > 0`, lasting `shiftSimSeconds = 0.25 s`), the clutch opens the drive completely and returns `{ revs: freeRevs(throttle), drive: 0, braking: 0 }`, where `freeRevs(throttle) = idle + throttle * (redline - idle)` (`vehicleDriveline.ts:657–660,777–781`). Both drive torque and engine braking are zero while the clutch is open. Skelly's manual box also slips the clutch below idle (stalling after `slipSimSeconds = 1.5 s`), whereas skelly's automatic box (`automaticIn`, `vehicleDriveline.ts:700–713`) raises revs to `launchRevs` under throttle, never stalls, and shifts in zero time.
     - **Darg's shift model (hybrid).** Because darg drives the classic 4x4 automatically (no manual shift keys or starter in S5a), a tuning switch `vehicle.shift_interruption` (shipped default `true`) applies skelly's open-clutch shift duration (`shiftSimSeconds = 0.25 s` from the typed manual vehicle, `vehicle.goose:391–396`) to each automatic shift: while shifting, the clutch is open so **both** drive torque and engine braking are zero (`T_drive = 0`, `T_eng_brake = 0`, `T_shaft = 0`) and displayed engine revs follow skelly's `freeRevs(|throttle|) = idle + |throttle| * (redline - idle)`.
     - **Why ice launches hunt without a recovery rule (probed by `U-YBIF2NZT4IYC7AO6_gearbox_probe`).** Opening the clutch for `0.25 s` after a 1→2 upshift on ice (`mu = 0.12`) lets tyre reaction decelerate the spinning wheels from `~71 km/h`-equiv down to `~45.5 km/h`-equiv (`~33.7 rad/s`). At that speed, `pullIn(1) > 1.05 · pullIn(2)` and the road-speed guard allows 1st while `v_planar < 72.43 km/h`, so the box immediately drops 2→1 and repeats: over a 15 s full-throttle ice launch, the unguarded rule hunts 1↔2 **25 times** (`25` up, `25` down), with only **2.43 s (16.2 %)** clutch-engaged time and reaching `40.71 km/h` (vs `47.24 km/h`, `100 %` clutch-engaged time with instant shifts); half-throttle hunts **18 times** (`39.0 %` clutch-engaged time); a rolling 55 km/h ice entry hunts **19 up / 18 down** (`7.3 %` clutch-engaged time, because the spinning wheels settle all the way back to road speed `55–57 km/h` during each 0.25 s open clutch).
     - **Anti-hunting recovery rule (under positive throttle only; empirical calibrations in `content/tuning.json`).** The four thresholds below are **empirical calibrations** — not derived physical limits or mechanism limits — so per `PILLARS.md` ("Content holds values, code holds mechanisms") they live in validated `content/tuning.json` under `vehicle.anti_hunting { wheelspin_ratio: 1.15, wheelspin_margin_ms: 1.0, post_upshift_hold_s: 0.5, wheelspin_inhibit_max_s: 2.0 }` (validated at load: `wheelspin_ratio >= 1.0`, the other three `>= 0.0`, partial-overridable via `--tuning-override`, copied onto `rig::Rig`, rebuilt on F5 reload). Two guards block spurious under-throttle downshifts (`g → g − 1`) without affecting upshifts or off-throttle below-idle downshifts (braking/coasting):
       1. **Bounded wheelspin downshift inhibit:** while `|thr| > 0`, `shift_left == 0`, and `downshift_hold == 0`, if the ordinary rule requests a downshift and mean driven wheel tread speed exceeds planar road speed by `v_wheel > wheelspin_ratio · v_planar + wheelspin_margin_ms` (`1.15 · v_planar + 1.0 m/s`), the guard vetoes the downshift and increments `wheelspin_veto_s += dt` while `wheelspin_veto_s < wheelspin_inhibit_max_s` (`2.0 s`). Once `wheelspin_veto_s >= wheelspin_inhibit_max_s`, the inhibit times out and permits the downshift on the first eligible step (setting `wheelspin_inhibit_max_s = 0.0` cleanly disables the wheelspin inhibit; no unbounded mode exists). `wheelspin_veto_s` resets to `0` whenever no downshift is vetoed by wheelspin, on any shift, on reset, and on reverse-latch edges. When all tyres are traction-limited on uniform ice, the wheelspin guard only needs `0.083 s` at half throttle (before wheels spin past the 2→3 crossover); bounding it at `2.0 s` prevents a stationary or low-speed car with spinning wheels on mixed ground (where mean driven-wheel overspeed does not prove every driven contact is traction-limited) from staying locked in a tall gear indefinitely.
       2. **Post-upshift downshift hold:** after any upshift, block under-throttle downshifts for `post_upshift_hold_s` (`0.5 s`) of engaged drive (`downshift_hold` decrements only while `shift_left == 0` and clears on reset and reverse-latch edges). This handles rolling low-grip entries where the open clutch lets spinning wheels slow all the way back to road speed before re-engagement.
       - **Deliberate kickdown trade-off:** dry kickdown when no upshift occurred within the last `post_upshift_hold_s` (`downshift_hold == 0`) is immediate (`50 km/h` in 3rd shifts `3→2→1` on step 1). Immediately after a partial-throttle upshift, however, the `0.5 s` hold deliberately delays under-throttle kickdown (preventing busy `1→2→1→2` hunting if a driver modulates throttle on low grip): at `thr = 0.3` (`1→2` at `63.5 km/h`), flooring the throttle holds 2nd while accelerating briskly to `69.8 km/h` (nearly at 1st's `72.43 km/h` redline, avoiding a fleeting downshift); at `thr = 0.2` (`1→2` at `54.2 km/h`), flooring the throttle holds 2nd for `0.5 s` of engaged drive and kicks down `2→1` on the first eligible step once `downshift_hold` reaches `0` (`60.8 km/h`).
       - **Scope limitation (recorded for S5b):** S5a does not simulate slopes, hill starts, or mud, and this automatic engine model does not stall; S5b must re-check `vehicle.anti_hunting` recovery on steep slopes and hill starts.
       - **Probed (`U-YBIF2NZT4IYC7AO6_gearbox_probe`):** with both guards active (`1.15`, `1.0 m/s`, `0.5 s`, `2.0 s` cap):
         - 15 s full-throttle ice launch: `1→2→3→4→5` (`4` up, `0` down), `13.98 s (93.2 %)` clutch-engaged time, `max_ws_veto_s = 0.0 s`, `end_v = 47.24 km/h` (instant-shift parity: `4` up, `0` down, `100.0 %`, `47.24 km/h`);
         - 15 s half-throttle ice launch: `1→2→3` (`2` up, `0` down), `14.49 s (96.6 %)` clutch-engaged time, `max_ws_veto_s = 0.083 s`, `end_v = 47.25 km/h` (instant-shift parity: `2` up, `0` down, `100.0 %`, `47.25 km/h`; hold-only without wheelspin inhibit still hunted 2↔3: `9` up / `8` down, `72.4 %` clutch-engaged time);
         - 10 s rolling 55 km/h ice entry (`thr = 1.0` / `0.5`): `4` up / `2` up, `0` down, `89.8 % / 94.9 %` clutch-engaged time (`end_g = 5 / 3`, `79.40 / 79.42 km/h`; instant-shift parity: `4` up / `2` up, `0` down, `100.0 %`, `79.71 / 79.75 km/h`);
         - recovery cases: steady dry kickdown (`50 km/h` in 3rd, `downshift_hold = 0`) shifts `3→2→1` on step 1; partial-throttle `0.3` / `0.2` upshift → immediate full throttle has `0` downshifts while `downshift_hold > 0`, with `0.2` kicking down `2→1` on the first eligible step (`0.504 s` engaged, `60.80 km/h`); ice launch (`1→5`) crossing onto dry `0.9` slab settles and returns `5→4→3→2→1` within `0.90 s` of dry entry (`end_v = 64.20 km/h`); low-speed restart in 5th with `downshift_hold = 0.5 s` holds until expiry and shifts `5→4` on the first eligible step (`t = 0.504 s`, step 121), continuing to 1st; stationary 5th-gear split-grip (`0.0/0.9`, `thr = 0.5`, `downshift_hold = 0.5 s`) downshifts `5→4` at `t = 2.504 s` (`0.5 s` hold + `2.0 s` wheelspin inhibit) instead of remaining in 5th indefinitely (`down = 0` unbounded).
     - A vehicle typed `Shift.Automatic` has no manual `shiftSimSeconds`, so for it the switch changes nothing: its shifts stay instant.
     - `vehicle.shift_interruption = false` (instant shifts, skelly automatic parity) remains tested as the parity setting.
   - **When the rules disagree:**
     - an inhibit holds everything;
     - a shift in progress finishes first;
     - then the over-rev guard vetoes any downshift it forbids, and (under positive throttle) the anti-hunting guards veto under-throttle downshifts within `post_upshift_hold_s` (`0.5 s` engaged) or while wheels are spinning above road speed up to `wheelspin_inhibit_max_s` (`2.0 s` engaged);
     - then the rule applies, one gear at a time;
     - each shift starts the open-clutch interruption anew, so with interruption on, a second shift waits for the first to end;
     - a downshift the guard blocked takes place on the first step on which the guard allows it and the rule still asks for it, after any shift in progress.
   - **Partial-throttle crossovers and full-throttle 1st.** Skelly's automatic rule with engine braking lowers partial-throttle 1→2 upshifts (**predicted** crossovers approximately `64.0 km/h` at 0.3 throttle and `54.5 km/h` at 0.2 throttle; `U-YBIF2NZT4IYC7AO6_gearbox_probe` measured wheel speeds `64.00` and `54.51 km/h`, planar `63.53` and `54.21 km/h`), breaks ice wheelspin sticking in 1st via `limiter_share` without hunting, and the over-rev guard prevents braking downshifts to 1st above `72.43 km/h`. Full-throttle 1st still ends at its `72.43 km/h` no-slip redline equivalent per skelly's typed ratios (`2.9 × 3.5`); shortening 1st gear is an upstream skelly vehicle-content change (`vehicles.jsonnet`), which the owner will judge on `s5a-feel`.
   - **Debug overlay (`src/overlay.goose`) and pause on unfocus (`src/darg.goose`).**
     - The overlay shows the gear held, the engine revs (including `freeRevs` during an open-clutch shift) and the shift state from the gearbox itself, not from the shaft's speed again (`overlay.goose:50–54`).
     - **Acceleration readout (in S5a):** `sim::Sim` computes fixed-step forward acceleration `(v_now - v_prev) / dt` on every step (cleared on create and reset) and maintains a short `0.1 s` moving mean (`sim::acceleration(s)`), so contact jitter does not flicker the display and D-F3G7J4PTL2L7V7IN is preserved (never reads the frame clock). `overlay::draw` adds an `accel` line in `m/s²` and `g` directly below `speed`.
     - **Pause on unfocus (in S5a):** `goose_gfx` already provides `gfx::focused()` and `gfx::EVENT_FOCUS_LOST` (with headless gfx starting focused and `gfx::inject_focus` available for tests). In `src/darg.goose:drive` (the host loop, outside `sim`), two subtleties of `goose_gfx` must be handled:
       1. **Freeze the displayed command:** `goose_gfx` explicitly releases held keys/buttons before `EVENT_FOCUS_LOST` (`gfx.goose:536–539`), so polling `devices::poll()` on the unfocused frame returns zero throttle/brake. The host loop therefore retains `last_stepped_cmd: command::Command` (the last command actually applied to a `sim::step` call, initialized to `command::IDLE`) and passes `last_stepped_cmd` to `overlay::draw` while paused/unfocused so the frozen overlay preserves the exact throttle, brake, handbrake and steer alongside the frozen speed, acceleration and gear.
       2. **Discard the resume-frame interval:** `gfx::delta_time()` reports the previous frame's duration (`gfx.goose:449`), so the first focused frame after an unfocused pause can carry the elapsed unfocused duration. Track `was_paused: bool` across frames: while `!scripted && !gfx::focused()`, skip `stepper::advance`, `sim::step`, and input smoothing (`bindings::to_command`), discard `gfx::delta_time()`, set `was_paused = true`, and draw the frozen scene with `last_stepped_cmd` and a `PAUSED (unfocused)` line in the overlay; on the first focused frame when `was_paused` is true, also discard `gfx::delta_time()` (feed `0.0` seconds to `stepper::advance` and input smoothing, then clear `was_paused = false`) so regaining focus never causes a catch-up step burst or a steering-smoothing jump. Scripted runs (`scripted == true`) ignore focus and remain unaffected.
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
5. **Driveline: unified engine output, typed centre coupling, and per-axle differential (`open` default, `locked` mode).**
   - **Skelly's driveline data (2fef84e1).** Skelly's `classic_4x4_transfer_case` couples the front and rear prop shafts with no centre differential (`packages/mods/skelly.ground-vehicles/vehicles.jsonnet:77–81,1327–1329`, `coupledHalves = { split: { front: 0.5, rear: 0.5 }, coupled: true }`, LT230 `lowRange = 3.32 / 1.22`; exported to `classic_4x4_golden.json:255–276` as `couplings: [[[0], [1]]]`, enforced by `packages/engine/src/core/vehicleDriveline.ts:933–948`). Both axles (`classic_4x4_front_axle`, `classic_4x4_rear_axle`) use `liveAxle` (`vehicles.jsonnet:55–61,1333–1334`) with open differentials and no limited-slip or lock (`vehicleDriveline.ts:98–102,282,820–822,947`: "Only wheel ends sharing an axle are divided by an open differential"). Darg already imports `Vehicle.outputs` and `Vehicle.coupled_legs` (`src/vehicle.goose:69–71,114–116`), but `src/rig.goose:162` and `src/car.goose:132–164` currently discard the coupling and give each wheel an independent Box3D spin motor.
   - **Switch and command boundary.** `vehicle.differential` in `tuning.json` takes `"open"` (default) or `"locked"`, validated at load, copied onto `rig::Rig`, and applied on F5 reload. Tests may also switch the field on a copied `rig::Rig` (and set explicit test-only bypass flags for isolated mutation checks). No driver control, key binding or `command::Command` field exists in S5a, preserving D-F3G7J4PTL2L7V7IN (the simulation never reads a device); driver lock control is harvested for S5b on the low-range pattern.
   - **Wheel seam (`wheel::Command` and `wheel::apply`) and car seam (`car::apply`).** Separate driveline torque from wheel brakes while keeping the wheel seam (D-RVOUF5ERZNJVVNK6), and pass the actual timestep `dt: f32` into `car::apply(car: Car&, c: Controls, dt: f32)` (`1.0 / s.tuning.step_hz` from `sim::step`, `s.config.step` from `scenario::step`) so the limiter, shift timer, and shaft couplings use the true step at every supported rate:
     - `wheel::Command` carries signed `drive_torque: f32` (N·m about the wheel's spin axis, positive forward), `brake_torque: f32` (≥ 0 N·m, Coulomb brake opposing spin), and `steer_angle: f32`.
     - `wheel::apply` sets Box3D's spin motor to `(spin_speed = 0, max_spin_torque = brake_torque)` for wheel brakes, and applies `drive_torque` as an equal-and-opposite continuous torque pair (`+drive_torque · spin_axis` on `w.body`, `−drive_torque · spin_axis` on `w.chassis`) via `physics::apply_torque`. Because Box3D integrates `sim->torque` across all 8 sub-steps (`solver.c:103,751`), the delivered driveline angular impulse over step `dt` is `drive_torque · dt` identically — avoiding `b3WheelJoint_GetSpinTorque`'s last-sub-step-only readout (`wheel_joint.c:306–310,663–668`), avoiding one-step feedback lag, and keeping wheel brakes active alongside engine braking and locked couplings.
   - **One signed engine output (reconciling G1, G5, G6).** Each step computes one signed gearbox output torque `T_shaft` from the coupled shaft speed `ω_shaft = ∑_c (drive_share_c · final_drive_c · ω_c)` (for the 4x4, `0.5 · (ω_prop_F + ω_prop_R)` where `ω_prop_a = 0.5 · (ω_L + ω_R) · fd_a`):
     - A wheel brake beats the throttle (`thr = 0` when `brake > 0` or `handbrake > 0`, `car.goose:21`), with engine braking still active. During an open-clutch shift interruption (`shifting > 0`), the clutch is open so **both** drive and engine braking are zero (`T_drive = 0`, `T_eng_brake = 0`, `T_shaft = 0`), matching skelly's `vehicleDriveline.ts:777–781`.
     - `T_drive_raw = |thr| · engine_torque(d, revs_drive) · ratio` (directed by `dir = sign(thr)`), scaled by the predictive redline limiter `limiter_share = clamp((ω_lim − dir·ω_shaft) · I_shaft_free / (T_drive_raw · dt), 0, 1)` where `ω_lim = (redline / RPM_PER_RAD_S) / ratio` and `I_shaft_free = ∑_{fd > 0} (n_wheels · I_w / fd²)` is the free-wheel shaft inertia. The denominator is guarded explicitly: if `T_drive_raw ≤ 0`, `headroom ≤ 0`, `I_shaft_free ≤ 0`, or `dt ≤ 0`, then `limiter_share = 0` (no division by zero on zero-drive rigs). This prevents engine drive from pushing the free-wheel shaft past `ω_lim` and cuts drive to zero once `dir · ω_shaft ≥ ω_lim`. **Approximation vs skelly:** at full throttle (`|thr| = 1`), darg's engine-braking term `(1 − |thr|) · brakingNm · rev_frac · ratio` is zero even above redline, so external overspeed (e.g. landing or downhill push) at full throttle is not opposed by engine braking; skelly's limiter (`vehicleDriveline.ts:805–825`) additionally blends closed-throttle overrun `(1 − passed) · overrun` on the rejected drive share, which darg omits for simplicity (cutting drive to zero without adding overrun drag under full throttle).
     - `T_eng_brake = −sign(ω_shaft) · (1 − |thr|) · brakingNm · rev_frac · ratio`, with `rev_frac = clamp((revs − idle)/(redline − idle), 0, 1)` (naturally zero below idle, active at partial throttle for G1 and under full pedal for G5/G6).
     - `T_shaft = dir · T_drive_raw · limiter_share + T_eng_brake`, distributed to legs as `T_prop[l] = T_shaft · leg[l].share`.
   - **Compliant torsional shaft coupling primitive (centre coupling and axle locks).** Unlike skelly's analytic raycast solver (`vehicleDriveline.ts:933–948`), which queries `turned(wheel, τ)` before committing torques and backs off any transfer that reverses shaft ordering, Box3D's 8-sub-step contact/joint solver is opaque to `car::apply`, which applies a zero-order-hold torque over `dt`. Both the typed centre coupling and locked per-axle differentials therefore use a **rate-adapted compliant torsional approximation** `Coupling { twist: f32, last_dw: f32, last_tau: f32, active: bool }` between two shafts `(ω_a, ω_b)` with reduced inertia `I_red`, target natural frequency `COUPLING_HZ = 15.0` Hz, discrete stability cap `OMEGA_DT_MAX = 0.40`, damping ratio `ζ = 1.0`, and saturation limit `τ_max` (named mechanism constants in `car.goose`):
     - **Rate-safe discrete stability at every supported `step_hz` (handling is not rate-equivalent).** `ω_n = min(2π · COUPLING_HZ, OMEGA_DT_MAX / dt)`, `K_i = I_red · ω_n²`, `K_p = 2 · I_red · ω_n`, `θ_max = τ_max / K_i`. For the unsaturated critically-damped (`ζ = 1`) explicit/symplectic pair, Jury's criterion requires `ω_n · dt < 2(√2 − 1) ≈ 0.8284` and `2ζ ω_n · dt < 1` keeps the damper non-overshooting. At 240 Hz (`dt = 1/240`), `ω_n = 2π · 15 = 94.25 rad/s` (`ω_n · dt = 0.3927`, `2 ω_n · dt = 0.7854`); at 60 Hz (`dt = 1/60`) and every lower `step_hz` accepted by `src/tuning.goose:84–86`, `ω_n = 0.40 / dt` (`24.0 rad/s = 3.82 Hz` at 60 Hz), keeping `ω_n · dt ≤ 0.40 < 0.8284` and `2 ω_n · dt ≤ 0.80 < 1.0` unconditionally. The lower-rate softening (`3.93×` lower `ω_n`, `15.4×` lower `K_i` at 60 Hz) together with Box3D's substep sensitivity means **handling is not rate-equivalent**: steady locked wheel speeds still converge and rear torque redistribution stays strong (`85.6–89.0 %`), but R30 locked corner radius rises from `41.11 m` at 240 Hz × 8 to `52.23 m` at 60 Hz × 4 (`open`: `30.57 m` → `31.66 m`), and 100 km/h dry stops drift `~22°` at 60 Hz × 4 (`3.4° / 2.5°` at 60 Hz × 8) vs `0.19°–0.24°` at 240 Hz × 8.
     - **Free-pair passivity bound vs estimated loaded-step work.** Before committing `τ`, the stored twist energy `E_prev = ½ K_i θ²` defines the exact free-pair passivity interval `W_free(τ) ≤ E_prev`: `rad = √(Δω² + 2 E_prev / I_red)`, `τ_lo = (I_red / dt)·(Δω − rad)`, `τ_hi = (I_red / dt)·(Δω + rad)`. The commanded torque `θ_pred = clamp(θ + ½ Δω·dt, −θ_max, θ_max)`, `τ = clamp(clamp(K_p·Δω + K_i·θ_pred, τ_lo, τ_hi), −τ_max, τ_max)` strictly proves `W_free + ΔE_twist ≤ 0` on every step for an unloaded pair, and conserves total torque identically (`(+τ) + (−τ) = 0`). After `physics::step`, `coupling_finish` updates `θ` from the trapezoidal `Δθ = ½(last_dw + Δω_now)·dt` with anti-windup clamp `|θ_next| ≤ min(θ_max, √(2·max(0, E_prev + last_tau·Δθ)/K_i))` on every completed step (including the final step in tests). For a **loaded** pair, `W_est = −last_tau · Δθ` is a trapezoidal zero-order-hold work estimate rather than a local passivity proof: the twist clamp guarantees `step_e = W_est + ΔE_twist ≤ 0` only when `W_est ≤ E_prev`. Whenever opaque mid-step contact, braking, or impact forces push `Δω_now` past the free-pair trajectory so `W_est > E_prev`, `step_e` can be positive — not only inside the pit-lip impact-response window (`+0.773 J` on 240 Hz centre at `k = 118` with `F_RL = 122.4 kN` landing; `+4.951 J` on 60 Hz rear lock at `k = 21` following `~75.6 kN` front-left pit-lip impact, involving different couplings and different events), but also during ordinary dry braking (`+0.0031 J` on 240 Hz 1000/600; `+0.0586 J` on 60 Hz 900/850). G4b therefore keeps free-pair passivity as a physical invariant and places loaded-scenario cumulative `E_net` and single-step `max_step_e` caps in its empirical numerical regression envelopes, restricting the elevated pit-traversal cap to a short, explicitly bounded pit-lip impact-response window with geometric and contact evidence.
     - **Reset.** `car::place` clears all `Coupling` state (`twist = 0`, `last_dw = 0`, `last_tau = 0`, `active = false`). Mechanical couplings are **never** disengaged by the brake pedal or handbrake.
   - **Typed centre coupling.** `rig::Rig` (`rig::couple`) copies `Vehicle.outputs` / `Vehicle.coupled_legs`, in the typed vehicle's order (the 4x4 lists the rear axle's output first, so the first shaft is the rear's and the coupling's positive torque goes to the rear shaft), as power-dual gain vectors `g[k][i] = (share_leg / share_output) · fd_leg / wheels_on_leg` (as in `vehicleDriveline.ts:955–963`). For each coupling (for the 4x4: front and rear prop shafts, `I_k = 1 / ∑_i(g[k][i]² / I_i) = 2·I_w / fd²`, `I_red_c = (I_0·I_1)/(I_0 + I_1)`, `CENTRE_MAX_TORQUE = 4000.0` N·m), the coupling transfers `+τ_c` to output 0 and `−τ_c` to output 1 (`T_prop_F + T_prop_R = T_shaft` identically). The centre mode `(ω_FL + ω_FR) − (ω_RL + ω_RR)` is orthogonal to the two axle lock modes `(ω_FL − ω_FR)` and `(ω_RL − ω_RR)`.
   - **Per-axle differential.** For each driven axle `a` (`T_axle = T_prop[a] · fd[a]`):
     - **Open mode (default):** `τ_L = τ_R = 0.5 · T_axle` identically across all 8 sub-steps, in forward, reverse, coasting, engine braking, and transitions onto/off split grip. Carrier speed `0.5·(ω_L + ω_R)` is limited through `ω_shaft` by the engine redline limiter.
     - **Locked mode:** applies the compliant torsional `Coupling` (`I_red = 0.5 · I_w`, `AXLE_LOCK_MAX_TORQUE = 4000.0` N·m) between `(ω_L, ω_R)`: `τ_L = 0.5 · T_axle + τ_lock`, `τ_R = 0.5 · T_axle − τ_lock` (`τ_L + τ_R = T_axle` identically), staying engaged under driving, coasting, engine braking, and wheel braking.
   - **State and where it lives.** `car::Car` holds `centre_couplings: Coupling[..MAX_COUPLINGS]` and `axle_locks: Coupling[2]` (front, rear), cleared on `car::place`.
   - **Measured** (probe `U-YBIF2NZT4IYC7AO6_diff_probe`, 240 Hz × 8 unless stated, uniform dry 0.9 unless stated; reproduced by `mise x -- /scratch/agent2/darg/U-YBIF2NZT4IYC7AO6/U-YBIF2NZT4IYC7AO6_diff_probe`):

     | Case | Independent (today) | Open diff + centre coupling | Locked diff + centre coupling |
     |---|---|---|---|
     | 9 s full throttle, hdg / x / max \|yr\| (>1 s) | −0.97°, −2.23 m, 0.0063 rad/s | −0.56°, −1.10 m, 0.0024 rad/s | −0.48°, −0.67 m, 0.0027 rad/s |
     | 9 s throttle 0.3, hdg / x / max \|yr\| (>1 s) | −0.039°, −0.009 m, 0.0004 rad/s | −0.039°, −0.009 m, 0.0004 rad/s | −0.002°, −0.005 m, 0.0006 rad/s |
     | L/R split 0.12 / 0.9 fwd, 0.5 s (on slabs: hdg / x) | +1.67°, +0.04 m | +0.57°, +0.01 m | +6.50°, +0.01 m |
     | L/R split 0.12 / 0.9 rev, 0.5 s (on slabs: hdg / x) | — | −0.21°, +0.005 m | −1.71°, +0.019 m |
     | L/R split 0.12 / 0.9 fwd, 5 s (z / v / hdg) | 25.2 m, 28.9 km/h, +47.2° | 20.1 m, 24.5 km/h, +0.24° | 18.9 m, 15.7 km/h, −31.7° (crossed seam) |
     | L/R split 0.0 / 0.9 fwd, 5 s (z / v / a_[3,5s]) | 17.9 m, 16.1 km/h, +0.0001 m/s² | 10.8 m, 9.30 km/h, −0.0034 m/s² | 18.8 m, 18.2 km/h, +0.0014 m/s² |
     | L/R split 0.3 / 0.9 fwd, 5 s (z / v / hdg) | 37.5 m, 49.4 km/h, +31.6° | 32.6 m, 43.4 km/h, −0.28° | 37.6 m, 36.2 km/h, +175.0° (crossed seam) |
     | Steady corner R30 at 36 km/h (R / U / ω_in:ω_out F) | 30.27 m, 0.03°, 26.02:27.34 | 30.57 m, 0.08°, 25.97:27.31 | 41.11 m, 1.30°, 26.81:26.81 |
     | Steady corner R30 at 46 km/h (R / U / ω_in:ω_out F) | 31.08 m, 0.16°, 33.30:34.96 | 31.35 m, 0.20°, 33.25:34.92 | 47.25 m, 1.76°, 34.29:34.29 |
     | Limit corner half-lock 72 km/h (R / a_lat / ω_in:ω_out F) | 60.15 m, 6.40 m/s², 53.65:52.63 | 60.04 m, 6.38 m/s², 53.43:52.42 | 62.21 m, 6.16 m/s², 53.14:53.14 |
     | Step cost (2160 steps, warmed up; indicative) | 259.3 μs/step | 255.3 μs/step (~0 %) | 256.8 μs/step (~0 %) |

     - **F/R split grip & overhang-then-rear-unloading (open diff, measured strictly within pre- and post-step slab window, seam `z = +0.8 m`, `max_z_r < 0.4 m`, `min_z_f > 1.2 m`, `on_slabs = true`; rear-loaded share gated by measured normal force `F_RL + F_RR > 100 N`):**

       | Case | Open diff (centre bypass) | Open diff + centre coupling (240 Hz) | Open diff + centre coupling (60 Hz) |
       |---|---|---|---|
       | F/R split 0.12 / 0.9 (~0.87 s, v / loaded rear share / Δω_p) | 8.59 km/h, 50.0 %, 765.4 rad/s | 13.27 km/h, 91.1 %, 6.19 max (0.02 end) | 13.16 km/h, 89.0 %, 25.89 max (0.76 end) |
       | F/R split 0.0 / 0.9 (~0.88–0.90 s, v / loaded rear share / Δω_p) | 6.96 km/h, 50.0 %, 986.7 rad/s | 13.24 km/h, 92.2 % (loaded 0.77 s; 91.5 % full), 7.23 max (0.01 end) | 12.02 km/h, 88.5 %, 31.23 max (1.20 end) |
       | Front overhang + rear unloading (0.40 s, v / loaded rear share / Δω_p) | 1.57 km/h, 50.0 %, 448.0 / 445.2 rad/s | 2.40 km/h, 91.1 % (loaded 0.36 s; 87.3 % full), 7.43 max (6.61 peak2 @ 0.317 s, 1.04 end) | 2.20 km/h, 95.0 % (loaded 0.30 s; 85.6 % full), 32.36 max (25.57 peak2 @ 0.333 s, 11.07 end) |

     - **Braking comparison at the complete planned configuration (probe: air drag + planned off-throttle gearbox seeded in 3rd + engine braking, dry 0.9 from 100 km/h):**

       | Balance | Rate | Coupled (path / max \|hdg\| / max \|x\| / lock / rest) | Centre bypass (path / max \|hdg\| / max \|x\| / lock / rest) |
       |---|---|---|---|
       | 900/850 (skelly parity) | 240 Hz × 8 | 65.10 m, 0.24°, 0.14 m, no lock, 4.95 s | 63.50 m, 164.7°, 6.62 m, RL @ 0.72 s, 4.64 s |
       | 1000/600 (reference) | 240 Hz × 8 | 70.58 m, 0.19°, 0.11 m, no lock, 5.22 s | 70.58 m, 0.19°, 0.10 m, no lock, 5.21 s |
       | 900/850 (skelly parity) | 60 Hz × 4 | 62.81 m, 22.2°, 3.67 m, no lock, 4.88 s | 63.13 m, 141.0°, 3.28 m, RL @ 0.87 s, 4.70 s |
       | 1000/600 (reference) | 60 Hz × 4 | 67.72 m, 22.4°, 5.03 m, no lock, 5.27 s | 67.51 m, 50.2°, 5.78 m, RL @ 2.92 s, 5.20 s |

       At 240 Hz × 8 (the game rate), centre coupling completely removes the 900/850 spin (`164.7°` → `0.24°`, no wheel locks) because the coupled transfer case transfers braking torque from the slowing rear shaft to the rolling front shaft before the rear wheels can lock alone. At 60 Hz × 4, rate-adapted gains keep the coupling stable (`max_prop_dw = 18.5 rad/s`, `e_net_c = −169.1 J`, `max_se_c = 0.059 J`, no locks, rest in 4.88 s), but the `~22°` and `3.7–5.0 m` drift on both balances are **not** straight stops — they come from Box3D's low-substep contact yaw drift from 100 km/h (doubling substeps to 60 Hz × 8 drops them to `3.4° / 2.5°` without changing coupling gains). G5's directional bounds therefore hold at the 240 Hz × 8 game rate.
   - **Why open still drifts −0.56° at full throttle (and why it fell from −0.98°).** With the real off-centre centre of mass (`x = −0.023 m`, D-DU42U7DAXOV6LMZ7), equal half-shaft torques do **not** imply equal tyre forces during wheelspin: wheel angular acceleration `I_w · α` consumes torque on the lighter wheel, and the off-centre mass and unequal lever arms are plausible contributors rather than a demonstrated complete explanation. Modelling the coupled front/rear shafts (which shifts drive torque to the heavier rear axle under pitch squat) and continuous 8-sub-step torques roughly halves the full-throttle open-diff drift from −0.97° / −2.23 m to −0.56° / −1.10 m (and −0.039° at throttle 0.3). Locking the axle diffs reduces it slightly further to −0.48° / −0.67 m at the cost of +35–51 % wider cornering radius and +1.2–1.6° understeer on dry asphalt.
6. **Brake balance: vehicle content + tunable override (decided: skelly 900/850 parity shipped, tunable).**
   - **Where brake torques are set (vehicle content, not code constants).** Base brake torques (`900 N·m` front, `850 N·m` rear per wheel; `1700 N·m` rear handbrake) are vehicle content in skelly's `packages/mods/skelly.ground-vehicles/vehicles.jsonnet:1333–1334` (`braked(1800)` on `classic_4x4_front_axle`, `braked(1700, 3400)` on `classic_4x4_rear_axle`), exported in `src/tests/fixtures/classic_4x4_golden.json:107–196` (`brake.torqueNewtonMetres`, `brake.handbrakeNewtonMetres`), parsed by `src/vehicle.goose:331–337,802–817` (`brakesOf`), and copied to `rig::Rig` (`src/rig.goose:161`).
   - **Live tunability.** `vehicle.brake_scale { front, rear }` in `content/tuning.json` (validated positive, partial-overridable via `--tuning-override`, applied by `rig::derive` and rebuilt on F5 reload) ships at `1.0 / 1.0` (skelly parity, `900/850 N·m`, which stops straight in `65.1 m, 0.24°, no lock` with the coupled transfer case at 240 Hz × 8). Both `1.0 / 1.0` and the `1.111 / 0.706` (`1000/600 N·m`) override remain gated.
   - The golden fixture and imported content stay as they are.
   - **Earlier uncoupled probe measurements on dry from 100 km/h (provisional, pre-step-4 independent motors; the 900/850 row without extras is also a test; see approach 5 above for the complete coupled-driveline comparison):**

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
7. **Steering to the grip, on the input side (decided: pipeline (a), keys assisted and stick raw).**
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
   - **Pipeline (a): keys assisted, stick raw** (decided shipped default). Two parts, added once:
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
   - **Countersteer.** The window is centred on the axle's course, so steering the wheels along the path, which catches a slide, is within reach while that course is within the mechanical lock. A course beyond the lock leaves the wheels at lock. Opposite lock beyond the course plus w is cut, and while the course stays more than w to one side, the wheels cannot cross to the other. Pipeline (a) (decided) keeps the stick raw so the stick retains unrestricted recovery.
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
8. **The tyre's slip curve: deferred to a follow-up backlog spike (decided).**
   - Box3D's tyre is an isotropic Coulomb cone with no friction callback that Goose exposes. A slip curve can only come from game code setting each tyre's friction each step.
   - That is an isotropic approximation. Skelly's tyre (`vehicleTyres.ts:36–56`) has separate longitudinal and lateral coefficients and peak slips, combined in a normalised ellipse.
   - **The ff4720e spike** (probe) used μ·clamp(s, 0.05, 1), where s is skelly's normalised combined slip.
     - At 72 km/h, the front slip rose from 0.3° to 10.3° at 0.66 g.
     - 0–100 km/h took 7.19 s, against 6.39 s unscheduled: 12.5 % slower.
     - It drifted −3.75°.
     - It spun at full pedal, even with the rear at 0.7, and on a held key at 72 km/h (side-slip −45°).
     - The floor-free μ·min(1, s) is unmeasured, and differs most at zero slip.
   - The spike's kill criterion and pass condition are in PLAN's follow-up. Its pass condition separates the gates every tyre must pass from the calibrations tuned to the Coulomb tyre (Gates, "Invariants, numerical envelopes, and calibrations").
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
  - rolling alone (drag and engine braking off): 0.142 m/s² predicted (248.2 N over the 1749.3 kg effective mass);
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
  - b′) partial-throttle upshift (`thr = 0.3` across 1→2 around 64 km/h, where engine braking is nonzero when engaged) and off-throttle downshift below idle with `shift_interruption` on, verifying engine braking disconnects during the open-clutch shift;
  - c) a coast from 100 km/h, from each of 2nd–5th;
  - d) full-pedal and handbrake stops from 100 km/h on dry and wet, from 2nd and 3rd, with skelly's 900/850 brakes (wheels slow; they lock on wet, under handbrake, or if uncoupled) and the reference 1000/600 brakes;
  - e) the car coming to rest after (d);
  - f) the inhibit set mid-run in (a) and (d);
  - g) **sustained ice launches (`mu = 0.12`) and anti-hunting recovery:**
    - ice matrix (run with `shift_interruption` both off and on): 15 s full throttle from rest, 15 s half throttle from rest, and 10 s rolling 55 km/h entry at full and half throttle;
    - steady-state dry kickdown (`50 km/h` in 3rd at full throttle, `downshift_hold = 0`);
    - partial-throttle upshift (`thr = 0.2` at `~54.5 km/h` and `thr = 0.3` at `~64.0 km/h`) followed immediately by full-throttle dry kickdown with `downshift_hold` active;
    - ice launch (`mu = 0.12`, full throttle) crossing onto restored dry grip (`mu = 0.9`);
    - low-speed restart at rest in 5th gear with a nonzero hold (`downshift_hold = 0.5 s`) at full throttle;
    - stationary split-grip (`0.0 / 0.9` L/R) in 5th gear with `downshift_hold = 0.5 s` and `thr = 0.5` (persistent spinning wheels) to test bounded wheelspin-inhibit recovery.
- **Bounds:**
  - a) the gears run 1→2→3→4 in order, each upshift within ±2 % of theory's speed for pullIn(g+1) = (1 + margin)·pullIn(g);
  - b) the clutch opens for the typed `shiftSimSeconds` ± one step with the interruption on (`T_drive = 0`, `T_eng_brake = 0`, `T_shaft = 0`, `revs = freeRevs(|throttle|)`), and for zero steps with it off;
  - b′) during the partial-throttle and off-throttle open-clutch shifts, `T_shaft = 0` (`T_eng_brake = 0`) on every shifting step (catching a failure to disconnect engine braking, which full-throttle (b) cannot detect because `(1 − thr) = 0`; probe measured `47.8 N·m` shaft torque when engine braking was left connected at `thr = 0.3`);
  - c) the gear holds while the revs stay between idle and redline;
  - d) at every step the gear's redline speed is at least the planar road speed;
  - d′) once the rule asks for a downshift the guard blocked, the downshift happens on the first step on which the guard allows it and the rule still asks for it, or at the end of a shift then in progress;
  - e) at rest the gear is 1st;
  - f) with the inhibit set, no shift and no change of shift state for as long as it is set;
  - g) **ice progression, clutch-engaged time, and bounded recovery:**
    - on every ice-launch case (both `shift_interruption` off and on): **0 gear reversals** (`downshifts = 0`), **≥ 85 % clutch-engaged time** (`shift_left == 0`; probed `100 %` off, `93.2 % / 96.6 % / 89.8 % / 94.9 %` on), and **meaningful upshift progression** derived from the demonstrated runs — full-throttle ice launches (`15 s` from rest and `10 s` rolling 55 km/h) reach at least **4th gear** (`upshifts >= 3`, `end_gear >= 4`; demonstrated `up = 4`, `end_g = 5`), and half-throttle ice launches reach at least **3rd gear** (`upshifts >= 2`, `end_gear >= 3`; demonstrated `up = 2`, `end_g = 3`);
    - on steady-state dry kickdown (`50 km/h` in 3rd, `downshift_hold = 0`): immediate `3→2→1` downshift starting on step 1;
    - on partial-throttle upshift followed immediately by full-throttle dry kickdown with `downshift_hold` active: **0 downshifts while `downshift_hold > 0`**, and on the `thr = 0.2` case (where 1st is still requested at hold expiry) a `2→1` kickdown on the **first eligible step** once `downshift_hold` reaches `0` (probed `0.504 s` engaged at `60.8 km/h`; on `thr = 0.3` the car accelerates in 2nd to `69.8 km/h` so no downshift is requested);
    - on ice launch followed by restored dry grip: upshifts on ice (`>= 4th`, demonstrated `5th`), then returns to **1st gear** within `1.5 s` of all wheels entering dry (probed `0.90 s`) and accelerates on dry;
    - on low-speed restart in 5th with `downshift_hold = 0.5 s`: holds while `downshift_hold > 0`, then downshifts `5→4` on the **first eligible step** once the timer expires (`t = 0.504 s`, step 121) and continues down to 1st;
    - on stationary split-grip (`0.0 / 0.9`) in 5th with spinning wheels: downshifts `5→4` on the **first eligible step** after `post_upshift_hold_s + wheelspin_inhibit_max_s` (`2.50 s`, probed `t = 2.504 s`), proving the wheelspin inhibit does not hold a tall gear indefinitely.
- **Bound from.** Skelly's rule, the typed vehicle, and the empirical anti-hunting calibrations in `content/tuning.json`.
- **Mutation.** Gear stuck in 5th, which fails (a) and (e); no interruption, which fails (b); engine braking left connected during an open-clutch shift, which fails (b′); the guard removed, which fails (d); a downshift deferred one step, which fails (d′); the inhibit ignored, which fails (f); anti-hunting recovery rule disabled, which fails (g) with `shift_interruption = true` (`25` reversals, `16.2 %` clutch-engaged time on full-throttle ice); wheelspin-specific upshift suppression (suppressing upshifts while `v_wheel > wheelspin_ratio · v_planar + wheelspin_margin_ms`), which passes dry (a) and has `0` reversals / `100 %` clutch-engaged time on ice, yet fails (g)'s upshift progression bound (`upshifts = 0`, `end_gear = 1`); unbounded wheelspin inhibit (`wheelspin_inhibit_max_s` ignored), which fails (g)'s split-grip stationary recovery (`0` downshifts in 6 s).

**G3 0–100 km/h**
- **Scenario.** Uniform dry, full throttle from rest, with the interruption off and then on.
- **Bound.** Within ±3 % of `theory`'s step-wise integral. Hand-checked points at 30, 60 and 90 km/h.
- **The integral** takes the lesser of engine force and traction μ·m·g, where all four wheels drive. It uses the launch revs rule, the wheels' rotating inertia, drag, rolling resistance and the shift interruption of the run.
- **The interruption.** G2 (b) is the gate that must catch a missing interruption. ±3 % does not guarantee G3 also fails on it, since model residuals can offset it; the coder runs that mutation against G3 too and records the result.
- **Bound from.** The typed curve and ratios, and skelly's RESISTANCE.
- **Mutation.** Drag removed; traction ceiling ignored.

**G4 Straight line (trajectory calibration, game rate 240 Hz × 8)**
- **Scenario.** Uniform dry, coupled driveline (`open`, the reference configuration and shipped default; and `locked`), at `scenario::the_games()` (240 Hz × 8). Two independent runs from rest in each mode: full throttle for 9 s; throttle 0.3 for 9 s.
- **Note on baseline.** `src/tests/baseline_tests.goose:173–174` (`drifts_under_full_throttle`) asserts signed lower bounds (`[-1.2, -0.75]` and `[-2.7, -1.8]`) for today's independent-motor reproduction; once PLAN step 4 replaces independent motors with the coupled driveline, that reproduction flips into G4's coupled-driveline calibration below.
- **Bound, open** (Coulomb-tyre calibration): |heading| ≤ 0.75° and |x| ≤ 1.4 m at full throttle (measured −0.56° and −1.10 m); |heading| ≤ 0.1° at throttle 0.3 (measured −0.039°).
- **Bound, locked** (Coulomb-tyre calibration): |heading| ≤ 0.65° and |x| ≤ 0.9 m at full throttle (measured −0.48° and −0.67 m); |heading| ≤ 0.05° at throttle 0.3 (measured −0.002°); locked full-throttle |heading| < open's and |x| < open's.
- **Secondary bound (measured).** |yaw rate| ≤ 0.01 rad/s after 1 s (measured 0.0024 rad/s open, 0.0027 rad/s locked at full throttle; ≤ 0.0007 rad/s at throttle 0.3). Skelly's threshold is from a different raycast test, so it is not the gate.
- **Bound from.** Measured by `U-YBIF2NZT4IYC7AO6_diff_probe` with the off-centre centre of mass (`x = −0.023 m`, D-DU42U7DAXOV6LMZ7) and Coulomb tyre.
- **Mutation.** Explicit axle-lock bypass (`lock_bypass = true`) against G4's locked bound: reproduces open's −0.56° / −1.10 m and fails |x| ≤ 0.9 m and |heading|_locked < |heading|_open.

**G4b Driveline: open diff, mechanical lock, and centre coupling**
Bounds are separated into three categories: (1) tyre- and rate-independent physical invariants, (2) numerical / rate-dependent coupling envelopes (depending on `dt`, rate-adapted `ω_n(dt)`, and Box3D contact sub-stepping; handling is not rate-equivalent), and (3) Coulomb-tyre scenario calibrations (game rate 240 Hz × 8 unless noted; re-derived for a new tyre):
- **Scenarios:**
  - 0) **Independent angular-impulse & limiter checks (both 240 Hz and 60 Hz):** (i) zero-gravity free-floating car with `open` diff (rolling resistance irrelevant off ground); (ii) airborne full-throttle forward (1st) and reverse; (iii) zero-drive rig (`drive_share = 0`, `final_drive = 0`).
  - a) **L/R split grip 0.12 / 0.9 (full throttle from rest, 5 s forward and 3 s reverse, 240 Hz):** two slabs meeting at `x = 0`, left on ice (0.12), right on dry (0.9), in `open` and `locked`.
  - b) **L/R zero-grip split 0.0 / 0.9 (full throttle from rest, 5 s, 240 Hz):** left on 0.0, right on 0.9, in `open` (tested first with `rolling_resistance = 0`, then with `0.015`) and `locked`.
  - c) **Transition onto and off split grip (open, 240 Hz):** dry 1 s → 0.12 / 0.9 for 1.5 s → dry 1.5 s at full throttle.
  - d) **F/R split grip (0.12 / 0.9 and 0.0 / 0.9) and front overhang followed by rear unloading (0.4 s), at both 240 Hz and 60 Hz:** front axle on low/zero grip or overhanging off the slab, rear axle initially on dry 0.9, in `open`. Slab seam at `z = +0.8 m`; measurement enforces the slab window strictly on **both pre-step and post-step** wheel positions (`z_FL, z_FR > seam + 0.4 m` and `z_RL, z_RR < seam − 0.4 m`), excluding any step whose post-step position crosses the margin and snapshotting accepted coupling-energy statistics (`E_net`, `max_step_e`) alongside speed, torque-share and position so rejected steps are never counted. Rear torque redistribution (`> 70 %`) is gated **only over the initial contiguous loaded interval** while the rear axle is demonstrably loaded by measured normal force (`F_RL + F_RR > 100 N`, stopping at first unloading; not position or `grounded` alone, because `grounded` can remain true with zero measured normal force). In the 0.4 s overhang run, the rear unloads mid-run (`F_RR → 0 N` at `0.313 s` at 240 Hz and `F_RL = F_RR = 0 N` at `0.317 s` at 60 Hz, `0.367 s` at 240 Hz), so the previously loaded centre coupling (~355 N·m) unwinds and creates a secondary mismatch transient (`6.61 rad/s` at 240 Hz while `T_shaft = 812 N·m`; `25.57 rad/s` at 60 Hz at `0.333 s`).
  - e) **Lock & coupling stress tests (locked, at both 240 Hz and 60 Hz; measuring front lock `f`, rear lock `r`, and centre coupling `c` on every completed step including the final step):** (i) split-grip full-pedal braking (0.12 / 0.9 from 60 km/h, 2 s — lock stays engaged under pedal); (ii) genuinely airborne wheels over a physical pit (`z ∈ [4.0, 6.5] m` under `x > 0` at 50 km/h, gating `!grounded` inside the pit's geometric extent `[4.0, 6.5] m` for both FL and RL and subsequent grounded post-pit recovery over the inclusive settling window `[2.0, 2.5] s` (`k + 1 >= pit_settle_at`) during coast; the elevated single-step ZOH caps are restricted to a `35 ms` / min-2-step pit-lip impact-response window, **retriggerable per qualifying contact**, triggered only when a left wheel is in the far-lip zone `z ∈ [6.0, 8.5] m` with contact impact evidence: `!prev_gnd && grounded` or `normal_force > 15 kN`, admitting zero steps in `[2.0, 2.5] s`; the one other exception is the 60 Hz centre coupling's step between two front-left hub positions both in `z ∈ [4.0, 4.5] m`, the pit's near edge, at most one step over `1e-2 J`, and that at most `5e-2 J`); (iii) reversal under contact (split-grip throttle → sudden grip swap + full brake); (iv) torque saturation (`lock_max_tau = 300 N·m` on 0.0 / 0.9 split, 1.5 s) followed by saturation release (grip restored + coast, 1.5 s — gated over the inclusive post-release settling window `[t_rel + 0.5 s, t_rel + 1.5 s]` (`rk + 1 >= win_start`), not the ordinary unsaturated lock-speed bound).
  - f) **Steady cornering on uniform dry (0.9):** constant steer for geometric R = 30 m at 36 km/h (10 m/s, ~0.34 g), speed held 5 s, averaged over the last 1 s, in `open` and `locked` (game rate 240 Hz × 8; also probed at 60 Hz × 4 to document rate non-equivalence: `R_open = 31.66 m`, `R_locked = 52.23 m`).
- **1. Physical invariant bounds (tyre-independent and rate-independent):**
  - **Angular-momentum & torque conservation (0, a, b, d, e, f):** on (0i) at both 240 Hz and 60 Hz, measured wheel angular momentum `I_w · Δω_w` matches `∫ τ_drive dt` within `1e-3 N·m·s` (measured `5.0e-6` / `5.9e-6`), measured `|L_FL − L_FR| ≤ 1e-3 N·m·s` (measured `0.0`), and total system angular momentum `L_chassis + L_orbital + ∑ L_wheels` (computing orbital `L` about the chassis COM using world velocities `v_i`, since total linear momentum is zero from rest in 0g) is conserved within `0.1 %` (measured `−0.00020` / `−0.000037` on `68.60 N·m·s`, `< 0.0003 %`). On every step, `τ_L + τ_R = T_axle` and `T_prop_F + T_prop_R = T_shaft` identically. On (b) open with `rolling_resistance = 0`, `|∫ τ_FL dt − I_w · ω_FL| ≤ 0.5 N·m·s` (measured `836.545` vs `836.540`, diff `0.0052 N·m·s`); with `rr = 0.015`, `∫ τ_FL dt > I_w · ω_FL` (dissipative: `945.90` vs `836.34`, not presented as a `rr·N·r·dt` reconciliation).
  - **Equal open torque (a, b, c, d):** commanded open half-shaft torques satisfy `|τ_L − τ_R| = 0` identically across split grip, transitions, reverse, and F/R split.
  - **Proven free-pair passivity & discrete stability:** the pre-step interval `[τ_lo, τ_hi]` + post-step twist energy clamp strictly guarantees `W_free(τ) + ΔE_twist ≤ 0` on every step for an unloaded pair, with `ω_n · dt ≤ 0.40 < 2(√2 − 1)` at every supported `step_hz`. (Loaded-scenario estimated cumulative work `E_net` and single-step ZOH residuals are empirical regression checks in section 2, not local passivity proofs.)
  - **Actual shaft & carrier speeds through limiting, airborne and reverse, plus zero-drive guard (0, at 240 Hz and 60 Hz):** on (0ii) airborne forward and reverse, measured `|ω_shaft| ≤ ω_lim + 0.5 rad/s` and per-axle carrier `|0.5·(ω_L + ω_R)| ≤ ω_lim_carrier + 0.5 rad/s` (measured `187.78` vs `187.77` fwd, `209.45` vs `209.44` rev at both 240 Hz and 60 Hz); on (0iii) zero-drive rig, `T_shaft = 0` with no NaN or division by zero at both rates.
  - **Mechanical engagement, actual crossing, and qualitative recovery & kinematics (a, b, c, e, f):** couplings stay engaged under wheel brakes (e i) and clear only on reset; on (c) transition off split grip, the open differential recovers without latch-up and speed climbs (`25.7 → 55.3 km/h`); on (a, b) at `t = 0.5 s` while tyres stay on slabs (`x_FL, x_RL > 0`, `x_FR, x_RR < 0`), `heading_locked > heading_open` forward and `heading_locked < heading_open` reverse; on (e ii) both FL and RL actually become airborne inside `z ∈ [4.0, 6.5] m`, re-contact ground past the pit (`end_gnd = true`), and recover post-pit; on (e iv) saturation release recovers toward zero mismatch; on (f) steady cornering window, `open` has `ω_out > ω_in` on both axles and `locked` holds left and right wheels together.
- **2. Numerical / rate-dependent coupling envelopes (empirical regression envelopes across all three couplings `f, r, c` including the final step, and strictly snapshotted within the slab window for `d`; depend on `dt`, rate-adapted `ω_n(dt)`, and Box3D contact sub-stepping):**
  - **Rate-independent numerical endpoint tolerances:** transition off split grip (c) recovers to `|ω_L − ω_R| < 1 rad/s` (`0.09 rad/s`); steady cornering (f) locked-window holds `|ω_L − ω_R| ≤ 0.5 rad/s` (`< 0.001 rad/s`).
  - **Loaded-scenario cumulative estimated work (regression check, not a local passivity proof):** `E_net = ∑ W_est + E_twist ≤ 1e-2 J` on all three couplings (`f, r, c`) across `e i–iv`, `d` (strictly snapshotted within the slab window: `−26.3` to `−60.1 J` at 240 Hz, `−509.8` to `−984.6 J` at 60 Hz), and dry braking (probe: `−3.37` to `−169.1 J`; gate, the whole run including the last step, the centre coupling: `−2.8` and `−3.7 J` at 240 Hz, `−140.0` and `−100.4 J` at 60 Hz, the locks `0` as the axles are open).
  - **240 Hz × 8 (`ω_n = 94.25 rad/s`):**
    - split braking (e i): `max |Δω_f|, |Δω_r|, |Δω_c| ≤ 4.0 rad/s` (measured `2.41, 1.53, 3.94`; the probe's `2.02, 1.88, 1.16` had engine braking, which PLAN step 5 adds, when the bound's margin returns);
    - airborne pit (e ii): sampled airborne counts `≥ 5` steps inside `z ∈ [4.0, 6.5] m` for both FL and RL (`38 / 40`; the probe's `35 / 35`), `max |Δω_f| ≤ 16.0`, `max |Δω_r| ≤ 10.0` and `max |Δω_c| ≤ 30.0 rad/s` (`12.82, 6.46, 23.19`; the probe's `5.10, 7.70, 13.21` came from a pit of a depth and lip this document did not record, so the gate's pit is a void: the ground ends at `z = 4 m`, the right half resumes at once and the left half at `6.5 m`, flush), inclusive post-pit settling window `[2.0, 2.5] s` (`k + 1 >= pit_settle_at`) `max |Δω| ≤ 0.5 rad/s` (gate: `0.000217, 0.000225, 0.000763`; an earlier pit's, historical: `0.037, 0.001, 0.071`) and `end |Δω| ≤ 0.5 rad/s` (gate: `8.8e-5, 1.7e-4, 1.4e-4`; the earlier pit's, historical: `0.022, 0.001, 0.065`);
    - contact reversal (e iii): `max |Δω_f|, |Δω_r| ≤ 8.0 rad/s`, `max |Δω_c| ≤ 5.0 rad/s` (`3.72, 5.18, 2.34`);
    - saturation + release (e iv, `300 N·m` cap, `358` sat steps per axle, `175.4 / 175.6 rad/s` during cap): inclusive post-release settling window `[t_rel + 0.5 s, t_rel + 1.5 s]` (`rk + 1 >= win_start`) holds `max |Δω_f|, |Δω_r|, |Δω_c| ≤ 0.5 rad/s` throughout (measured `0.0038, 0.0035, 0.0049`; settled below `0.5 rad/s` after `0.25, 0.25, 0.03 s`; end `0.0004, 0.0009, 0.0029` — measured no post-settling rebound);
    - F/R split (d, strict slab window): `max |Δω_c| ≤ 15 rad/s` (`6.19–7.23`) and `end |Δω_c| ≤ 2.0 rad/s` (`0.01–0.02`); front overhang followed by rear unloading (`0.4 s`, empirical scenario regression envelope — initial peak `7.43 rad/s`, settles to `0.13 rad/s`, then rear-right normal force drops to `0 N` around `0.313 s` while `T_shaft` is still `812 N·m`, causing the loaded coupling to unwind to a secondary peak of `6.61 rad/s` at `0.317 s` before full rear unload at `0.367 s` and `1.04 rad/s` at `0.40 s`): `max |Δω_c| ≤ 15 rad/s` (`7.43`) and `end |Δω_c| ≤ 2.5 rad/s` (`1.04`);
    - single-step ZOH estimated work residual (empirical regression envelopes): `max_step_e ≤ 1e-2 J` on non-impact stress & F/R scenarios (`e i, e iii, e iv, d`, probe `≤ 7.5e-6 J`) and 240 Hz dry braking (probe: `3.4e-6 J` on 900/850, `3.1e-3 J` on 1000/600; gate, the whole run including the last step: `1.9e-6 J` and `6.8e-4 J`); on pit crossing (`e ii`), `max_step_e ≤ 1.0 J` restricted strictly to the bounded `35 ms` pit-lip impact-response window, and `≤ 1e-2 J` on every other step. Probe: `33` qualifying steps, `0` in `[2.0, 2.5] s`, a single event `+0.773 J` on centre at `k = 118` with `rl_land = true`, `F_RL = 122.4 kN`, `z_RL = 6.30 m`, and no ordinary step above `9.9e-5 J`. Gate (its void pit): `38` steps in the window, `0` in `[2.0, 2.5] s`, both left wheels grounded on every step of it; inside the window `(0.454, 0.279, 2.4e-7) J`, the ordinary steps `(1.9e-3, 6.3e-9, 9.9e-4) J`, and the steps between two hub positions in the near edge (`z = 4.0` to `4.5 m`) `(3.6e-4, −5.7e-5, 9.1e-4) J`, all under `1e-2 J`.
  - **60 Hz × 4 (`ω_n = 0.40/dt = 24.0 rad/s`, `3.82 Hz`):**
    - split braking (e i): `max |Δω_f|, |Δω_r| ≤ 12.0 rad/s` and `max |Δω_c| ≤ 15.0 rad/s` (`8.95, 6.78, 12.59`; the probe's `8.83, 6.84, 6.95` had engine braking in a held gear, which the car has only from PLAN step 5; that engine braking is what takes the centre's difference down is the hypothesis, not an established cause, and step 5 restores the `12.0` bound for the centre);
    - airborne pit (e ii): sampled airborne counts `≥ 5` steps inside `z ∈ [4.0, 6.5] m` for both FL and RL (`9 / 11`; the probe's `8 / 9`), `max |Δω_f|, |Δω_r| ≤ 30.0 rad/s`, `max |Δω_c| ≤ 45.0 rad/s` (`2.69, 1.32, 3.76`; the probe's `11.80, 22.29, 38.11`), inclusive post-pit settling window `[2.0, 2.5] s` (`k + 1 >= pit_settle_at`) `max |Δω| ≤ 0.5 rad/s` (gate: `0.0673, 0.0654, 0.00693`; an earlier pit's, historical: `0.0778, 0.0772, 0.1901`) and `end |Δω| ≤ 0.5 rad/s` (gate: `0.0087, 0.0080, 0.0014`; the earlier pit's, historical: `0.062, 0.051, 0.031`);
    - contact reversal (e iii): `max |Δω_f|, |Δω_r| ≤ 35.0 rad/s`, `max |Δω_c| ≤ 15.0 rad/s` (`21.25, 29.38, 9.56`);
    - saturation + release (e iv, `88` sat steps per axle, `166.1 / 166.2 rad/s` during cap): inclusive post-release settling window `[t_rel + 0.5 s, t_rel + 1.5 s]` (`rk + 1 >= win_start`) holds `max |Δω_f|, |Δω_r|, |Δω_c| ≤ 1.0 rad/s` throughout (measured `0.7128, 0.7046, 0.6362`; settled below `1.0 rad/s` after `0.32, 0.20, 0.32 s`; end `0.037, 0.036, 0.102` — measured no post-settling rebound);
    - F/R split (d, strict slab window): `max |Δω_c| ≤ 35 rad/s` (`25.89–31.23`) and `end |Δω_c| ≤ 2.0 rad/s` (`0.76–1.20`); front overhang followed by rear unloading (`0.4 s`, empirical scenario regression envelope — initial peak `32.36 rad/s` at `0.05 s`, settles to `0.76 rad/s` by `0.25 s`, then rear normal forces drop to `0 / 0 N` at `0.317 s` while the loaded centre coupling transfers `~355 N·m`, unwinding to a secondary peak of `25.57 rad/s` at `0.333 s` and `11.07 rad/s` at `0.40 s`): `max |Δω_c| ≤ 40 rad/s` (`32.36`) and `end |Δω_c| ≤ 15 rad/s` / `≤ 0.5 × peak` (`11.07 = 0.34 × peak`, vs `445.2` bypassed);
    - single-step ZOH estimated work residual (empirical regression envelopes): `max_step_e ≤ 1e-2 J` on non-impact stress & F/R scenarios (`e i, e iii, e iv, d`, measured `≈ 4.54e-5 J` max on `5a` front lock, `≤ 4.6e-5 J`); `max_step_e ≤ 0.1 J` on 60 Hz dry braking (probe: `+0.0586 J` on 900/850, `4.5e-7 J` on 1000/600; gate, the whole run including the last step: `0.0497 J` and `9.5e-7 J`); on pit crossing (`e ii`), `max_step_e ≤ 6.0 J` restricted strictly to the bounded `35 ms` / min-2-step pit-lip impact-response window (`4` qualifying steps total, `0` in `[2.0, 2.5] s`; single event `+4.951 J` on rear lock at `k = 21`, immediately following the `k = 20` `~75.6 kN` front-left pit-lip impact at `z_FL ∈ [6.0, 8.5] m`), and `≤ 1e-2 J` on every other step, bar one evidenced event: the centre coupling's step with the front left hub from `z = 4.104` to `4.333 m` (both ends in `4.0` to `4.5 m`, an edge event of this pit and no lip impact), at most one such step and bounded at `5e-2 J`, for that coupling at this rate only; the step before it (`3.875` to `4.104 m`, `2.9e-11 J`) has no allowance. Probe: `4` qualifying steps, `0` in `[2.0, 2.5] s`; the ordinary steps `≤ 1.2e-5 J`. Gate (its void pit): `6` steps in the window, `0` in `[2.0, 2.5] s`, `(0, 6e-8, 0.024) J` inside it, ordinary steps `(5.3e-3, 4.8e-7, 1.9e-9) J`, and between two hub positions at the near edge `(−2.6e-2, −1.1e-2, 4.28e-2) J`, one step over `1e-2 J`.
- **3. Scenario calibrations (Coulomb tyre; game rate 240 Hz × 8 unless noted; re-derived for a new tyre):**
  - (a, b at `t = 0.5 s` on slabs, 240 Hz × 8): forward `open` `|heading| ≤ 1.5°` (`+0.57°` / `+0.70°`), forward `locked` `heading ≥ +3.0°` (`+6.50°` / `+8.75°`); reverse `open` `|heading| ≤ 1.5°` (`−0.21°`), reverse `locked` `heading ≤ −1.0°` (`−1.71°`).
  - (a, open at 5 s forward, 240 Hz × 8): `|heading| ≤ 2°`, `|x| ≤ 0.5 m` (measured `+0.24°`, `0.14 m`).
  - (b, open `rr = 0.015`, 240 Hz × 8): post-spin-up acceleration over `[3.0, 5.0] s` satisfies `a_[3,5s] ≤ 0.05 m/s²` (measured `−0.0034 m/s²`).
  - (d, F/R split & front overhang while strictly on slabs AND rear axle demonstrably loaded by measured normal force `F_RL + F_RR > 100 N`, 240 Hz and 60 Hz): gripping rear axle receives `> 70 %` of total shaft torque (`91.1–92.2 %` at 240 Hz, `88.5–95.0 %` at 60 Hz, vs `50.0 %` bypassed).
  - (f, R30 @ 36 km/h, **game rate 240 Hz × 8 only**): `open` `ω_out ≥ 1.03 · ω_in` on both axles (`+5.2 %`), `R ∈ [28.5, 31.5] m` (`30.57 m`), `U ≤ 0.2°` (`0.08°`); `locked` `R_locked ≥ 1.20 · R_open` (`41.11 m`, `+34.5 %`) and `U ≥ 0.8°` (`1.30°`).
- **Bound from.** Conservation of angular momentum and torque, rate-safe Jury stability and free-pair passivity of the compliant torsional coupling, rate-adapted ZOH envelopes, and Coulomb-tyre calibrations measured by `U-YBIF2NZT4IYC7AO6_diff_probe`.
- **Isolated mutations (run against the full reference drivetrain):**
  - open torque asymmetry alone (`35 / 65` axle split with centre coupling and carrier limiter intact) against (a) open: fails `|τ_L − τ_R| = 0` and forward initial heading (`+2.22°` vs `≤ 1.5°`, `+15.4°` at 5 s);
  - centre coupling bypassed (`centre_bypass = true`) against (d): fails prop-shaft speed error (`445–987 rad/s` vs `≤ 15 / 35 / 40 rad/s`, including the separate 60 Hz front-overhang `≤ 40 rad/s` peak envelope) and rear-loaded torque share (`50.0 %` vs `> 70 %`);
  - axle lock bypassed (`lock_bypass = true`, no division by zero) against (a, f) locked: fails `|ω_L − ω_R|` (`353.6 rad/s` on split grip, `1.34 rad/s` on R30) and forward initial heading (`+0.57°` vs `≥ +3.0°`).

**G5 Dry stop**
- **Scenario.** Uniform dry, 100 km/h, full pedal, drag and engine braking on, planned off-throttle gearbox (seeded 3rd), reference brakes (`1000/600`).
- **Bounds:**
  - **Rest** before 10 s.
  - **Distance.** Path to rest within ±7 % of `theory`'s integral. The integral uses pedal torques over the radius, engine braking in the held gear, drag, rolling resistance and m_eff.
  - **Direction.** Maximum heading excursion ≤ 2°; maximum lateral displacement ≤ 1 m.
  - **No lock.** No wheel locks (Lock, above). The run must give at least 2 s of lock samples per wheel; fewer fails the gate.
- **The parity regression.** Skelly's 900/850 without centre coupling keeps its pre-step-4 baseline reproduction; once PLAN step 4 lands the coupled front/rear shafts, 900/850 stops straight (`0.24°`, `65.1 m`, no lock at complete configuration at the 240 Hz × 8 game rate, probe) and the parity regression verifies that coupled straight stop alongside the reference brakes (and verifies stable non-locking braking at 60 Hz × 4 without applying the game-rate directional bounds, which miss at 60 Hz × 4 due to Box3D low-substep contact drift).
- **Bound from.** The brake values, the centre coupling, and the override.
- **Mutation.** Centre coupling bypassed (`centre_bypass = true`) under skelly's 900/850 parity brakes, which fails direction (`164.7°`) and no-lock (RL locks at 0.72 s); brake scale ignored under uncoupled operation (PLAN step 3 provisional); no lock samples taken, which fails the sample count.

**G6 Stop on each material**
- **Scenario.** Reference brakes, drag and engine braking on. Uniform wet and loose from 100 km/h, ice from 50 km/h; then the course's `s5a_brake_dry_100`, `s5a_brake_wet_100`, `s5a_brake_loose_100` and `s5a_brake_ice_50` starts.
- **The force balance** `theory` integrates, step by step (accounting for the coupled centre transfer case):
  - each axle's uncoupled demand is `D_axle = (pedal torque + its share of engine braking + its rolling resistance) / r`, and its traction limit is `L_axle = μ·N_axle(a)`;
  - because the front and rear prop shafts are coupled, any excess demand on a saturating axle (`excess_r = max(0, D_r − L_r)`, `excess_f = max(0, D_f − L_f)`) transfers to the other axle up to the centre coupling's tyre-force cap `T_c_cap = CENTRE_MAX_TORQUE · fd / r`: `F_f = min(D_f + min(excess_r, T_c_cap), L_f)` and `F_r = min(D_r + min(excess_f, T_c_cap), L_r)`. Engine braking and rolling resistance act through the tyres, so a saturated axle transmits nothing beyond `L_axle`. For 1000/600 on dry (neither axle saturates), `excess_f = excess_r = 0`; on wet, loose and ice (both axles saturate), `F_f + F_r = μ·(N_f + N_r) = μ·m·g` regardless of transfer; for 900/850 on dry (rear alone would saturate), the model captures the transferred front braking force;
  - N_axle(a) carries the load transfer for the deceleration a, solved with it;
  - drag acts on the body, outside the tyres, and adds to the decelerating force whether or not the wheels lock;
  - m_eff counts a wheel's rotating inertia only while it rolls; a locked axle's wheels add nothing.
  - **Domain of the reference** (`theory::try_stop`; `theory::stop` is the checked form that aborts on a rejection). Engine braking turns with the shaft speed `ω_shaft` of §5's "One signed engine output", which depends on which wheels roll; so the engine's torque depends on the lock state, and the lock state on the engine's torque. The transition between engine braking and a locked wheel is hysteretic (a wheel that locks takes the engine's load with it and then stays locked at a speed it would not have locked at), so a quasi-static reference has no unique answer there. The reference covers exactly:
    1. **engine off**, any lock state;
    2. **engine on, all rolling** at every step, the shaft at road speed (`ω_shaft = v / r · fd`, which §5's weighted mean gives with every driven wheel rolling), where the balance is continuous with one root (G5's comparison);
    3. **engine on, both axles saturated by the pedal alone**: at a step where the engine-off balance has both axles locked, the tyres already give `μ·m·g` and the engine's torque adds nothing, and with both axles sliding the shaft is stopped, so there is no transition; the step is the engine-off integral. The saturation precondition is checked at every step, and the engine-on balance agrees with the engine-off one there (tested);
    Everything else is rejected, never integrated: an axle over its grip while the pedal alone does not saturate both (one axle saturated, engine on), and a stop that does not come to rest within `MAX_STEPS` steps. G6's engine-braking scenarios (wet and loose from 100 km/h, ice from 50 km/h, reference brakes) fall in case 3: their stops are the engine-off integrals (87.312, 117.742 and 99.284 m). `theory`'s tests integrate them with the 5,000 N reference cap on the coupling, and the figures are the same with the physical cap the car's coupling is limited to (`theory::centre_force_cap`, `CENTRE_MAX_TORQUE` through the shaft's gains over the tyre's radius, 37,333 N), since both axles are saturated by the pedal alone and the transfer never reaches either cap.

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

**Invariants, numerical envelopes, and calibrations.** A different tyre (the deferred slip-curve spike) must pass the physical invariants as they stand; numerical coupling envelopes depend on `dt`, rate-adapted `ω_n(dt)` and Box3D contact sub-stepping; tyre-dependent calibrations were tuned to the Coulomb tyre (at the 240 Hz × 8 game rate unless noted — handling is not rate-equivalent) and are re-derived from a new tyre's measured curve before they gate it.
- **Physical invariants (tyre- and rate-independent):** G1–G3; G4b's physical invariants (0g wheel/chassis angular-impulse conservation with world-velocity orbital `L`, per-step torque conservation, `rr = 0` impulse balance, equal open torque, proven free-pair passivity and discrete stability, airborne/reverse shaft and carrier speed limiting and zero-drive guard at 240 and 60 Hz, mechanical engagement under brakes, qualitative split-grip direction on slabs, qualitative cornering wheel-speed kinematics, actual pit crossing and qualitative post-pit / saturation-release recovery); G5 and G6 rest, lane, and no-lock (G5 directional bounds are game-rate 240 Hz × 8); G7's ceiling and the transitions' entry, exit and finiteness; G8's invariant bounds, its grip-drop bound, its countersteer case and its input cases except their slip limit; G9; G10's detection and its no-fall bound.
- **Numerical / rate-dependent coupling envelopes (empirical regression envelopes):** G4b's sampled pit-airborne counts, numerical endpoint and inclusive post-release/post-pit settling-window tolerances (transition `< 1 rad/s`, steady locked `≤ 0.5 rad/s`, post-pit `[2.0, 2.5] s` and post-release `[t_rel + 0.5 s, t_rel + 1.5 s]`), contact-dependent peak speed mismatches across `f, r, c` (split braking, airborne pit, contact reversal, F/R split, front-overhang-then-rear-unloading scenario envelopes), and loaded-scenario estimated coupling work (`E_net ≤ 1e-2 J` cumulative regression check; single-step ZOH residuals `≤ 1e-2 J` non-impact stress/F/R/240 Hz braking, `≤ 0.1 J` 60 Hz dry braking, and `≤ 1.0 J` at 240 Hz / `≤ 6.0 J` at 60 Hz restricted strictly to the bounded `35 ms` / min-2-step pit-lip impact-response window with geometric and contact evidence).
- **Tyre-dependent & game-rate calibrations:** G4's straight-line drift budgets (game rate 240 Hz × 8); G4b's Coulomb-tyre scenario calibrations (forward/reverse 0.5 s split-grip heading magnitudes, 5 s open split-grip endpoint, `rr = 0.015` `a_[3,5s]`, and R30 `ω_out ≥ 1.03 · ω_in`, radius widening, and understeer — all game-rate 240 Hz × 8 only; plus F/R `> 70 %` rear torque-share threshold at 240 and 60 Hz); G5's game-rate directional bounds (`≤ 2°`, `≤ 1 m` at 240 Hz × 8; 60 Hz × 4 drifts `~22°` from low-substep contact); the aid's 3° window and G8's 5° slip limit, for the held keys and the stick alone (the new tyre peaks near 10°); G7's friction-circle floor and its empirical 0.10 μ·g allowance; G5 and G6's ±7 % distance model, which assumes Coulomb saturation.

## Alternatives considered
- **Load-split torque assist.** Split each axle's drive by static wheel load (+0.11° straight, +26.7° on 0.3 split grip). Rejected by the owner in favour of a realistic per-axle differential (open default, locked mode).
- **Centre the centre of mass in content.** +0.013°, but D-DU42U7DAXOV6LMZ7 keeps the real off-centre centre on purpose; this would reverse that decision.
- **A yaw-damping steer aid against drift.** −0.37° at k = 2 s and −0.26° at k = 8 s. It treats the symptom, inside the car.
- **More sub-steps or stiffer contacts.** −0.70° and −1.19°.
- **Skelly's brakes plus ABS.** It keeps upstream parity and adds low-grip steering under full pedal, but needs a controller skelly lacks. It is a separate low-grip steering decision, not needed to cure the coupled dry stop.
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
- **Slopes and hill starts are S5b's.** S5a does not simulate slopes, hill starts, or mud, and its automatic engine model does not stall. S5b must re-check `vehicle.anti_hunting` recovery on steep slopes and hill starts.
- **Moving contact is S5c's.** Drag uses world velocity until S5c defines the air over a moving deck.

## Owner decisions (s5-decisions sheet — closed)
All S5a design questions have been answered by the owner; no design question remains open.

1. **Braking: skelly's 900/850 parity with coupled shafts, kept tunable.**
   - Shipped default: `vehicle.brake_scale = { front: 1.0, rear: 1.0 }` (`900/850 N·m`, stopping straight in `65.1 m, 0.24°, no lock` at 240 Hz × 8 with the coupled transfer case). Base brake torques are vehicle content (`vehicles.jsonnet:1333–1334` → `classic_4x4_golden.json:107–196` → `src/vehicle.goose:331–337,802–817` → `src/rig.goose:161`), and `vehicle.brake_scale` in `content/tuning.json` (live F5 reload, `--tuning-override`) keeps the balance tunable without editing code or vehicle content. ABS stays out of S5a (backlog).
2. **Engine: keep skelly's curve; judge again on `s5a-feel`.**
   - Skelly's `classic_4x4` torque curve and ratios stay unchanged in S5a; the owner will re-judge acceleration and gearing after air drag, engine braking, and the new gearbox land.
3. **Shifts: skelly's 0.25 s open-clutch shift (`vehicle.shift_interruption = true`).**
   - Skelly simulates an automatic clutch on manual-typed gearboxes (`vehicleDriveline.ts:471–482,657–660,777–781`): during a `0.25 s` shift, the clutch opens completely (`drive = 0`, `braking = 0`, `revs = freeRevs(|throttle|)`). Darg adopts this exact open-clutch shift by default (`shift_interruption = true`), keeping instant shifts (`false`) tested for parity.
4. **1st gear at ~80 km/h while accelerating: not reproduced under uninterrupted acceleration; overlay acceleration readout + pause on unfocus added to S5a.**
   - Probed (`U-YBIF2NZT4IYC7AO6_first_gear_probe`): `classic_4x4`'s no-slip 1st-gear redline equivalent is `72.43 km/h` (`2.9 × 3.5`, `5200 rpm`, `0.375 m`), and today's `best_gear` holds 1st to `72.0–72.1 km/h` even at half throttle (plausible contributor); neither flat launches nor uneven-ground/airborne/landing cases reproduced 1st above `72.43 km/h`, and brake/handbrake release into full throttle holds 1st briefly (`4.2–20.8 ms` at `85.6–98.7 km/h`) only while acceleration is still negative (`−4.4` to `−5.3 m/s²`). S5a's gearbox lowers partial-throttle upshifts (predicted ~64.0 / 54.5 km/h at 0.3 / 0.2 throttle), breaks ice wheelspin sticking without hunting (via the bounded wheelspin downshift guard + 0.5 s post-upshift hold in `content/tuning.json`), and prevents braking downshifts to 1st above `72.43 km/h`; full-throttle 1st still ends at `72.43 km/h` per skelly's typed ratios (any shorter 1st is an upstream skelly content change, judged on `s5a-feel`).
   - **Readouts & pause on unfocus (in S5a):** `overlay.goose` gains a fixed-step `0.1 s`-smoothed `accel` line (`m/s²` and `g`), and `darg.goose` pauses the simulation when `!scripted && !gfx::focused()` — freezing the overlay on `last_stepped_cmd` (because `goose_gfx` releases held keys before `EVENT_FOCUS_LOST`), discarding both unfocused and first-focused-frame `delta_time()`, and showing `PAUSED (unfocused)` — so the owner can capture exact readouts.
5. **Steering aid: keys assisted (pipeline (a)), stick raw (`input.steering_aid = "keys"`).**
   - Shipped default: 3° window on keys, raw unsmoothed stick. Both `"off"` (parity) and `"both"` (pipeline (b)) stay gated by G8.
6. **Progressive slide: deferred to backlog.**
   - S5a closes on the Coulomb tyre with lean gated by G9 and grip/slide measured by G10 as the follow-up baseline; the slip-curve tyre spike is recorded as a backlog item at harvest.
7. **Driveline (previously closed):** open per-axle differential (`vehicle.differential = "open"`) with skelly's typed centre coupling; locked mode built and gated.

### Next feel check (s5a-feel)
Judge against the build and tuning named on the sheet (using the overlay's speed/accel/gear/rpm readout and pause-on-unfocus to capture anything unexpected):
- **Coast.** Lift off at 100 km/h. Does the car slow as a heavy 4x4 should? Is the engine braking present but gentle?
- **Gears.**
  - Does the gear shown ever disagree with the speed, under braking, the handbrake or a slide?
  - Are the 0.25 s open-clutch shifts felt as you want?
  - At full throttle, 1st ends at its `72.43 km/h` no-slip redline equivalent by skelly's ratios (partial throttle shifts earlier). Does that 1st gear feel too tall, warranting an upstream skelly ratio change? If 1st ever appears near 80 km/h while accelerating, pause by unfocusing and capture the overlay.
- **Power.** Does 0–100 km/h suit the car you want once drag and engine braking are in?
- **Straight line.** At full throttle, is any drift left acceptable?
- **Braking.**
  - A full stop from 100 km/h on dry (900/850 coupled), wet and loose: is it straight, is the distance believable, and is the loss of steering on wet acceptable?
- **Reverse.** From rest, does holding the brake back the car away steadily, and does releasing it stop that?
- **Steering, every surface.** A held key (aided) and stick (raw) at 40, 70 and 100 km/h on dry, wet, gravel and ice:
  - Does the car still feel as if it ploughs?
  - Is the steering laggy or twitchy?
  - Can you catch a slide?
- **The limit.** On the skidpads: does grip end too suddenly?
- **Patches.** Crossing the wet stripe and the ice patch mid-turn: is the change readable and fair?
- **Lean.** Does the body lean progressively?
