# Plan

Each step is a coherent commit, or a short run of them, by a Sonnet coder, reviewed by an Opus reviewer. Every gate runs on `scenario::the_games()`. Each step lists the mutation checks that must make its gates fail; the coder runs each one once, by hand, and records the result in STATE.md's Evidence.

The mechanisms land in the order their gates need them: drag, the brake override and the per-axle differential come before the gearbox, so the gearbox's gates run in the full reference configuration (DESIGN, Approach). A gate that runs before its whole configuration exists runs with the provisional setting its step names, and the step that completes the configuration reruns it; no step is asked to pass a gate that needs a later mechanism. The owner has decided all shipped defaults (DESIGN, "Owner decisions"): steps 1–8 build and gate each mechanism in both its parity/override and shipped settings, and step 9 finalises the shipped defaults (`differential = "open"`, `brake_scale = 1.0/1.0`, `shift_interruption = true`, `steering_aid = "keys"`) and records the decisions.

## Steps
- [x] **1. Baselines and helpers, before behaviour changes.**
  - **Helpers.** `scenario`: seed a legal gear for a rolling start; a uniform-material config; hold speed (DESIGN's held-speed controller on planar speed, failing a run that leaves ±2 %); true rest; run the bindings and `sim::controls` at a given frame rate against the step. `motion`: planar path length, lateral excursion, heading excursion, per-wheel lock samples (DESIGN's lock definition), front axle course, projected wheel slip angle, moving mean, peak and plateau detection with its end conditions. Each gets a helper test.
  - **Theory.** `theory` gains:
    - rolling + drag + engine-braking deceleration;
    - the traction-limited 0–100 km/h integral with launch revs, rotating inertia and shift interruption;
    - G6's axle force balance, with drag outside the tyres and m_eff by rolling axle;
    - the friction-circle cornering floor with the held-speed force;
    - the frontal area from fitting boxes;
    - the drag-limited top gear and speed.

    Each is checked against hand-worked values.
  - **Baselines.** `src/tests/baseline_tests.goose` already holds the reproductions. This step moves its lock, rest and slip measures onto the shared helpers; its corners keep their own signed-speed controller as reproductions. Each later step turns its reproduction into its gate, or keeps it as the parity regression.
- [x] **2. Air drag.**
  - The rig derives frontal area from the typed vehicle's fitting boxes. The car applies drag at the centre of mass against the full velocity, with `vehicle_tuning`'s Cd and ρ.
  - Proof: G1's rolling-alone and drag contributions in G1's provisional form, without a seeded gear or the inhibit, which step 5 brings (engine braking waits for it too; step 5 reruns G1 in full); top speed equals `theory`'s derived gear and speed within ±5 % (predicted 4th, about 186 km/h); the coast baseline flips into G1's rolling-alone run.
  - Mutation: drag removed.
- [x] **3. Brake override.**
  - `vehicle.brake_scale { front, rear }` in tuning: validated positive, refusals in `tuning_tests`, applied by the rig. Shipped default 1 and 1, skelly parity.
  - G5 in the reference brakes, provisional: engine braking does not exist yet, so `theory` and the run leave it out; step 5 reruns G5 with it. The spin baseline stays as the parity regression (rear-first lock, then the turn).
  - W3.2 stays at both rates and is re-derived for the scale.
  - Proof: G5 (provisional); tuning validation and partial override tests; a reload with a new scale rebuilds the car with it.
  - Mutation: scale ignored; skelly's 900/850 against G5 (provisional uncoupled mutation before step 4 lands centre coupling); no lock samples.
- [x] **4. Driveline: unified torque/brake seam, typed centre coupling, and per-axle differential.**
  - `wheel::Command` separates signed `drive_torque` (applied via equal-and-opposite `physics::apply_torque` on wheel and chassis across all 8 sub-steps) from `brake_torque` (Box3D spin motor at speed 0). `car::apply(car: Car&, c: Controls, dt: f32)` takes the real timestep (`1.0 / s.tuning.step_hz` from `sim::step`, `s.config.step` from `scenario::step`).
  - `rig::Rig` copies skelly's typed `Vehicle.outputs` / `Vehicle.coupled_legs` as power-dual gain vectors. `vehicle.differential` in tuning (`"open"` | `"locked"`, validated at load, shipped default `"open"`), copied onto `rig::Rig`, rebuilt on F5 reload. No driver control or `command::Command` field in S5a (D-F3G7J4PTL2L7V7IN).
  - `car::Car` computes one signed gearbox output torque (with the predictive free-wheel-inertia redline limiter and explicit zero-drive denominator guard; engine braking joins in step 5), applies the rate-adapted compliant torsional `Coupling` primitive (`COUPLING_HZ = 15.0` Hz, `OMEGA_DT_MAX = 0.40`, `ω_n = min(2π·15, 0.40/dt)` safe at 240 Hz, 60 Hz and all lower supported `step_hz`, pre-step free-pair passivity interval `[τ_lo, τ_hi]` + post-step trapezoidal update on every completed step including the last) for each typed centre coupling and (in `locked` mode) each driven axle. Couplings stay engaged under wheel brakes and clear only on `car::place`.
  - Validation, partial override, F5 reload and reset tests. The drift baseline (`baseline_tests::drifts_under_full_throttle`, which asserted signed bounds for independent motors) flips into G4's coupled-driveline calibration; the 900/850 parity stop and W3.2 full-pedal lock expectation update for the coupled transfer case (with G5's failing mutation updated to `centre_bypass = true` under 900/850).
  - G4 (game-rate 240 Hz × 8 calibration, with measured yaw rate ≤ 0.01 rad/s after 1 s) and G4b, separating (1) physical invariants (independent 0g wheel/chassis angular impulse with world-velocity orbital `L` at 240 & 60 Hz, per-step torque conservation, `rr = 0` impulse balance, equal open torque across split grip/transitions/reverse, airborne/reverse limiter & zero-drive guard at 240 & 60 Hz, proven free-pair passivity and discrete stability, mechanical engagement under brakes, qualitative split-grip direction on slabs, qualitative cornering kinematics, actual geometric pit crossing & qualitative post-pit / saturation-release recovery), (2) numerical/rate-dependent coupling envelopes (empirical regression envelopes across all three couplings `f/r/c`: sampled pit-airborne counts, numerical endpoint and inclusive settling-window tolerances including post-release `[t_rel + 0.5 s, t_rel + 1.5 s]` (`rk + 1 >= win_start`) and post-pit `[2.0, 2.5] s` (`k + 1 >= pit_settle_at`), contact-dependent peak speed mismatches, strict pre- & post-step F/R slab window with snapshotted coupling energy, front-overhang-then-rear-unloading scenario envelopes, loaded-scenario cumulative `E_net ≤ 1e-2 J`, and single-step ZOH estimated work residuals with elevated pit-traversal caps restricted strictly to the bounded `35 ms` / min-2-step pit-lip impact-response window with geometric `z ∈ [6.0, 8.5] m` and contact evidence `!prev_gnd && grounded` or `normal_force > 15 kN`, admitting zero steps in `[2.0, 2.5] s`; handling is not rate-equivalent), and (3) Coulomb-tyre/game-rate calibrations (`a_[3,5s]`, split-grip headings, R30 `ω_out ≥ 1.03 · ω_in` and radius widening at 240 Hz × 8; F/R `> 70 %` rear share at 240 & 60 Hz gated strictly while the rear axle is demonstrably loaded by measured normal force `F_RL + F_RR > 100 N`), provisional on redline-aware `best_gear`; step 5 reruns them with the new gearbox and engine braking.
  - Isolated mutations against the full reference drivetrain: open torque asymmetry (`35 / 65` axle split) against G4b (a) open; centre coupling bypass (`centre_bypass = true`) against G4b (d) and G5 900/850 parity; explicit axle-lock bypass (`lock_bypass = true`, no division by zero) against G4 locked and G4b (a, f) locked.
- [x] **5. Gearbox, engine braking, and overlay readouts.** The owner's answers of 2026-12-17 settle four bounds: the 60 Hz F/R peak with no front grip (36 rad/s; the launch revs exceed 35), the 240 Hz front lock's impact step (3 J; engine braking raises it), the zero-grip acceleration window (4 to 5 s; the shift interruption leaves the free wheel winding up until 3.4 s) and the 60 Hz split-braking centre bound (15 rad/s kept). The owner's answer of 2026-12-17 (`fr-shifting-end`, approve-4) bounds the shifting drivetrain's 60 Hz F/R end difference at 4 rad/s, the first upshift's re-engagement transient; see STATE, Step 5 fix round 4.
  - Brake torque, curve, and the typed shift (manual time, or automatic margin) pass from the typed vehicle through the rig. `vehicle_tuning` gains the 0.05 bench margin as a stand-in citing `spikeWorld.ts:69–80`, the fallback for a manual-typed vehicle only. Tuning gains `vehicle.shift_interruption` (shipped default `true`; parity setting `false` stays tested) and `vehicle.anti_hunting { wheelspin_ratio: 1.15, wheelspin_margin_ms: 1.0, post_upshift_hold_s: 0.5, wheelspin_inhibit_max_s: 2.0 }` (empirical calibrations placed in validated `content/tuning.json` per `PILLARS.md`, partial-overridable, copied onto `rig::Rig`, rebuilt on F5 reload).
  - The gearbox becomes its own state: held gear, shift state, inhibit, post-upshift downshift hold, and bounded wheelspin-veto timer. It runs skelly's automatic rule with pullIn and the limiter, the over-rev guard on planar road speed, skelly's open-clutch shift (`T_drive = 0`, `T_eng_brake = 0`, `T_shaft = 0`, `revs = freeRevs(|throttle|)` for `shiftSimSeconds = 0.25 s` when `shift_interruption` is on), the anti-hunting recovery rule (bounded wheelspin downshift inhibit `v_wheel > wheelspin_ratio · v_planar + wheelspin_margin_ms` capped at `wheelspin_inhibit_max_s` and `post_upshift_hold_s` engaged hold, under positive throttle only, with the deliberate post-upshift kickdown trade-off documented in DESIGN), and the precedence in DESIGN approach 3. A reset puts it in 1st, idle, inhibit, hold and wheelspin-veto timer cleared.
  - The interface S5b builds on (read the gear, the shift state and the inhibit; set the inhibit) is public and tested.
  - **Restores what step 4 loosened:** `g4b_tests`'s 60 Hz split-braking bound for the centre coupling goes from 15 back to 12 rad/s, and the pit's near-edge allowance (0.05 J for the centre at 60 Hz) and the void pit are re-read. Engine braking taking the centre's difference down is the hypothesis; if the rerun does not bear it out, the bound and its cause are raised with the owner.
  - **Overlay acceleration readout and pause on unfocus:** `sim::Sim` tracks a `0.1 s` moving mean of fixed-step forward acceleration (`sim::acceleration(s)`, cleared on create and reset, never reading the frame clock). `src/overlay.goose` displays `accel` in `m/s²` and `g` directly below `speed`, alongside the gearbox's held gear, revs (including `freeRevs` during a shift), and shift state. `src/darg.goose:drive` pauses stepping and input smoothing when `!scripted && !gfx::focused()`, retains `last_stepped_cmd` (the last command actually applied to `sim::step`) for the frozen overlay (because `goose_gfx` releases held keys before `EVENT_FOCUS_LOST`), discards both unfocused and first-focused-frame `gfx::delta_time()` (preventing a step burst or steering-smoothing jump on resume), and shows `PAUSED (unfocused)` in the overlay; scripted runs remain unaffected.
  - **Tests owned here:**
    - `shift_interruption` and `vehicle.anti_hunting`: validation refuses a non-boolean, `wheelspin_ratio < 1.0`, or negative margins/timers; partial overrides set each key alone; F5 reload rebuilds the car with them; a reset mid-shift leaves the gearbox idle in 1st with hold and wheelspin-veto timers cleared;
    - preserve the complete probe matrix in the implementation tests: `0.2`- and `0.3`-throttle partial-throttle shifts, hold-only vs combined anti-hunting comparison, the full `shift_interruption = false` and `true` ice matrix (from rest and rolling 55 km/h at full and half throttle), and all G2(g) recovery cases (steady dry kickdown, partial-throttle upshift → immediate full-throttle dry kickdown with hold active, ice launch → restored dry grip, low-speed restart in 5th with nonzero hold, and stationary split-grip spinning bounded recovery);
    - a typed `Shift.Automatic { margin }` vehicle shifts at its own margin, and the interruption leaves its shifts instant;
    - the overlay shows the held gear, the gearbox's revs (including `freeRevs` during an open-clutch shift), the shift state, and the `0.1 s`-smoothed fixed-step acceleration;
    - `sim::acceleration` tracks known constant acceleration and resets to 0;
    - host focus-loss pause logic: focus lost under throttle freezes the overlay on `last_stepped_cmd` (preserving nonzero throttle/brake/steer despite `goose_gfx` releasing keys), a long unfocused pause advances zero steps, resuming discards the first focused frame's `delta_time()` with no step burst or steering-smoothing jump, and scripted runs are unaffected by focus loss.
  - **Replaced assertions:**
    - in `src/tests/drive_tests.goose:193–242`, W2.4's "most torque" change points, "holds fifth" and the idle-torque pull-away become skelly's rule's change points and the launch-revs pull-away;
    - "never changes down under a held throttle" stays.
  - Proof, all in the full reference configuration: G1 complete, G2 (a)–(g) with (b′), (d′), upshift progression, clutch-engaged time, and bounded recovery cases, G3 with the interruption off and on; G4, G4b and G5 rerun with the new gearbox and engine braking. The "1st shown at 88/99 km/h" reproductions now fail as intended and become G2 (d).
  - Mutation: stuck gear, no interruption (run against G2 and G3, both results recorded), engine braking left connected during an open-clutch shift (fails G2 b′), guard removed, downshift deferred one step, inhibit ignored, anti-hunting recovery rule disabled (fails G2 g on ice with `shift_interruption = true`), wheelspin-specific upshift suppression (passes dry G2 a, fails G2 g upshift progression on ice), unbounded wheelspin inhibit (`wheelspin_inhibit_max_s` ignored, fails G2 g split-grip stationary recovery), engine braking removed, the (1 − throttle) scale removed.
- [ ] **6. Reverse latch.**
  - `sim::controls` takes and returns the reverse latch (DESIGN approach 4); the sim keeps it, evaluates it every step, clears it on reset before that step's controls, and the gearbox takes the reverse ratio or the forward gear at the latch's edges.
  - **Planned tests**, extending `src/tests/sim_tests.goose:113–128` (kept: the brake at speed brakes; the brake with the throttle on brakes):
    - reverse from rest accelerates backwards past `reverse_below` and keeps reversing while the brake is held;
    - the brake held through a high-speed spin engages no reverse while the planar speed is at or above `reverse_below`, though the forward speed passes zero;
    - braking to rest enters reverse on the step the planar speed falls under `reverse_below`, with no sustained rest needed, inside a frame of several steps;
    - releasing the brake, or touching the throttle, leaves reverse on that step, with the forward gear and the drive's direction changed on the same step and no interruption; pressing the brake again while rolling backwards above `reverse_below` brakes;
    - a reset with the brake held clears the latch, and the reset step re-enters reverse from rest; a multi-step frame's reset reaches only its first step.
  - Mutation: forward speed restored; the latch dropped (the rule made stateless), which fails the first case.
- [ ] **7. Grip-patch fixtures and gates.** In the full reference configuration.
  - Uniform-material fixtures; G6 uniform runs and the course runs from the material line, with the road.json notes rewritten from G6's model and the course identifiers; G7 steady runs and the course transitions with entry and exit asserted; G9; G10.
  - Proof: G6, G7, G9, G10.
  - Mutation: ground friction ignored; drag left out of the locked case; tyre friction halved; anti-roll doubled.
- [ ] **8. Steering aid.**
  - `input.aid_window` and `input.aid_speed` in tuning, and the aid's setting: off, pipeline (a) or pipeline (b). Provisional setting off until step 9 finalises the shipped `"keys"` default.
  - The sim publishes u, the front axle's course and the front grounded flag.
  - `bindings` applies DESIGN approach 7: W, the aid conditions, the air hold, and the two pipelines with their smoothing, neutral and release.
  - `src/tests/input_tests.goose:197` ("at the half-lock speed a held key reaches half the lock") stays for the aid-off setting. The law gains tests: left and right turns with a nonzero axle course, countersteer towards the permitted target, the window clamp, the lock clamp, low speed, reverse, the air hold, release; under (a) and (b), the stick alone and the key against the stick.
  - The overlay shows the assisted steer, and the half-lock line (`overlay.goose:74`) only while the aid is off; overlay tests for both.
  - The held-key baseline flips into G8's uniform-road cases; the half-lock baseline stays as the aid-off regression.
  - The frame-rate paths are measured first and recorded; their bound is set from DESIGN's proposal only if they meet it, and returns to the design if not.
  - Proof: G8; tuning validation, partial override, reload and reset tests for each key.
  - Mutation: window 0; window at full lock; β_f's sign flipped; the aid live only for a ≠ 0.
- [ ] **9. Ship decided defaults and record decisions.** All owner answers from `s5-decisions` are folded into DESIGN.md; the gates already pass in both settings, so this step verifies the shipped `content/tuning.json` defaults and records the decisions:
  - `vehicle.differential = "open"`;
  - `vehicle.brake_scale = { front: 1.0, rear: 1.0 }` (skelly's 900/850 with coupled shafts, tunable via `content/tuning.json`);
  - `vehicle.shift_interruption = true` (skelly's 0.25 s open-clutch shift);
  - `input.steering_aid = "keys"` (pipeline (a): aid on keys with 3° window, stick raw);
  - progressive slide (slip-curve spike) deferred to backlog; third success criterion already updated in `STATE.md`.
- [ ] **10. Feel check.** A dert sheet s5a-feel with DESIGN's list, the build hash and the tuning.

## Follow-up: the slip-curve spike (deferred to backlog)
Recorded as a backlog task at harvest (owner deferred progressive slide). Schedule each tyre's friction each step from skelly's combined slip, behind a tuning switch, with its parity setting today's Coulomb tyre.

- **Kill criterion.** Any one of these kills the spike:
  - full-pedal stop from 100 km/h with the reference 1000/600 brakes: heading excursion > 5° at any step. The stop with the shipped 900/850 balance is run too and reported beside it (both 900/850 and 1000/600 stop straight on the coupled Coulomb tyre);
  - held key at 72 km/h with the aid: |side-slip| > 10° held for 0.25 s or more;
  - steady corner at 72 km/h: any tyre's friction changes by more than 20 % of its 1 s mean between consecutive steps, for more than 5 % of a 2 s window;
  - standing on flat ground for 10 s after a true rest: more than 0.01 m of chassis displacement.
- **Pass.**
  - Every physical invariant gate stays green, as it stands (DESIGN, "Invariants, numerical envelopes, and calibrations").
  - The tyre-dependent calibrations (G4/G4b scenario calibrations, the aid's window, G8's slip bound, G7's floor, G5 and G6's distance model) are re-derived from the new tyre's measured curve, recorded, and then pass (and numerical coupling envelopes are re-checked if tyre contact stiffness shifts them).
  - G10's progression ratio rises to ≥ 0.8 with the peak within 5 % of today's.
  - Recovery holds: G8's settling time after release and the grip-drop peak side-slip are no worse than the Coulomb tyre's in the same configuration.
- **What a pass does not change.** It does not supersede D-RVOUF5ERZNJVVNK6; that still needs its envelope failure reproduced.

## Children
None. The slip-curve spike is deferred to backlog.

## Verification
- **Each owner note:**
  - coast: G1;
  - understeer: G8 and the feel check;
  - power and gearing: G2, G3, and the `s5a-feel` check after drag and engine braking land;
  - "80 in 1st": `U-YBIF2NZT4IYC7AO6_first_gear_probe` (not reproduced under uninterrupted flat or uneven-ground/airborne acceleration; `72.43 km/h` no-slip redline equivalent from skelly's ratios retained as a plausible contributor; brake/handbrake release into throttle holds 1st for `4.2–20.8 ms` only while acceleration is still negative), the braking baseline reproduction, G2 (a, d, d′), and the overlay acceleration readout + focus-loss pause (freezing `last_stepped_cmd`); kept explicitly open through `s5a-feel`.
- **Road-speed gates.** Acceleration G3, braking G5 and G6, cornering G7, each from the source in DESIGN's gate list.
- **Slip sweep and progressive behaviour:**
  - the sweep is G10;
  - lean is G9;
  - progressive slide is deferred to backlog; G10 records the follow-up's baseline.
- **Grip patches.** G6, G7.
- **Drag, ranges, gearing.** Steps 2 and 5; low range is read, and S5b selects it.
- **Driveline and drift.** G4 (calibration), G4b (physical invariants, numerical coupling envelopes, and calibrations for open diff, mechanical lock, and centre coupling), and the measured figures reported to the owner on an informational dert sheet.
- **The owner's road feel.** Step 10's s5a-feel sheet.
