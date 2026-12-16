# Plan

Every step is a Sonnet coder's. Each one keeps `mise x -- mise run test` and `mise run check` green, and is committed on its own with STATE.md current. Every gate runs at `scenario::the_games()`, and its name says so.

**Mutations.** Each mutation is a named edit that is applied by hand, run and reverted, never committed. Each names the assertion it must turn red. The step's commit message lists them with the result. If a mutation leaves its assertion green, the gate is fixed before the step is done.

**Budgets.** A budget is the wall time a step's tests add to the suite. At 240 × 8 a simulated second costs about 0.085 s here (probes 3 and 4), so a budget is the step's simulated seconds × 0.085. When a step goes over its budget, its runs are cut to the end of the interval they measure and runs that share a scenario share a trace. Required cases are never thinned to fit. Anything still over goes in STATE for review before the step is closed. The suite was 38.8 s before S5b; the budgets below add about 47 s.

The probes that measured DESIGN.md's numbers are gone. The steps rebuild their scenarios as gates.

## Before S5a merges
These need nothing from S5a: their bounds come from geometry, friction, mass and W's bounds, or they assert a solver failure.

- [ ] 1. **Test helpers.**
  - scenario:
    - a hull feature for kickers and humps;
    - a pose of the whole car: it turns every body about the chassis, then lifts the lowest point to a given height, at rest;
    - "struck": a pressed contact between a named body and the chassis or a wheel, reporting which came first;
    - per-axle crossing of a feature's near and far faces;
    - the whole car's centre of mass and its velocity.
  - theory:
    - the critical sliding velocity and balance angle over an edge, per side, from impact speed and whole-car inertia;
    - the per-side stability factor;
    - the compliant lift prediction;
    - the rigid-axle kerb ratio (cos α)²;
    - the ballistic airtime and path from a state;
    - atan(full travel / track);
    - the axle-limited braking distance on a grade;
    - the climb's lower bound from the curve's least torque.
  - **Done when:** each theory function passes two kinds of case.
    - Fixed-input cases, worked by hand from made-up inputs that no rig produces: for example a box car with arm 0.70 m, H 0.60 m, I/m 0.40 m², a 0.15 m edge.
    - The 4x4's own figures:
      - CSV 9.19 and 9.75 for the 0.15 kerb, 13.36 for the rail;
      - stability factors 1.111 and 1.182;
      - compliant lift 1.037 g and 1.103 g;
      - 15.1°;
      - braking 17.09 m.

    Tolerance 0.5 %. The pose leaves the lowest point at the given height with every body at rest.
  - **Mutations:**
    - CSV and stability factor with the centred arm, the centre-of-mass offset dropped: kills the 4x4 per-side cases (9.46 against 9.19 is 3 %, past 0.5 %).
    - The braking model at the car's plain mass throughout: kills the 17.09 case (16.55).
  - **Budget:** under 1 s.
- [ ] 2. **R9, the wheel-joint finding** (new src/tests/rough_tests.goose).
  - Content:
    - the two kerb strikes, each at the game's settings at four approach phases, plus the two controls;
    - washboard w2 at 22.2 m/s at four phases, plus its continuous-off control.

    The header records the conditions as DESIGN.md lists them.
  - **Done when:** it passes and the learning is harvested.
  - **Mutations:**
    - In the game's runs, continuous collision off: kills "off line ≥ 0.05" (strikes) and "≥ 0.03" (w2).
    - In the 480 Hz control, the game's configuration (240 × 8, continuous on) substituted: kills the control's "off line ≤ 0.03".
    - The kerb moved 20 m sideways (x + 20, clear of the 12 m-wide car path): kills "struck".
    - w2's humps cut to 3: kills "at least 10 struck".
  - **Budget:** 2 strikes × 6 runs × 2 s, plus w2's 5 runs × 3 s: 39 s simulated, 3.5 s.
- [ ] 3. **R2 kerbs and R3 bumps** (rough_tests): R2.1, R2.2, R3.1 and R3.2, with one flat control per speed shared by every run at that speed. 0.19 m at 4.2 m/s is run for 10 s and recorded as a measurement, not gated.
  - **Done when:** they pass at the game's step, and Evidence records the values and the 0.19 m hang's outcome.
  - **Mutations:**
    - The kerb moved 20 m sideways: kills "struck" (R2.1, R2.2).
    - The kerb 200 m deep, so its far face is beyond reach: kills "crossed" in R2.1.
    - The control's speed set to 0: kills "no gain".
    - The 0.19 m kerb replaced by a 0.30 m one at 11.1 m/s, which probe 4 showed stops the car: kills "crossed".
    - MAX_REBOUND's rollback bound at 0.05: kills R2.2's rollback on 0.30 at 11.1 (2.40 m).
    - Chassis-first expected on 0.30: kills R2.2's contact order.
  - **Budget:** R2.1 2 × 6 s at 11.1 m/s and 2 × 12 s at 4.2 m/s, plus 0.19 at 11.1 for 6 s; R2.2 6 × 10 s; the hang 10 s; controls 6 s and 12 s; R3 6 × 4 s. 154 s simulated, 13 s.
- [ ] 4. **R4 landings** (new src/tests/air_tests.goose).
  - Poses at 2.0 m: three-wheel platform, rolled 15° and 30°, one wheel, nose up 15°, nose down 30°, on its side, on its roof. At 6.6 m: level and rolled 30°. Each wheel-first pose asserts its contact order.
  - **Done when:** R4 passes, B-EA6ZAZUCLD7INNAF's note is met and the item is dropped.
  - **Mutations:**
    - The platform under all four wheels: kills the three-wheel contact order.
    - The one-wheel pose's roll mirrored: kills its order (front left first).
    - The roof drop run 1 s only: kills "settled".
  - **Budget:** 8 × 4 s + 2 × 5 s: 42 s simulated, 3.6 s.
- [ ] 5. **R6 trips** (new src/tests/rollover_tests.goose): R6.3 on both sides at 0.9 × and 1.1 × CSV, the right side's 9.0 m/s recovery case, and R6.4's two rail runs.
  - **Done when:** they pass, and Evidence records the brackets and the rail's transition.
  - **Mutations:**
    - The outcome read when the lean first passes the balance angle, not 5 s on: kills the 9.0 m/s recovery case.
    - Ground friction 0.8 instead of ice: kills the 1.1 × CSV "over" case (the car stops before the kerb).
  - **Budget:** 7 × 6 s: 42 s simulated, 3.6 s.

## After S5a merges
These need S5a's gearbox interface, or its drive, brake and drag terms for their predictions. Step 6 starts once S5a is on main.

- [ ] 6. **Rebase and re-measure.** Rebase on main and run steps 1 to 5 again. A bound that moves is re-derived from the rig, never widened by hand.
  - Measure again:
    - R9's approach speeds, since engine braking slows the coast, and the 0.10 kerb's onset margin;
    - R2's and R3's controls;
    - R10.2's low-range progress under S5a's peak-torque launch (emulated by final drive as in probe 4);
    - J1 on the real course from the start the owner chooses (question 2).
  - **Done when:** everything passes, Evidence records before and after, and J1's start and note are set and B-FT6UP4XCLR5DH2AK dropped.
- [ ] 7. **R8, the in-air inhibit** (car.goose, wheel.goose).
  - Factor wheel::read's contact test; filter it to the driven corners.
  - Each step, before the gearbox decides, set the air's reason from it, behind the `air_hold` seam. The gearbox sees S5a's own flag or the air's; contact never clears S5a's flag.
  - R8.1 to R8.5 go in air_tests, sharing traces with step 8.
  - **Done when:** R8 passes; every W test and S5a's G2 pass; B-DTCOKS3Q6YYFOX7M's done-when is met and the item is dropped. J2's sink at full throttle is measured again.
  - **Mutations:**
    - `air_hold` ignored: kills R8.1.
    - The inhibit set permanently immediately after R8.3's shift starts, so the shift begins before its countdown freezes: kills R8.3's completion. Set permanently from the start: kills R8.4 (no shift after contact).
    - The predicate always airborne: kills R8.4, and R8.1's predicate check at the first grounded step.
    - The predicate read from the current sample rather than the one apply saw: kills R8.1's check that each step's inhibit equals the previous sample's contact.
    - Contact clearing S5a's own flag: kills a check that an inhibit S5a's test sets on the ground stays set through a landing.
    - The countdown allowed to run in the air: kills R8.3's frozen time.
    - The motor's target at top gear's redline: kills R8.5.
  - **Budget:** J1 × 2 interruption settings × 2 (`air_hold` on and cleared), R8.3, J2 × 2: 7 × 6 s: 42 s simulated, 3.6 s.
- [ ] 8. **R5 jumps** (air_tests): R5.1 and R5.2 on J1 at 23.6 and 29.7 m/s and J2 at 27.8 m/s, at full throttle, reusing step 7's traces where they match.
  - **Done when:** they pass, J2's sink under 0.05 as the success criterion asks. If it is not, STATE records it and the owner hears of it; the bound is not widened.
  - **Mutations:**
    - Gravity in the prediction 9.0: kills the trajectory check.
    - Take-off at the first sample past the lip, wheels or not: kills "take-off ≥ 1 s before touchdown" or the trajectory check.
    - The car's drag × 5 with the prediction unchanged: kills the trajectory check on J1 at 29.7 m/s.
  - **Budget:** 2 new runs × 6 s: 1 s.
- [ ] 9. **R1 slopes** (new src/tests/slope_tests.goose): R1.1 to R1.7, their predictions from S5a's drive, brake split, engine braking and drag.
  - **Done when:** they pass, and Evidence records the values against the predictions.
  - **Mutations:**
    - Ground friction halved: kills R1.1 on the fixed grade.
    - The handbrake disabled: kills R1.3's hold.
    - All four wheels braked (pedal held as well as the handbrake): kills R1.4's slide, since probe 1's all-wheel pedal held to 0.45, above both of R1.4's grades (0.34 nose up, 0.27 nose down).
    - Drive disabled (throttle ignored): kills R1.2's "drive engaged".
    - The pedal at 0.3 dragging while coasting: kills R1.6's lower bound.
    - Throttle 0.2 while "coasting": kills R1.6's upper bound.
    - Brake torques × 1.3: kills R1.5's band on the low side.
  - **Budget:** 17 runs, the traverse up to 11 s: about 100 s simulated, 8.5 s.
- [ ] 10. **R6 circles** (rollover_tests): R6.1 and R6.2 in both directions.
  - **Done when:** they pass with the compliant band; the asphalt and dirt runs reach their demand.
  - **Mutations:**
    - The rigid per-side factor as the prediction: kills R6.2's ±5 %.
    - Lift suppressed (the inner wheels' grounded flag forced true): kills R6.2's "lift".
    - Steer at half lock on dirt: kills R6.1's demand.
  - **Budget:** circles stop 0.5 s after sustained lift or at 12 s: 72 s simulated, 6 s.
- [ ] 11. **R10, low range** (command.goose, bindings, darg.goose's frame loop, car.goose, overlay).
  - A `change_range` request field, its key and the edge in the bindings.
  - The frame loop's edge carry, factored out of reset's (src/darg.goose:203–209) into one helper that both use, with R10.4 testing the helper frame by frame.
  - The range state and its overall ratio through S5a's gearbox, motor target and engine braking.
  - The crawl rule on wheels and road speed; the refusals; the published range and refusal.
  - **Done when:** R10.1 to R10.4 pass; a reset returns high range; the sim never reads the key (D-F3G7J4PTL2L7V7IN).
  - **Mutations:**
    - The crawl rule removed: kills R10.1's refusals.
    - The road-speed half of the rule removed: kills R10.1's locked-wheel case.
    - The request as a level, not an edge: kills R10.1's one change per press.
    - The carry dropped (the edge used only on its own frame's first step): kills R10.4's zero-step case.
    - The carry not cleared after its first step: kills R10.4's three-step case.
    - The range not applied to the motor's target: kills a check that low range's 1st redline rim speed is 20.1 / 2.7213 = 7.39 m/s ± 0.1 %.
    - The range not applied to drive torque: kills R10.2's low-range progress.
  - **Budget:** R10.1 at sim level for about 5 s, R10.2 2 × 4 s, R10.3 2 × 15 s, R10.4 without physics: 43 s simulated, 3.7 s.
- [ ] 12. **R7 recovery** (sim_tests, next to resets_to_its_start, overriding the fixture's 60 Hz to 240 Hz).
  - **Done when:** from a car settled on its roof, in 3rd with a shift underway and in low range (all asserted before the reset), the reset meets resets_to_its_start's bounds. The drawn pose's history is at spawn, the gear 1st, no shift, high range, and the lean ≤ 0.5° 1 s on.
  - **Mutations:**
    - The reset leaves the gear: kills "gear 1st".
    - It leaves the shift state: kills "no shift".
    - It leaves the range: kills "high range".
    - It leaves the previous pose: kills the history check.
  - **Budget:** 1 s.
- [ ] 13. **Close.**
  - The suite time against the sum of the budgets.
  - Harvest, including a Goose evaluation learning if the slice found one.
  - The backlog: B-6HQ4DFTH67RYX6NT stays.
  - An independent review of the code.
  - **Done when:** `dp check` is clean, CI is green on the PR, and STATE's success criteria each point at their gate.

## Children
None: S5b is a slice of steps, without child units.

## Verification
- Slopes, bumps and kerbs: R1, R2 and R3 at the game's step.
- Jumps and landings (level, tilted, three wheels, one side, one wheel): R4 and R5.
- Rollover where physics says, and recovery: R6 against per-side stability factors and CSVs; R7 for the reset.
- The wheel-joint failure reproduced, with its conditions and controls: R9, kerbs and w2.
- The gearbox holds in the air: R8. J1's lip speed is reconciled on the real course in step 6.
- Low range on high-grip slopes and descents: R10.
