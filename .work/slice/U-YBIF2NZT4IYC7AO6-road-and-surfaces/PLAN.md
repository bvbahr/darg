# Plan

Each step is a coherent commit, or a short run of them, by a Sonnet coder, reviewed by an Opus reviewer. Every gate runs on `scenario::the_games()`. Each step lists the mutation checks that must make its gates fail; the coder runs each one once, by hand, and records the result in STATE.md's Evidence.

Steps 1–7 depend on no owner answer. Steps marked **[owner]** take a value or default from DESIGN's "For the owner" section. The mechanism of each lands in the ordered step with a parity default, and the owner's answer only sets the default.

## Steps
- [ ] **1. Baselines and helpers, before behaviour changes.**
  - **Helpers.** `scenario`: seed a legal gear for a rolling start; a uniform-material config; hold speed; true rest (planar < 0.05 m/s for 0.5 s). `motion`: planar path length, displacement, heading excursion, lateral excursion, wheel lock samples, front axle course, wheel slip angle. Each gets a helper test.
  - **Theory.** `theory` gains:
    - rolling + drag + engine-braking deceleration;
    - the traction-limited 0–100 km/h integral with launch revs, rotating inertia and shift interruption;
    - the axle-limited stopping model;
    - the friction-circle cornering floor;
    - the frontal area from fitting boxes;
    - the drag-limited top gear and speed.

    Each is checked against hand-worked values.
  - **Baselines kept as tests** (measured today, each asserting today's figure as a reproduction):
    - 1st at 87.9 km/h in a full-pedal stop and at 98.8 km/h under the handbrake;
    - the 165° spin with 900/850;
    - drift −0.97° and −2.23 m on the production drivetrain against −0.22° under `constant_drive`;
    - coast 0.143 m/s²;
    - held-key front slip 15° at 72 km/h.

    Each later step flips its reproduction into its gate.
- [ ] **2. Air drag.**
  - The rig derives frontal area from the typed vehicle's fitting boxes. The car applies drag at the centre of mass against the full velocity, with `vehicle_tuning`'s Cd and ρ.
  - Proof: G1 drag-alone run; top speed equals `theory`'s derived gear and speed within ±5 % (expected 4th, about 186 km/h).
  - Mutation: drag removed.
- [ ] **3. Gearbox and engine braking.**
  - Brake torque, curve and manual shift time pass from the typed vehicle through the rig. `vehicle_tuning` gains the 0.05 shift margin as a stand-in citing `spikeWorld.ts:69–80`. Tuning gains `vehicle.shift_interruption`, default false.
  - The gearbox becomes its own state: held gear, shift state, inhibit.
  - It runs skelly's automatic rule with pullIn and the limiter, the over-rev guard on planar road speed, and the precedence in DESIGN approach 3.
  - The interface S5b builds on (read the gear, the shift state and the inhibit; set the inhibit) is public and tested.
  - The overlay shows the held gear, the revs from the gearbox, and the shift state.
  - **Replaced assertions:**
    - in `src/tests/drive_tests.goose:193–242`, W2.4's "most torque" change points, "holds fifth" and the idle-torque pull-away become skelly's rule's change points and the launch-revs pull-away;
    - "never changes down under a held throttle" stays.
  - Proof: G1 complete, G2 (a)–(f), G3; the step 1 reproductions of "1st at 88/99 km/h" now fail as intended and are replaced.
  - Mutation: stuck gear, no interruption, guard removed, inhibit ignored, engine braking removed.
- [ ] **4. Reverse by planar speed.**
  - `sim::controls` engages reverse only under `reverse_below` of planar speed.
  - Proof: a sim test holds the brake through a spin and through a straight stop, and reverse engages only after a true rest.
  - Mutation: forward speed restored.
- [ ] **5. Grip-patch fixtures and gates.**
  - Uniform-material fixtures; G6 uniform runs and the course runs from the material line, with the road.json notes rewritten from G6's model and the course identifiers; G7, with the course transitions apart; G9; G10, kept as the reproducible slip sweep.
  - Proof: G6, G7, G9, G10.
  - Mutation: ground friction ignored, tyre friction halved, anti-roll doubled.
- [ ] **6. Brake override mechanism.**
  - `vehicle.brake_scale { front, rear }` in tuning: validated positive, refusals in `tuning_tests`, applied by the rig.
  - **Default.** 1 and 1, which is skelly parity.
  - G5 runs at the owner's choice. With parity, the 165° reproduction stays.
  - W3.2 stays at both rates and is re-derived for the scale.
  - Proof: tuning validation and partial override tests; a reload with a new scale rebuilds the car with it.
  - Mutation: scale ignored.
- [ ] **7. Drive-split and steering-aid mechanisms.**
  - **Drive split.** `vehicle.drive_by_load` in tuning: the rig splits each axle's drive share by static load. G4 (both forms), G4b.
  - **Steering aid.** `input.aid_window` and `input.aid_speed` in tuning.
    - The sim publishes u, the front axle's course and the front grounded flag.
    - `bindings` applies DESIGN approach 7's law to the keys, and to the stick where chosen, in place of `half_lock_speed` where the aid applies.
    - `src/tests/input_tests.goose:197` ("at the half-lock speed a held key reaches half the lock") is replaced by the aid's law tests: window clamp, low speed, reverse, air hold, release, countersteer.
    - The overlay shows the assisted steer and stops advertising the half-lock rule (`overlay.goose:74`).
  - Proof: G4, G4b, G8; tuning validation, partial override, reload and reset tests for each key.
  - Mutation: equal split while load is chosen; window 0; window at full lock.
- [ ] **8. Owner defaults [owner].** Set `drive_by_load` (question 1), `brake_scale` (question 2), `shift_interruption` (question 3) and the aid's inputs (question 4) to the owner's answers, with the gates for each chosen form green. Record decisions.
- [ ] **9. Feel check.** A dert sheet s5a-feel with DESIGN's list, the build hash and the tuning.

## Follow-up (outside the slice's order; after the owner's answer to question 5)
**Slip-curve spike.** Schedule each tyre's friction each step from skelly's combined slip, behind a tuning switch.

- **Kill criterion.** Any one of these kills the spike:
  - full-pedal stop from 100 km/h with step 8's balance: heading excursion > 5° at any step;
  - held key at 72 km/h with the aid: side-slip > 10° held for 0.25 s or more;
  - steady corner at 72 km/h: any tyre's friction changes by more than 20 % of its 1 s mean between consecutive steps, for more than 5 % of a 2 s window;
  - standing on flat ground for 10 s after a true rest: more than 0.01 m of chassis displacement.
- **Pass.** All of G1–G10 stay green. G10's progression ratio rises to ≥ 0.8 with the peak within 5 % of today's.
- **What a pass does not change.** It does not supersede D-RVOUF5ERZNJVVNK6; that still needs its envelope failure reproduced.

## Children
None. The follow-up spike is a task of its own, if the owner chooses it.

## Verification
- **Each owner note:**
  - coast: G1;
  - understeer: G8 and the feel check;
  - power and gearing: G2, G3 and question 3;
  - "80 in 1st": the step 1 reproduction, then G2 (d).
- **Road-speed gates.** Acceleration G3, braking G5 and G6, cornering G7, each from the source in DESIGN's gate list.
- **Slip sweep and progressive behaviour:**
  - the sweep is G10;
  - lean is G9;
  - progressive slide is the owner's question 5: deferred to the follow-up spike, or kept in acceptance.
- **Grip patches.** G6, G7.
- **Drag, ranges, gearing.** Steps 2–3; low range is read, and S5b selects it.
- **Drift answer.** Question 1 on the s5a-feel sheet; G4.
- **The owner's road feel.** Step 9.
