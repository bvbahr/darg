# Design

## Problem
The owner's first drive says the 4x4 coasts too freely, understeers on every surface, has engine power and gearing that feel wrong, and reaches 80 km/h in 1st. The owner also asks how to stop the car drifting because of its off-centre centre of mass. The measurements below find a separate cause for each note. All were taken at the game's step (240 Hz, 8 sub-steps) on dry asphalt (0.9), unless a line says otherwise. The probe is gone; its outputs are in STATE.md's Evidence.

- **Coasting.** The car coasts at 0.143 m/s² from 100 km/h. That is rolling resistance alone. It reads `vehicle_tuning`'s drag coefficient and air density, but nothing applies them. Skelly adds drag and engine braking. darg has neither.
- **"80 km/h in 1st".** `car::best_gear` chooses the gear from the mean spin of the driven wheels every step, including off throttle. When the wheels turn slower than the road, the gearbox drops to the gear those slow wheels imply. That happens under a hard stop, under the handbrake and in a slide. Reproduced:
  - From 100 km/h at full pedal, 1st is shown at 85.8 km/h, 0.75 s in.
  - Under the handbrake, 1st is shown at 97.5 km/h.
  - Off throttle, the gearbox also takes the gear with the most torque, so it coasts at 100 km/h in 2nd.
  - By gearing alone, 1st ends at 72.4 km/h.
- **Engine power and gearing.** The torque curve, ratios and final drive are skelly's, and the gearing is right against them. The engine peaks near 163 kW: 96 W/kg on 1687 kg, which gives 0–100 km/h in 6.4 s. A classic 4x4 takes 12–15 s. darg also leaves out three things skelly has: the 0.25 s shift time, engine braking, and a gear that holds off throttle. So the shifts are instant and the box hunts.
- **Understeer.** The car does not understeer before the limit, but it ploughs past it.
  - **Below the limit it is near neutral.** The understeer angle U is under 0.1° up to 0.34 g at 72 km/h. A real SUV runs 2–4°/g.
  - **The tyre gives no warning before the limit.** It is Box3D's Coulomb friction: the slip angle is 0.05° at 0.08 g, an effective stiffness of 94·Fz per rad against skelly's 4.17·Fz. Then the cornering force hits a flat ceiling at 0.94 of μ·g, where μ is 0.6975 on dry asphalt.
  - **The keys ask for far more steer than the tyre can use.** A held key at 72 km/h asks for half lock, a 9.3 m radius. That is 3.75× the steer of peak grip. The car does 60 m, with the front slipping 14.6° and the rear 1.7°.
    - At 36 km/h the key asks for 7 m and gets 15 m.
    - On ice it asks for 7 m and gets 111 m.
  - **Changing the car's balance cannot cure it.** At 72 km/h the peak lateral acceleration barely moves when anything else changes:

    | Change | Peak lateral acceleration |
    |---|---|
    | none | 0.655 g |
    | centre of mass 0.3 m forward | 0.661 g |
    | centre of mass 0.3 m back | 0.639 g |
    | contact stiffness 60 Hz | 0.662 g |
    | front tyre +10 % | 0.717 g |

    Coulomb friction is linear in load, so roll split and load transfer cannot change the balance either.
- **Drift.** At full throttle the car turns −0.97° in 9 s and moves 2.23 m sideways.
  - With the centre of mass centred, it turns +0.013°.
  - The cause: each wheel gets the same drive (`drive_share` 0.25). The centre sits 0.023 m right of the drive's line, so equal forces make a yaw moment of about 196 N·m at full throttle.
- **Braking.** It spins.
  - From 100 km/h at full pedal, the car stops in 60 m but turns 104°.
  - Centring the centre of mass does not help (−102°), so this is not the off-centre centre. The lighter rear locks first: pedal-limited deceleration is 5.5 m/s², and the rear brake wants 4.5 kN against about 4.1 kN of rear grip in the dive.
  - Brakes are pedal-limited at 0.56 g against 0.70 g of grip.
  - This is B-M2ZORRAUOBJSWMKJ seen at road speed. The owner probably reads it as drift too.

## Approach
Each note gets its own mechanism, so each can be gated and judged on its own. Skelly's values stay; where darg must depart from them, that is an owner question below.

1. **Air drag, as skelly applies it.**
   - Force −½·ρ·Cd·A·|v|·v, from `vehicle_tuning`'s drag coefficient (0.45) and air density (1.2).
   - Applied at the centre of mass, against the full 3D velocity, in the air too.
   - Frontal area A follows skelly's rule: the span of all fitting boxes and wheels across × up. For the 4x4 that is 2.11 × 1.85 = 3.91 m².
   - The area is derived from the rig, not entered. That way it follows the parts.
   - At 100 km/h, drag adds 815 N (0.48 m/s²), so the coast becomes about 0.63 m/s² before engine braking. A real SUV coasts at 0.5–0.7 m/s².
2. **Engine braking, as skelly applies it.**
   - Off throttle the engine drags by brakingNm·(1−throttle)·rev, where rev = (revs−idle)/(redline−idle). It reaches the wheels through the gear, the final drive and the drive share.
   - brakingNm is 70, the classic 4x4's value, and goes into `vehicle_tuning` content.
3. **A gearbox that behaves like skelly's automatic.** It replaces "the most torque every step".
   - Shift up or down only when the other gear pulls 5 % more (skelly's BENCH_SHIFT_MARGIN 0.05).
   - Under throttle, hold the engine at or above peak-torque revs.
   - Off throttle, hold the gear. Shift up only past the redline and down only below idle.
   - One shift per shift time (0.25 s), with the drive cut during the shift.
   - Never choose a gear whose redline is below the car's road speed. This is over-rev protection, as a real automatic refuses such a downshift, and it is the fix for "80 km/h in 1st" when wheels slow or lock.
   - The values (margin, shift time) are content.
   - The gear in the air is S5b's (B-DTCOKS3Q6YYFOX7M). The hold-off-throttle rule removes most of the hunting, and S5b keeps its own gate.
4. **Transfer case.** It stays in high range on the road; skelly selects low range only by a key near a standstill.
   - Low range (2.7213) matters for crawling and slopes, which are S5b's ground, so S5b takes the selection mechanism.
   - S5a only removes the unused read, or keeps it and notes it for S5b. This is decided in PLAN step 1.
5. **Drive shares by axle load (the drift answer).** Within an axle, each wheel's drive share follows its static load share.
   - Skelly's 4x4 has no centre differential and locked halves. A locked axle splits torque by traction, which is roughly load, so this is the physical model. The equal split was an open-differential model the car does not have.
   - Measured: −0.97° and 2.23 m become +0.11° and 0.21 m in 9 s.
   - The axle split stays in content; the split within the axle is derived from the rig, as the brakes' loads are.
6. **Brake balance.** This is a content change, and an owner question.
   - At full pedal the rear must not lock before the front on dry asphalt. Ideal rear share at the pedal-limited 5.5 m/s² dive: 0.354 of the total.
   - Skelly's 900/850 gives the rear 0.486, so the rear locks and the car spins.
   - Scaling the rear by 0.7 makes the rear share 0.398 and the car stops straight: 81.6 m and −0.13°. On wet it stops in 92.3 m and −0.03°.
   - Scaling by 0.5 (share 0.32) also holds, at 91.7 m.
   - Recommended: front 1000, rear 600 per wheel, a rear share of 0.375. Total 3200 N·m, about 5.06 m/s², so about 76 m from 100 km/h.
   - B-M2ZORRAUOBJSWMKJ still decides whether skelly's own model locks too. S5a records darg's result there.
7. **Steering to the grip, replacing steering by speed.** This answers the understeer note.
   - Today `bindings::lock_share` scales the keys' steer by speed alone: half lock at 72 km/h. That asks for 3.75× the useful steer on dry asphalt, and far more on ice, so the front ploughs on every surface.
   - The new aid lives in the car (sim), because it reads physics state. Input still reaches the sim only as a command (D-F3G7J4PTL2L7V7IN).
   - **Limit.** The aid caps the front wheels' steering target at the angle where the front axle's measured slip reaches the tyre's peak slip, a content value. It never cuts below the kinematic angle for the current path. So the full command means "turn as tight as the ground allows", on any surface, with no surface table.
   - **Smoothing.** The cap follows the measured front slip from the last step, with a content time constant against chatter.
   - Whether it applies to the stick as well as the keys is an owner question. The speed-based lock share is removed where the aid applies.
8. **The tyre's slip curve: a measured spike, not S5a's mechanism.**
   - **Do we need one?** Yes, for the feel the owner asks for. Coulomb friction gives a rail below the limit and a wall at it, while skelly's tyre is linear to a peak slip of 0.14 longitudinally and 0.18 laterally (about 10°). Box3D cannot do this itself: its friction is an isotropic Coulomb cone, solved in the relax pass, with no friction callback that Goose exposes.
   - **The route.** It goes through game code. Each step, each tyre's friction is set to μ·min(1, s), where s is skelly's combined normalised slip from the last step (option C below).
   - **What the spike delivered at 72 km/h:**
     - skelly's progressive build-up: the front slip runs 0.3° → 10.3° at 0.66 g, the understeer angle 0.17° → 1.2°, and the peak is unchanged;
     - no visible chatter;
     - the same 0–100 time.
   - **What it broke:**
     - it spins at full pedal, even with the rear at 0.7 (103°);
     - it spins on a held key at 72 km/h (side-slip −45°);
     - its drift is four times larger, −3.75°; with drive shares by load, +0.37°.
   - **So it goes to a follow-up task with its own kill criterion** (PLAN step 8). S5a's gates do not depend on it. The criterion "grip and slide are progressive by a stated measure" is met in S5a by the steering aid's progressive approach to the limit, and lean by the roll measure (0.2° → 3.1°, linear in lateral acceleration). The slip curve is the owner's choice of next step.

Gates hold at the game's step (D-2DG5BJ2GEKOAFV5T) unless they name 60 Hz. Each bound comes from skelly's values through a `theory` function, or from a stated physical limit:

| Gate | Scenario (start) | Bound | Source |
|---|---|---|---|
| G1 coast | `s5a_cruise_100`, coasting 5 s | deceleration at 100 km/h within ±10 % of rolling resistance + drag + engine braking in the held gear | `theory` from skelly's RESISTANCE and brakingNm |
| G2 gear held | `s5a_cruise_100`; full pedal, handbrake | gear's redline speed ≥ road speed at every step; at most one shift per 0.25 s | over-rev rule; skelly shiftSimSeconds |
| G3 acceleration | `s5a_standing_runup`, full throttle | 0–100 km/h within ±10 % of `theory`'s integral of the torque curve over the gears with shift time, drag and rolling | skelly curve, ratios, RESISTANCE |
| G4 straight line | same | yaw rate < 0.01 rad/s throughout | skelly's straight-line test |
| G5 brake dry | `s5a_brake_dry` | stop within ±10 % of v²/2a, a from the pedal torques over m_eff; heading change < 2°; no wheel locked | brake content; `theory::brake_deceleration` |
| G6 brake per patch | `s5a_brake_wet`, `_loose_100`, `_ice_50` | stop within ±10 % of v²/2a with a = min(pedal, μ_tyre·μ_surface·g); heading change < 2° | MIX_MULTIPLY (D-D6H3QNYNRVQ63EBN) |
| G7 skidpad per patch | `s5a_skidpad_r30`/`r45`, plus the wet and ice runs | steady peak lateral acceleration 0.9–1.0 of μ_tyre·μ_surface·g | Coulomb's ceiling (0.94 measured) |
| G8 held key | `s5a_cruise_100` and 60 with a held key, dry and ice | path radius ≤ 1.15·v²/(0.9·μ·g); front slip ≤ peak + 1°; side-slip ≤ 5° | the aid's own peak slip |
| G9 progressive lean | 72 km/h sweep | roll within ±15 % of `theory::roll` at each 0.1 g step to 0.6 g | `theory::roll` |

The road.json notes' stopping distances assume μ = surface friction alone. G6's formula replaces them, and the notes are rewritten in step 6.

## Alternatives considered
- **Centring the centre of mass in content.** Measured +0.013°, but D-DU42U7DAXOV6LMZ7 keeps the real off-centre centre on purpose. It hides the cause instead of modelling the axle.
- **A yaw-damping steer assist against drift.** Steer = −k·yaw rate gives −0.57° at k = 0.5 s, −0.37° at 2 and −0.26° at 8. It only fights the symptom, and it is a driver model in the car.
- **Stiffer contact or more sub-steps against drift.** 240 Hz × 16 gives −0.70°, contact 60 Hz −1.19°. Neither touches the cause.
- **Slip-curve option A, cast wheels in place of wheel joints.** This supersedes D-RVOUF5ERZNJVVNK6 and rebuilds suspension, steering and drive: a milestone of its own.
- **Slip-curve option B, joint wheels with near-zero friction plus darg's own tyre impulses.** Explicit longitudinal force at 240 Hz goes unstable at low speed where skelly's floor of 1 m/s dominates, and it duplicates the contact solver.
- **Gear chosen from road speed alone.** Simple, but it lies when the wheels spin up at launch or on ice. Over-rev protection on the shaft-speed rule keeps skelly's model and fixes the bug.
- **Brakes left as skelly's, fixed with ABS.** ABS is a real system, but skelly has none, and it adds a controller to tune. Brake balance is content and fixes dry and wet. ABS stays a later choice.
- **Raising grip in content to cure understeer.** A front tyre at +10 % gives 0.717 g. It shifts the wall but not the plough, which comes from the steer asked.

## Risks & open questions
- **The aid's feel.** A steer cap can feel like lag if its time constant is long, and like chatter if short. The time constant is content, and G8 plus the owner's feel check judge it.
- **The aid against a Coulomb peak.** With Coulomb friction the front peak slip is small and sharp: 3.5–4° at 72 km/h, 3° at 100. The aid's peak-slip value is therefore tuned to the Coulomb tyre, and changes if the slip curve lands.
- **Power.** 0–100 km/h will stay near 7 s with skelly's curve even with shift time and drag. If the owner wants a classic 4x4's 12–15 s, the curve is a content change against skelly's (B-ESQVQ5ZIV47TI7JW, asking skelly to hold its driving constants).
- **The slip-curve spike** may fail its kill criterion. Then option A is the only road to a progressive tyre, and it is milestone-sized.
- **Standstill on slopes** with a scheduled friction is S5b's ground (slopes), not gated here.
- **Moving contact** (ferries, platforms) is S5c's. Drag uses the car's velocity relative to the world, which is right until S5c defines the air of a moving deck.
- **J1's lip at 107 km/h** (B-FT6UP4XCLR5DH2AK) changes once drag lands. S5b re-reads it.

## For the owner
Each question lists the recommended option first.

1. **Drift from the off-centre centre of mass (B-5OBP6ABKE24XUF6S).**
   - Measured: at full throttle for 9 s the car turns −0.97° and moves 2.23 m sideways (left). With the centre of mass centred it turns +0.013°. The pull comes from equal drive at all four wheels, acting 0.023 m to one side of the centre of mass.
   - **(a) Recommended:** split each axle's drive by the load on each wheel, as the 4x4's locked halves do in reality. Measured +0.11° and 0.21 m. It stays right if a slip curve comes later (+0.37° against −3.75° without it).
   - (b) Centre the centre of mass (+0.013°). This drops the real off-centre centre you chose.
   - (c) A yaw-damping steer aid (−0.26° at its strongest). It treats the symptom.
   - (d) Leave it; real cars pull slightly too.
   - Note: the 100° spin in a hard stop is not the centre of mass (it spins as much when centred). That is question 2.
2. **Brake balance.** At full pedal from 100 km/h the rear locks and the car spins about 100°.
   - **(a) Recommended:** move braking to the front: front 1000 and rear 600 N·m per wheel, measured straight on dry and wet, about 76 m from 100 km/h.
   - (b) Keep skelly's 900/850 and add ABS.
   - (c) Keep skelly's values and the spin.
3. **Steering to the grip.**
   - **(a) Recommended:** the aid caps the steer at the front tyres' grip for the keys, and the stick steers raw.
   - (b) Both keys and stick get the aid.
   - (c) Keys only, as now, but with a speed curve that asks for less.
4. **Engine power.** With skelly's curve, 0–100 km/h takes 6.4 s, and about 7 s after this slice. A classic 4x4 takes 12–15 s.
   - **(a) Recommended:** keep skelly's curve for parity and judge it after drag, engine braking and shift time are in.
   - (b) Lower the curve now in darg's content and ask skelly to follow.
5. **The progressive tyre (slip curve).**
   - **(a) Recommended:** a follow-up spike after S5a with the kill criterion of PLAN step 8. It feels real at the limit, but today it spins under braking and on a held key.
   - (b) Take it into S5a now and delay the slice.
   - (c) Drop it and keep the Coulomb tyre with the steering aid.
6. **Low range.** **(a) Recommended:** S5b adds the selection, as skelly does (a key near a standstill), because it belongs to crawling and slopes. (b) S5a adds it now.

### Next feel check (s5a-feel)
Judge against the build and tuning named on the sheet:
- **Coast.** Lift off at 100 km/h. Does the car slow as a heavy 4x4 should, and does engine braking feel present but not like a brake?
- **Gears.**
  - Does the gear shown ever disagree with the speed, under braking, the handbrake or a slide?
  - Are the shifts timed and felt, not instant?
- **Power.** Does 0–100 km/h feel right for this car, or still too strong?
- **Straight line.** At full throttle with no steer, does the car still drift?
- **Braking.**
  - A full stop from 100 km/h on dry, wet and loose: does the car stop straight?
  - Is the stopping distance believable?
- **Steering, every surface.** Holding a key in a turn at 40, 70 and 100 km/h on dry, wet, gravel and ice:
  - Does the car turn as tight as the ground allows, or still plough?
  - Does the steer feel laggy or twitchy?
- **The limit.** On the skidpads: does grip end too suddenly, and is a slide recoverable?
- **Patches.** Crossing the wet stripe and the ice patch mid-turn: does the change of grip read clearly, and is it fair?
- **Roll.** Does the body lean progressively with cornering?
