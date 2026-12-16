# Plan

Every step is a Sonnet coder's. Each one keeps `mise x -- mise run test` and `mise run check` green, and is committed on its own with STATE.md current. Every gate runs at `scenario::the_games()`, and its name says so.

Each step's **mutations** are checked by hand and not committed. Each one is a change that must turn the step's gates red; if a gate stays green, the gate is fixed before the step is done.

Each step's **budget** is the wall time its tests add to the suite. At 240 × 8 a simulated second costs about 0.085 s here, so a budget is roughly simulated seconds × 0.085. When a step goes over its budget, its runs are shortened to the end of the measured interval or the matrix is thinned. If neither works, the overrun goes in STATE for review before the step is closed. The suite was 38.8 s before S5b.

The probes that measured DESIGN.md's numbers are gone. The steps rebuild their scenarios as gates: kerb strike, washboard, posed drop on flat ground and on a platform, kicker, tripped slide, full-lock circle, tilted-ground climb and hold.

## Before S5a merges
These need nothing from S5a: their bounds come from geometry, friction, mass and W's bounds, or they assert a solver failure.

- [ ] 1. **Test helpers.**
  - scenario:
    - a hull feature for kickers and humps;
    - a pose of the whole car: it turns every body about the chassis, then lifts the lowest point to a given height, at rest;
    - "struck", a pressed contact between a wheel and a named body;
    - per-axle crossing of a feature's near and far faces;
    - the whole car's centre of mass and its velocity.
  - theory:
    - the critical sliding velocity and balance angle over an edge, per side, from impact speed and whole-car inertia;
    - the per-side stability factor;
    - the compliant lift prediction;
    - the rigid-axle kerb loss (cos α)²;
    - the ballistic airtime from a state;
    - atan(full travel / track).
  - Done when: a test checks each theory function against DESIGN.md's figures: CSV 9.19 and 9.75 for the 0.15 kerb, 13.36 for the rail; stability factors 1.111 and 1.182; compliant lift 1.037 g and 1.103 g; 15.1°. The pose leaves the lowest point at the given height with every body at rest.
  - Mutations: each formula with the other side's arm, and with the centre-of-mass offset dropped.
  - Budget: 1 s.
- [ ] 2. **R9, the wheel-joint finding** (new src/tests/rough_tests.goose).
  - Content: both strikes; the game's settings at four approach phases; the two controls (continuous collision off, and 480 × 8). The header records the conditions as DESIGN.md lists them.
  - Done when: it passes, and the learning is harvested.
  - Mutations:
    - the game's runs with continuous collision off (must fail);
    - the controls with it back on (must fail);
    - a strike moved 1 m to the side, so the kerb is missed (must fail on "struck").
  - Budget: 2 strikes × 6 runs × 2 s = 2 s.
- [ ] 3. **R2 kerbs and R3 bumps** (rough_tests): R2.1, R2.2, R3.1 and R3.2, each with its flat control.
  - Done when: they pass at the game's step, and Evidence records the values.
  - Mutations:
    - remove the kerb (struck fails);
    - set the control's speed to 0 (no gain fails);
    - make the 0.19 kerb 0.30 in R2.1 (crossed fails).
  - Budget: 2 s.
- [ ] 4. **R4 landings** (new src/tests/air_tests.goose).
  - Poses: the three-wheel platform, one side, one wheel and pitched, at 2.0 m; level and rolled 30° at 6.6 m; on its side and on its roof at 2.0 m. Each pose asserts its own contact order.
  - Done when: R4 passes and B-EA6ZAZUCLD7INNAF's note is met; the backlog item is dropped.
  - Mutations:
    - the platform lowered under all four wheels (the contact order fails);
    - dropping on the roof with the chassis's shapes removed from the ground filter (supported fails).
  - Budget: 3 s.
- [ ] 5. **R6 trips** (new src/tests/rollover_tests.goose): R6.3 on both sides and R6.4.
  - Done when: they pass with the per-side CSV bands, and Evidence records the rail's transition.
  - Mutations:
    - CSV with the centred arm (one side's band must fail);
    - the outcome read at the balance angle rather than 5 s on (the 9.0 m/s right-side run must fail).
  - Budget: 6 runs × 6 s ≈ 3 s.

## After S5a merges
These need S5a's gearbox interface, or its drive, brake and drag terms for their predictions. Step 6 starts once S5a is on main.

- [ ] 6. **Rebase and re-measure.** Rebase on main and run steps 1 to 5 again. A bound that moves is re-derived from the rig, never widened by hand.
  - Measure again:
    - R9's approach speeds, since engine braking slows the coast; the onset margin;
    - R2's and R3's controls;
    - J1 on the real course from the start the owner chooses (question 2).
  - Done when: everything passes, and Evidence records before and after.
- [ ] 7. **R8, the in-air inhibit** (car.goose, wheel.goose).
  - Factor wheel::read's contact test and filter it to the driven corners. The inhibit sits on S5a's gearbox: a shift underway completes, reverse requests are held, the motor's target is the held gear's redline. R8.1 to R8.4 go in air_tests.
  - Done when: R8 passes; every W test passes; B-DTCOKS3Q6YYFOX7M's done-when is met and it is dropped. J2's sink at full throttle is measured again.
  - Mutations:
    - the inhibit removed (R8.1 fails);
    - the predicate over all four corners rather than the driven ones (no change for the 4x4; recorded);
    - R8.2's takeoff in top gear (its precondition fails);
    - the inhibit taking the current sample rather than the one apply saw (R8.1 fails at take-off).
  - Budget: 3 s.
- [ ] 8. **R5 jumps** (air_tests): R5.1 and R5.2 on J1 at 23.6 and 29.7 m/s and J2 at 27.8 m/s, at full throttle.
  - Done when: they pass, J2's sink under 0.05 as the success criterion asks. If it is not, STATE records it and it goes to the owner, not to a wider bound.
  - Mutations:
    - gravity in the prediction set to 9.0 (R5.1 fails);
    - take-off at the first sample past the lip, wheels or not (the 1 s check or the prediction fails).
  - Budget: 3 runs × 6 s ≈ 2 s.
- [ ] 9. **R1 slopes** (new src/tests/slope_tests.goose): R1.1 to R1.7, their predictions from S5a's launch torque, brake split, engine braking and drag.
  - Done when: they pass, and Evidence records the values against the predictions.
  - Mutations:
    - μ halved (R1.1's fixed grade fails);
    - the handbrake on the front axle (R1.3 fails);
    - drag doubled in the coasting bound's lower term (R1.6 fails or is shown slack, and recorded).
  - Budget: 16 runs × 4–6 s ≈ 7 s. The holds stop at 6 s, the climbs at 4 s.
- [ ] 10. **R6 circles** (rollover_tests): R6.1 and R6.2 in both directions.
  - Done when: they pass with the compliant band; the asphalt and dirt runs reach their demand.
  - Mutations:
    - the rigid stability factor as the prediction (R6.2 fails);
    - steer at half lock on dirt (the demand fails).
  - Budget: the circles stop 0.5 s after sustained lift or at 12 s: about 5 s.
- [ ] 11. **R10, low range** (command.goose, car.goose, the key binding).
  - A `change_range` command field, and range state on the car. The crawl bound comes from the build's idle, first gear, low ratio and final drive. Every ratio S5a's gearbox selects on is multiplied by the range.
  - Done when: R10.1 to R10.3 pass; a reset returns high range; the sim never reads the key (D-F3G7J4PTL2L7V7IN).
  - Mutations:
    - the crawl check removed (R10.1's refused case fails);
    - the range not applied to the motor's target (R10.2 fails).
  - Budget: 2 s.
- [ ] 12. **R7 recovery** (sim_tests, next to resets_to_its_start, overriding the fixture's 60 Hz to 240 Hz).
  - Done when: from a car settled on its roof, the reset meets resets_to_its_start's bounds, with the drawn pose's history at spawn, gear 1st, no shift, high range, and lean ≤ 0.5° 1 s on.
  - Mutations:
    - the reset leaves the gear (fails);
    - the reset leaves the previous pose (the history fails).
  - Budget: 1 s.
- [ ] 13. **Close.**
  - The suite time against the sum of the budgets.
  - Harvest.
  - The backlog: drop B-DTCOKS3Q6YYFOX7M and B-FT6UP4XCLR5DH2AK as met; keep B-6HQ4DFTH67RYX6NT.
  - A Goose evaluation learning, if the slice found one.
  - An independent review of the code.
  - Done when: `dp check` is clean, CI is green on the PR, and STATE's success criteria each point at their gate.

## Children
None: S5b is a slice of steps, without child units.

## Verification
- Slopes, bumps and kerbs: R1, R2 and R3 at the game's step.
- Jumps and landings (level, tilted, three wheels, one side, one wheel): R4 and R5.
- Rollover where physics says, and recovery: R6 against per-side stability factors and CSVs; R7 for the reset.
- The wheel-joint failure reproduced, with its conditions and controls: R9.
- The gearbox holds in the air: R8. J1's lip speed is reconciled on the real course in step 6.
- Low range for slopes and rough ground: R10.
