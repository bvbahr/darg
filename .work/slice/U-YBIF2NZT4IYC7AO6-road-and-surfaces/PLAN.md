# Plan

Each step is a coherent commit, or a short run of them, by a Sonnet coder, reviewed by an Opus reviewer. Every gate runs on `scenario::the_games()`, in DESIGN's reference configuration, and each darg mechanism's gates run in its parity setting too. Each step lists the mutation checks that must make its gates fail; the coder runs each one once, by hand, and records the result in STATE.md's Evidence.

Steps 1–7 depend on no owner answer: each mechanism lands with its parity setting as the shipped default and is gated in both settings. Step 8 only changes shipped defaults, from the answers on the s5a-decisions sheet.

## Steps
- [ ] **1. Baselines and helpers, before behaviour changes.**
  - **Helpers.** `scenario`: seed a legal gear for a rolling start; a uniform-material config; hold speed (DESIGN's held-speed controller, failing a run that leaves ±2 %); true rest; run the bindings and `sim::controls` at a given frame rate against the step. `motion`: planar path length, lateral excursion, heading excursion, per-wheel lock samples (DESIGN's lock definition), front axle course, projected wheel slip angle, moving mean, plateau detection. Each gets a helper test.
  - **Theory.** `theory` gains:
    - rolling + drag + engine-braking deceleration;
    - the traction-limited 0–100 km/h integral with launch revs, rotating inertia and shift interruption;
    - G6's axle force balance, with drag outside the tyres and m_eff by rolling axle;
    - the friction-circle cornering floor with the held-speed force;
    - the frontal area from fitting boxes;
    - the drag-limited top gear and speed.

    Each is checked against hand-worked values.
  - **Baselines.** `src/tests/baseline_tests.goose` already holds the reproductions. This step moves its lock, rest and slip measures onto the shared helpers. Each later step turns its reproduction into its gate, or keeps it as the parity regression.
- [ ] **2. Air drag.**
  - The rig derives frontal area from the typed vehicle's fitting boxes. The car applies drag at the centre of mass against the full velocity, with `vehicle_tuning`'s Cd and ρ.
  - Proof: G1's drag contribution; top speed equals `theory`'s derived gear and speed within ±5 % (predicted 4th, about 186 km/h); the coast baseline flips into G1.
  - Mutation: drag removed.
- [ ] **3. Gearbox and engine braking.**
  - Brake torque, curve, and the typed shift (manual time, or automatic margin) pass from the typed vehicle through the rig. `vehicle_tuning` gains the 0.05 bench margin as a stand-in citing `spikeWorld.ts:69–80`, used only for a manual-typed vehicle. Tuning gains `vehicle.shift_interruption`, default false.
  - The gearbox becomes its own state: held gear, shift state, inhibit. It runs skelly's automatic rule with pullIn and the limiter, the over-rev guard on planar road speed, and the precedence in DESIGN approach 3. A reset puts it in 1st, idle, inhibit cleared.
  - The interface S5b builds on (read the gear, the shift state and the inhibit; set the inhibit) is public and tested.
  - **Tests owned here:**
    - `shift_interruption`: validation refuses a non-boolean; a partial override sets it alone; F5 reload rebuilds the car with it; a reset mid-shift leaves the gearbox idle in 1st;
    - a typed `Shift.Automatic { margin }` vehicle shifts at its own margin, and the interruption leaves its shifts instant;
    - the overlay shows the held gear, the gearbox's revs and the shift state, interruption included, from the gearbox's state.
  - **Replaced assertions:**
    - in `src/tests/drive_tests.goose:193–242`, W2.4's "most torque" change points, "holds fifth" and the idle-torque pull-away become skelly's rule's change points and the launch-revs pull-away;
    - "never changes down under a held throttle" stays.
  - Proof: G1 complete, G2 (a)–(f) with (d′), G3 with the interruption off and on. The "1st shown at 88/99 km/h" reproductions now fail as intended and become G2 (d).
  - Mutation: stuck gear, no interruption (run against G2 and G3, both results recorded), guard removed, downshift deferred one step, inhibit ignored, engine braking removed, the (1 − throttle) scale removed.
- [ ] **4. Reverse latch.**
  - `sim::controls` takes and returns the reverse latch (DESIGN approach 4); the sim keeps it and a reset clears it.
  - **Tests**, extending `src/tests/sim_tests.goose:113–128` (kept: the brake at speed brakes; the brake with the throttle on brakes):
    - reverse from rest accelerates backwards past `reverse_below` and keeps reversing while the brake is held;
    - the brake held through a high-speed spin engages no reverse while the planar speed is at or above `reverse_below`, though the forward speed passes zero;
    - braking to rest enters reverse once the planar speed falls under `reverse_below`, with no sustained rest needed;
    - releasing the brake, or touching the throttle, leaves reverse; pressing the brake again while rolling backwards above `reverse_below` brakes; a reset clears the latch.
  - Mutation: forward speed restored; the latch dropped (the rule made stateless), which fails the first case.
- [ ] **5. Brake override mechanism.**
  - `vehicle.brake_scale { front, rear }` in tuning: validated positive, refusals in `tuning_tests`, applied by the rig. Shipped default 1 and 1, skelly parity.
  - G5 in the reference brakes. The spin baseline stays as the parity regression (rear-first lock, then the turn).
  - W3.2 stays at both rates and is re-derived for the scale.
  - Proof: G5; tuning validation and partial override tests; a reload with a new scale rebuilds the car with it.
  - Mutation: scale ignored; skelly's 900/850 against G5; no lock samples.
- [ ] **6. Grip-patch fixtures and gates.** After step 5, so the stops run in the reference brakes.
  - Uniform-material fixtures; G6 uniform runs and the course runs from the material line, with the road.json notes rewritten from G6's model and the course identifiers; G7 steady runs and the course transitions with entry and exit asserted; G9; G10.
  - Proof: G6, G7, G9, G10.
  - Mutation: ground friction ignored; drag left out of the locked case; tyre friction halved; anti-roll doubled.
- [ ] **7. Drive-split and steering-aid mechanisms.**
  - **Drive split.** `vehicle.drive_by_load` in tuning: the rig splits each axle's drive share by static load. G4 in both settings, G4b.
  - **Steering aid.** `input.aid_window` and `input.aid_speed` in tuning, and the aid's switch for keys and stick (question 4's forms).
    - The sim publishes u, the front axle's course and the front grounded flag.
    - `bindings` applies DESIGN approach 7's law: the conversions, the window applied once to the summed command, the air hold, the low-speed and reverse fallback.
    - `src/tests/input_tests.goose:197` ("at the half-lock speed a held key reaches half the lock") stays for the aid-off setting. The aid's law gains tests: left and right turns with a nonzero axle course, countersteer, the window clamp, the lock clamp, low speed, reverse, the air hold, release, key plus stick within the window.
    - The overlay shows the assisted steer, and the half-lock line (`overlay.goose:74`) only while the aid is off; overlay tests for both.
  - The held-key baseline flips into G8; the half-lock baseline stays as the aid-off regression.
  - Proof: G4, G4b, G8 at the three frame rates; tuning validation, partial override, reload and reset tests for each key.
  - Mutation: equal split against the load-split bound; window 0; window at full lock; β_f's sign flipped.
- [ ] **8. Owner defaults [owner].** The s5a-decisions dert sheet carries DESIGN's "For the owner" questions; it is answered before this step. Set the shipped `drive_by_load` (question 1), `brake_scale` (question 2), `shift_interruption` (question 3) and the aid's settings (question 4). The gates already pass in both settings, so only the shipped defaults and the overlay's defaults change. Record decisions. Question 5:
  - **(a) defer:** the third success criterion is reworded to "A slip-angle sweep at fixed speeds measures side-slip against lateral acceleration; the decision whether the tyre needs a slip curve is recorded; lean is progressive by G9, and grip and slide are measured by G10 as the follow-up's baseline". The follow-up is recorded as a backlog item, and STATE's scope keeps the slip tyre out.
  - **(b) keep:** the follow-up spike becomes a child task of S5a, STATE's scope takes it in, and the slice stays open until the spike passes. If it is killed, question 5 goes back to the owner.
- [ ] **9. Feel check.** A dert sheet s5a-feel with DESIGN's list, the build hash and the tuning.

## Follow-up: the slip-curve spike
A backlog task under question 5 (a), a child of S5a under (b). Schedule each tyre's friction each step from skelly's combined slip, behind a tuning switch, with its parity setting today's Coulomb tyre.

- **Kill criterion.** Any one of these kills the spike:
  - full-pedal stop from 100 km/h with step 8's balance: heading excursion > 5° at any step;
  - held key at 72 km/h with the aid: |side-slip| > 10° held for 0.25 s or more;
  - steady corner at 72 km/h: any tyre's friction changes by more than 20 % of its 1 s mean between consecutive steps, for more than 5 % of a 2 s window;
  - standing on flat ground for 10 s after a true rest: more than 0.01 m of chassis displacement.
- **Pass.**
  - Every invariant gate stays green, as it stands (DESIGN, "Invariants and calibrations").
  - The calibrations (the aid's window, G8's slip bound, G7's floor, G5 and G6's distance model) are re-derived from the new tyre's measured curve, recorded, and then pass.
  - G10's progression ratio rises to ≥ 0.8 with the peak within 5 % of today's.
  - Recovery holds: G8's settling time after release and the dry-to-ice peak side-slip are no worse than the Coulomb tyre's in the same configuration.
- **What a pass does not change.** It does not supersede D-RVOUF5ERZNJVVNK6; that still needs its envelope failure reproduced.

## Children
None today. Under question 5 (b), the slip-curve spike.

## Verification
- **Each owner note:**
  - coast: G1;
  - understeer: G8 and the feel check;
  - power and gearing: G2, G3 and question 3;
  - "80 in 1st": the baseline reproduction, then G2 (d) and (d′).
- **Road-speed gates.** Acceleration G3, braking G5 and G6, cornering G7, each from the source in DESIGN's gate list.
- **Slip sweep and progressive behaviour:**
  - the sweep is G10;
  - lean is G9;
  - progressive slide is the owner's question 5, with step 8's consequences for either answer.
- **Grip patches.** G6, G7.
- **Drag, ranges, gearing.** Steps 2–3; low range is read, and S5b selects it.
- **Drift answer.** Question 1 on the s5a-decisions sheet; G4.
- **The owner's road feel.** Step 9's s5a-feel sheet.
