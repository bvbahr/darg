# Plan

Each step is a coherent commit, or a short run of them, made by a Sonnet coder and reviewed by an Opus reviewer. Each step's proof is the gate it adds or keeps green, at the game's step unless it names 60 Hz. The owner's answers in DESIGN.md's "For the owner" section can change steps 5, 6, 7 and 8. Steps 1–4 do not wait on them.

## Steps
- [ ] **1. Measurement scaffolding.**
  - Add `motion`/`scenario` helpers for gear, wheel slip angle, path radius and stopping distance.
  - Add the `theory` functions the gates need: rolling + drag + engine-braking deceleration; 0–100 km/h integrated over the torque curve, gears and shift time; ideal rear brake share; frontal area from the rig.
  - Decide the unused `low_range` read (DESIGN approach 4).
  - Proof: theory tests against hand values. Frontal area 3.91 m², drag 815 N at 100 km/h.
- [ ] **2. Air drag.**
  - The rig derives frontal area from its fitting boxes and wheels. The car applies drag at the centre of mass against the full velocity, from `vehicle_tuning`'s drag coefficient and air density.
  - Proof: G1 without engine braking, coasting at 100 km/h within ±10 % of 0.63 m/s². Top speed in 5th below the redline's 262 km/h and within ±5 % of theory's drag-limited speed, on a ground long enough to reach it.
- [ ] **3. Engine braking and the automatic gearbox.**
  - `vehicle_tuning` gains braking torque (70 N·m), shift margin (0.05) and shift time (0.25 s), validated at load with their refusals in `tuning_tests`.
  - `car::best_gear` becomes skelly's automatic rule with over-rev protection on the car's road speed; the drive is cut during a shift. The overlay shows the held gear.
  - Proof: G1 with engine braking; G2, which reproduces "80 in 1st" as a failing test first (full pedal and handbrake from 100 km/h); G3.
- [ ] **4. Drive shares by axle load.**
  - The rig splits each axle's content drive share between its wheels by their static load shares.
  - Proof: G4. Yaw rate < 0.01 rad/s over 9 s at full throttle (measured +0.11° in total). The existing W gates stay green.
- [ ] **5. Brake balance** (owner question 2).
  - Content: front 1000 and rear 600 N·m per wheel, or the owner's choice. Update B-M2ZORRAUOBJSWMKJ with the darg measurement.
  - Proof: G5 on dry; the W3.2 lock assertion is rewritten to the new balance.
- [ ] **6. Grip-patch gates.**
  - Rewrite road.json's stopping-distance notes to G6's formula.
  - Add G6 and G7 over the course's starts (dry, wet, loose, ice; the R30/R45 skidpads, the wet stripe and the ice patch).
  - Proof: G6, G7.
- [ ] **7. Steering to the grip** (owner question 3).
  - The car caps the front steering target at the tyre's peak slip from the measured front slip, smoothed by a content time constant. The peak slip and the time constant go in `vehicle_tuning`.
  - `bindings::lock_share` is removed where the aid applies.
  - Proof: G8 on dry and ice at 60 and 100 km/h; G9; the steering tests stay green.
- [ ] **8. Slip-curve spike** (owner question 5; a task of its own, after the owner's feel check).
  - Schedule each tyre's friction each step from skelly's combined slip, behind a content switch.
  - Kill criterion, any one of:
    - a full-pedal stop from 100 km/h turns more than 5° with step 5's balance;
    - a held key at 72 km/h with step 7's aid gives side-slip above 10°;
    - friction alternates step to step by more than 20 % in a steady corner;
    - the car creeps at a standstill on flat ground.
  - If it passes, it becomes a decision superseding the Coulomb tyre's place in D-LSGJGT7RDXZBPSIH, and G7/G8 are re-derived.
- [ ] **9. The owner's feel check.** A dert sheet s5a-feel with DESIGN's list, the build hash and the tuning. Then the owner's answers go back into the decisions.

## Children
None: S5a runs as one slice. Step 8 is a follow-up task, if the owner chooses it.

## Verification
- **"Each note in hand":**
  - coast: G1;
  - understeer: G8 and the feel check;
  - power and gearing: G2, G3 and owner question 4;
  - "80 in 1st": G2, which first reproduces it.
- **Road-speed gates:** G3, G5 and G7, derived as the DESIGN table states.
- **Slip sweep and progressive feel:** the sweep is measured (Evidence). The slip-curve decision is recorded (DESIGN approach 8). The progressive measures are G8 and G9.
- **Grip patches:** G6, G7.
- **Drag, ranges, gearing:** steps 2 and 3, and DESIGN approach 4.
- **Drift answer:** DESIGN's "For the owner" question 1 on the s5a-feel sheet; G4.
- **Owner's road feel:** step 9.
