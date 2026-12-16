---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - S5a has taken each note in hand
  - Acceleration, braking and cornering at road speed (100 km/h) have gates on the 4x4, each derived from skelly's values or a stated physical bound, at the game's step
  - A slip-angle sweep at fixed speeds measures side-slip against lateral acceleration; the decision whether the tyre needs a slip curve is recorded; lean is progressive by G9, and grip and slide are measured by G10 as the follow-up's baseline
  - Each grip patch's effect on braking and cornering is gated
  - Coasting applies the air drag skelly's values imply, the transfer case's ranges are decided and the gearing makes sense against skelly, and the owner's 80 km/h in 1st observation is investigated and kept open through s5a-feel until reproduced or closed with the owner
  - The owner's off-centre drift question has an answer with measurements and options, on a dert sheet
  - The owner judges the road feel on a dert sheet, against an identified build and tuning
---

# slice/road-and-surfaces

## Purpose
Make the 4x4 right on paved ground at road speed: acceleration, braking and cornering, progressive lean, grip and slide, and the grip patches; take the owner's first-drive feel notes in hand and answer their off-centre drift question.

## Scope
- **In:**
  - air drag; engine braking;
  - the gearbox mechanism, its state transitions, and the interface S5b builds on (held gear, shift state, inhibit);
  - the reverse latch on planar speed;
  - the coupled driveline (unified signed engine output, separate wheel brakes, typed centre coupling, and per-axle differential: `open` default, `locked` mode), the tunable brake override (shipped at skelly's 1.0/1.0 = 900/850 N·m), the steering aid (shipped on keys, stick raw), and skelly's 0.25 s open-clutch shift interruption (shipped on), all as tuning-switched mechanisms gated in both settings;
  - debug overlay acceleration readout (`0.1 s`-smoothed fixed-step forward acceleration in `m/s²` and `g`) and host pause on window unfocus (`!scripted && !gfx::focused()`) for `s5a-feel` capture;
  - gates G1–G10 on paved ground and the grip patches;
  - the drift answer and the owner's s5a-feel sheet;
  - B-XOIRITSN4EDKGIRA and B-5OBP6ABKE24XUF6S, both dropped when S5a closes.
- **Out:**
  - S5b, built on the gearbox interface after S5a merges: the in-air shift inhibit (B-DTCOKS3Q6YYFOX7M) and the low-range selector. Slopes and standstill on slopes are also S5b's.
  - Moving contact and drag on a moving deck: S5c.
  - The slip-curve tyre (progressive slide): deferred by the owner to a follow-up backlog task, gated against G10's baseline and PLAN's kill criteria.

## Context & constraints
- Box3D's tyre force is its isotropic Coulomb contact friction. Goose exposes no friction callback, so any slip curve comes from game code, through `physics::set_friction` per step.
- Skelly's values are the reference (classic 4x4 at skelly 2fef84e1).
- Gates hold at the game's step (D-2DG5BJ2GEKOAFV5T).

### Origin
Promoted from backlog: B-LPYD3IR6FZRSRQFG S5a input: the owner's first-drive feel notes

### Why
The owner's first drive of the 4x4 (sheet s4-feel), verbatim:

> overall, i feel when playing that the coasting has too low drag and that the car understeers too much on all surfaces
> engine power and gearing is off
> it reaches 80 km/h in 1st gear. I don't think that makes sense

### Done-when
- S5a has taken each note in hand

### Notes
- Gears 2.9 / 1.9 / 1.4 / 1.0 / 0.8, reverse 2.6, final drive 3.5; tyre rolling radius 0.375 m; redline 5200 rpm; rolling resistance 0.015.
- Speed at the redline, v = 5200 rpm / (ratio x 3.5) x 2 pi / 60 x 0.375: 1st 72.4 km/h, 2nd 110.5, 3rd 150.0, 4th 210.0, 5th 262.5, reverse 80.8.
- Skelly has a transfer case with a low range of 2.7213 (the golden's lowRange). darg reads it (vehicle::low_range), and S5b adds its selector.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
PLAN steps 1 to 3 are done (helpers and theory; air drag; the brake override); step 4 (the coupled driveline) is in progress: the rig's typed couplings and the tuning's differential are in, the coupling primitive, the car's driveline, the gates and the mutations follow.

## Evidence
`src/tests/baseline_tests.goose` reproduces the failings the decisions rest on, and runs in `mise run test` (the full suite's test task takes 37–42 s on this host, 85 s on astra's). Game step, ground 0.9:

| Reproduction | Measured |
|---|---|
| full-pedal stop from 100 km/h: 1st first shown at | 87.9 km/h, the slowest wheel's tread then at 0.48 of road speed (no lock yet) |
| handbrake from 100 km/h: 1st first shown at | 98.8 km/h |
| full-pedal stop, 900/850 uncoupled: rest, path, off line, heading at rest | 4.83 s, 67.6 m, 8.1 m, 165° |
| the same: first lock per wheel, with the heading then | RL 0.85 s at 2.4°; FL 1.98 s at 37°; RR 2.73 s at 79°; FR 2.88 s at 88° |
| the same, centre of mass on the midline: rest reached; heading at rest | 155° |
| 9 s from rest at full throttle: heading, x | −0.969°, −2.23 m |
| 9 s from rest, W2.1 `constant_drive`: heading | −0.224° |
| 9 s from rest at throttle 0.3: heading | −0.039° |
| coast at 100 km/h | 0.143 m/s² |
| half lock fed directly, 72 km/h: front slip, radius | 14.7°, 60.3 m |
| right key held through the shipped bindings and `sim::controls`, 72 km/h: front slip, radius | 14.7°, 61.0 m, turning right |

Lock is the tread's speed along the direction of travel under 0.1 of planar speed; rest is planar speed under 0.05 m/s held 0.5 s; slip uses the axle projected into the chassis plane. Once the car has turned, a front wheel's "lock" by that measure is partly the car's own rotation, so the test asserts only the order: a rear wheel first, near straight; the fronts after the car has turned 10° or more.

The other numbers come from throwaway probes, since removed. Game step (240 Hz × 8), ground 0.9 (μ 0.6975 with the tyre's 0.775), the 4x4 fixture.

### Step 1 (helpers and theory), measured
- The baselines moved onto `motion::lock_samples`, `motion::rest_time`, `motion::path_length`, `motion::lateral_excursion`, `motion::tread_share` and `motion::wheel_slip` reproduce the table above unchanged: the 900/850 stop rests at 4.83 s after 67.7 m, 8.12 m off its line, turned 164.7°; the locks come at RL 0.854 s (2.4°), FL 1.975 s (37.0°), RR 2.733 s (78.9°), FR 2.883 s (88.2°); 1st first shows at 87.9 km/h (tread share 0.482) and 98.8 km/h under the handbrake.
- `theory` against hand-worked values (`src/tests/theory_tests.goose`): frontal area of the fittings' boxes 3.9097 m² (DESIGN 3.91; the chassis boxes alone are narrower: the wheels set the width); drag at 100 km/h 814.6 N; rolling 248.2 N; m_eff 1749.3 kg; engine braking in 3rd at 100 km/h 210.8 N·m at the wheels, 562.2 N; the 1→2 upshift crossovers 64.0 and 54.6 km/h at throttle 0.3 and 0.2 and 72.4 km/h at full throttle (DESIGN predicts 64.0, 54.5, and 72.43); the drag-limited top speed 187.6 km/h in 4th (DESIGN about 186, hand 187.7); the dry 1000/600 stop without engine braking 73.49 m (closed form 73.49) and the wet stop with both axles sliding 87.31 m (closed form 87.31); friction circle 0.9958 on dry and 0.7233 on ice at 100 km/h (floors 0.896 and 0.623).
- `theory::launch` 0–100 km/h on dry, no air or interruption, 5.64 s (the car's probe 6.39 s includes its launch wheelspin); one shift (1st to 2nd at 72.4 km/h) lies between rest and 100 km/h, costing 0.278 s with the 0.25 s open clutch; without the 0.5 s post-upshift hold the open clutch makes the integral hunt 1↔2 as the gearbox probe did, so `launch` takes the hold with the interruption (`Shifting`).
- DESIGN's "rolling alone 0.147 m/s²" divides 248 N by the car's 1687 kg; over the 1749 kg a push feels, as G1 states, it is 0.142 m/s² (measured 0.143). G1's ±10 % holds either way, and `theory` uses 1749.

### Step 2 (air drag), measured
- The rig's air: density 1.2, drag coefficient 0.45 (`content/vehicle_tuning.json`), frontal area 3.9097 m² from the span of every fitting's boxes (`rig::frontal_area`, the wheels included: the chassis boxes alone are narrower); `car::drag` puts −½ρ·Cd·A·|v|·v on the chassis at its centre of mass every step, on the whole 3D velocity.
- G1, provisional form (no seeded gear, no inhibit, no engine braking), dry, 100 km/h at the game's step, each within ±10 % of its prediction by `theory` over m_eff 1749.3 kg:

  | Contribution | Measured | Predicted |
  |---|---|---|
  | rolling alone, deceleration over 0.5–1.0 s | 0.1431 m/s² | 0.1419 (+0.8 %) |
  | rolling alone, speed lost over 5 s after the settle | 0.7156 m/s | 0.710 |
  | drag (drag-on less rolling-alone), deceleration over 0.5–1.0 s | 0.4500 m/s² | 0.4504 (−0.1 %) |
  | drag, speed lost over 5 s | 2.046 m/s | 2.049 |

- In the air, zero gravity, (30, 10, 40) m/s: the car's momentum after 1 s gives 49.415 m/s against 49.41 predicted by v0 / (1 + k·v0·t / m), and the direction is held (x/z 0.7498 against 0.75, y/z 0.2500 against 0.25).
- Top speed: full throttle from 150 km/h on an 8 km ground for 70 s ends at 187.25 km/h in 4th, against `theory`'s 187.56 km/h in 4th (−0.17 %; the bound is ±5 %); the car drifts 150 m to the right over the 3.5 km, on a ground 800 m wide.
- The coast baseline (`baseline_tests::coasts_on_rolling_resistance_alone`, 0.143 m/s² with no drag) is replaced by G1's rolling-alone run, as PLAN says.
- Drag moves other tests that predate it, each run in still air where its prediction leaves the air out (`scenario::without_air`): W8's drop cells (2.0 m at 4 sub-steps sank 7.5 mm with no air and 85 mm with drag, a jump at a threshold between 0.5 and 0.6 of the drag, not gradual; the car's landing at the game's step, `survives_the_finest_step`, stays with the air and passes), W10.1 and W10.3 (a wheel's own rolling resistance), and W11.1's wall (the closest approach of the tyres to the wall's face moves by 0.1 m, −0.026 to −0.126 m, from the 0.3 m/s the air takes off the 25 m/s run-up). W3.1's "speed 2 s after the stop" lower bound became −0.02, as the stop's rest speed is −3e-6 m/s with drag and its sign is noise.
- Mutations, each by hand, gates run, then reverted (`coast_tests`): drag removed (`apply_force_to_center` deleted) fails five of G1's checks, re-run after the review: drag's deceleration (the difference is 0, against 0.450 predicted, bound 0.416–0.508), drag's 5 s loss (0 against 2.05, bound 1.87–2.29), the in-air speed after 1 s (no loss, bound 49.31–49.51 m/s), the top speed (256 km/h against 187.6, bound ±5 %) and its gear; drag against the planar velocity only (vertical part zeroed) fails the in-air direction check (y/z drifts from 0.25).

### Code review of steps 1–3 (FIX), fixed
- **Coupled braking and the wheels' inertia** (`theory::stop`, rebuilt a second time after the fourth review: four separately rounded hypotheses cannot be classified consistently at a transition; at 12.900274 m/s, 900/1400 dry, 3,160 N, rear-only gave 6.946615 m/s2 and implied both locked, both-locked gave 6.9466166 and implied rear-only, and `stop` aborted). **One force balance, then classification** (`theory::settle`): per step the deceleration is the root of `(force(a) + drag) / m = a`, found by bisection (30 halvings of 0 to 100 m/s2, 1e-7, under f32's spacing at a stop's deceleration). `balance` gives the tyres' force at `a`: each axle needs `D - W a` (brake demand less its wheels' spin) and can give `mu N(a)`; the excess over grip passes to the other axle (least of excess, the other's headroom, the cap); the force is the two needs less the excess left over (no lock hypothesis enters it); the lock state is read off the same quantities at the root (locked where excess remains after the transfer, rolling at equality; an axle filled to grip while the other is still over is held and locks, at the cap it does not). The force falls with `a` by less than the mass does (load transfer at most about 0.16 of it), so the root is unique and the classification cannot contradict itself or tie; the count check and `stop`'s abort are gone, the test asserts each stop's largest residual under 0.001 m/s2 instead. **Engine braking** is that of the shaft at road speed (see the domain below, review 5): with it on, the reference covers all-rolling stops only. Figures (air, no engine braking unless said): coupled 900/850 at 5,000 N 67.599 m, neither locked (hand 67.60); uncoupled 70.291 m, rear locked; 900/1400 at 5,000 N 54.482 m, both locked (hand 54.483); 100 N cap 69.660 m (unchanged), rear locked; engine braking in 3rd, 5,000 N, 65.501 m (unchanged: no axle locked, so the shaft is the road's), neither; wet 900/1400 at 5,000 N 87.312 m, both; 2,900 N cap, 900/1400 dry 55.666 m (unchanged), rear locked, front rolling; **boundary regression** 12.900274 m/s, 3,160 N: 12.0687 m, completes, locks of both axles at some step; uncoupled 900/850 with engine braking in 3rd is outside the engine-braking domain and rejected (review 5). Sweeps (`theory_tests::coupling_sweep`, caps 0 to 6,000 N by 100 N, residual under 0.001 and the stop never lengthening as the cap grows, slack 1 mm): dry 900/1400 70.291 to 54.482 m; wet 900/1400 87.312 m throughout (both axles saturate uncoupled, flat); **wet 450/750 113.952 to 95.756 m** (unsaturated, the cap matters); ice 200/350 339.391 m throughout (flat: the grip is under the pedal on both axles). Mutation (the receiver's headroom made unlimited, so the transfer is not clamped to its grip): five checks fail (the coupled 900/1400 closed form and hand figure, its both-locked flag, the boundary stop's locks, wet both-lock). Restored. Earlier draft history: the first draft counted a locked axle's lock as `D > L` with the inertia in the mass and left no consistent hypothesis near the 2,900 and 3,000 N caps; the inertia in the force closed that, and the single balance closes the rounding at transitions.
- **A huge brake scale** (`rig::refuse_infinite_brakes`, called by `rig::derive`): `vehicle.brake_scale.front: 1e36` loads (positive, finite as f32) but times 900 N·m is infinite, so the rig refuses it, naming `vehicle.brake_scale.front` (or `.rear`) and the wheel, and `rig::read` returns no rig, which is what keeps a reload's drive on the rig it has (`darg::refusal_of`). `brake_tests::refuses_a_scale_of_infinite_torque` holds both axles. Mutation by hand (the finiteness guard made to pass): four checks fail, the two refusals and the two empty rigs. Restored.
- Smaller fixes: DESIGN's rolling-alone prediction is 0.142 m/s² (248.2 N over 1749.3 kg), not 0.147; `coast_tests::drags_in_the_air` takes its step and sub-steps from `scenario::the_games()`; G5 runs for `REST_BEFORE` plus `motion::REST_HELD`, so the check that rest begins before 10 s holds to 10 s, not 9.5 s; the 900/850 split-grip spin is labelled uncoupled where reported. The air-drag mutation above was re-run on the fixed tree: five checks fail (the air's, with the in-air speed), restored.
- The review accepted the moves into still air (W8, W10.1, W10.3, W11.1) and the pedal-only scaling of the brakes, and noted W8's discontinuity off the game's rate as numerical sensitivity, not a defect.

### Code review 6 of step 3 (FIX), fixed
- **G6 inside the domain.** G6's scenarios run with engine braking on, and the pedal alone saturates both axles in all three, so the stop is the engine-off integral: the tyres give `mu m g` in all and the shaft is stopped with both axles sliding. `theory::try_stop` takes that path at a step where the engine-on balance has an axle over its grip and the engine-off balance has both locked (the precondition is checked every step, not assumed; `Stop.by_pedal` says it was taken). Engine on, all rolling, is G5's comparison as before. Everything else (one axle saturated with the engine on) is rejected. DESIGN G6 states the three covered cases. Reference brakes 2000/1200, 5,000 N, 3rd, 70 N m: **wet 100 km/h 87.312 m, loose 100 km/h 117.742 m, ice 50 km/h 99.284 m**; each equals its engine-off stop, its both-sliding closed form (within 0.2 %), and the engine-on and engine-off decelerations agree at 100, 50 and 10 % of the start speed (both locked at each). A rear-only saturation (1000/2400) with the engine on is rejected, accepted with it off (rear alone locked).
- **A rejected stop cannot be consumed silently.** `stop -> Stop` is the checked entry (aborts with the message on a rejection or a step exhaustion; G5's `stop_tests` uses it); `try_stop -> Stop, u8[]` is the fallible form (rejection tests, sweeps, `accepted`). Exhausting MAX_STEPS is an error in both (a 100 m/s coast in no air is the test: 700 s against the 200 s the steps cover).
- Nits: 840 N is a separate rejection test, not among the sweep's nine (the nine are 0 to 800 N); the 2785/715 stop (65.501 m) is asserted against the equivalent all-rolling 3,500 N m stop (coupled 900/850, 5,000 N, 65.501 m).
- Regressions unchanged: dry 1000/600 73.491 m; wet 87.312 m; coupled 900/850 67.599 m; uncoupled 70.291 m; 100 N cap 69.660 m; 900/1400 at 5,000 N 54.482 m; 2,900 N 55.666 m; boundary 12.0687 m; engine braking 5,000 N 65.501 m; sweeps dry 70.291 to 54.482, wet 87.312, wet 450/750 113.952 to 95.756, ice 339.391 m; engine-braking sweep 52 accepted, 9 rejected, least cap 900 N.
- Mutation (the saturation precondition dropped, so the engine-off integral is taken whenever engine braking is on and an axle is over its grip): 12 checks fail (the four earlier rejections' two each, the sweep's all-rolling and both-outcomes checks, the rear-only rejection's two). Restored; the suite passes.

### Code review 5 of step 3 (FIX), fixed
- **Engine braking and the lock state made the balance discontinuous** (reviewer's probes, dry 900/850, 100 km/h, 3rd, 70 N·m: 840 N cap no root, residual +0.1096 m/s2 at the bisection's end; 700 N cap answered all rolling with half-speed torque the rolling state contradicts, 0.1407 m/s2; 2,785/715 uncoupled two roots; ice 90/85 with 0.01 N, 0.1412 m/s2). The engine-lock transition is hysteretic, so the reference no longer models it: with engine braking on, `theory::stop` covers **all-rolling stops only**, the shaft at road speed (`force_at`, one continuous balance, one root), and returns an error, never an integral, where a step's root has an axle over its grip. The half-speed and none-speed shaft code (`engine_torque_at`) is gone. With engine braking off nothing changed. The domain is in `theory::stop`'s comment and DESIGN G6, cross-referenced to §5's shaft speed. Bisection is 30 halvings (100 m/s2 / 2^30 = 1e-7, under f32 spacing at a stop's deceleration), not 40.
- **Error return** (`stop -> Stop, u8[]`, empty when accepted, as `content::load` does), chosen over an abort because Goose's harness cannot expect one and a caller has to take the error to use the stop. The rejection reads "rejected at V m/s: with engine braking the reference covers all-rolling stops only, and the front|rear axle is over its grip, where the engine-lock transition is hysteretic (DESIGN G6)".
- **G5/G6** compare with engine braking off (G5 `braking: 0`); only `theory_tests` uses engine braking, and its coupled 900/850 5,000 N stop (65.501 m) is all rolling, so nothing was reconfigured. The uncoupled 900/850 case (69.983 m, rear locked) is now a rejection test, as are the 840 N, 700 N and ice cases. **The reviewer's 2,785/715 case is inside the domain**: with the shaft at road speed it has one root, all rolling, a 65.501 m stop (the total, 3,500 N·m, is the coupled 900/850's); its locked root is the far side of the hysteresis. Tested as accepted.
- Sweep with engine braking (900/850, dry, 100 km/h, 3rd, 70 N·m, cap 0 to 6,000 N by 100 N): **52 accepted** (900 N upward), **9 rejected** (0 to 800 N; 840 N is a separate rejection test); every accepted stop is all rolling with residual under 0.001 m/s2, and no cap above the first accepted is rejected.
- Regressions unchanged: dry 1000/600 73.491 m; wet both sliding 87.312 m; coupled 900/850 67.599 m; uncoupled 900/850 70.291 m; 100 N cap 69.660 m; 900/1400 at 5,000 N 54.482 m; 2,900 N cap 55.666 m; boundary 12.0687 m (12.068722); engine braking 5,000 N 65.501 m; sweeps dry 900/1400 70.291 to 54.482 m, wet 900/1400 87.312 m, wet 450/750 113.952 to 95.756 m, ice 200/350 339.391 m.
- Mutation (the rejection disabled): 10 checks fail (the four rejection cases' two checks each, the sweep's all-rolling-with-balance check and its both-outcomes check; the sweep then accepts 61 of 61). Restored; the suite passes.

### Step 3 (brake override), measured
- `vehicle.brake_scale { front, rear }` in `content/tuning.json` (shipped 1.0 and 1.0, skelly's 900/850) and the tests' fixture: validated positive at load, refused with the key named for zero, negative, a non-number, a missing key or object, a non-object and an unknown key (`tuning_tests`); a partial override sets the rear alone (`{"vehicle": {"brake_scale": {"rear": 0.7}}}`), and a zero or unknown key in an override is refused. `rig::derive` applies it through `rig::scale_brakes`, to the pedal torque of each axle's wheels; the handbrake keeps the vehicle's torque.
- A car rebuilt as the F5 reload rebuilds it (`rig::read` on a tuning scaled 1.5 and 0.5) commands 1350 N·m at each front wheel and 425 at each rear (typed 900 and 850), handbrake torque unchanged (W3.5).
- G5 provisional (reference brakes 1000/600, uniform dry, 100 km/h, full pedal, 240 Hz × 8, drag on, no engine braking, no centre coupling): rest at 5.34 s (bound under 10 s); path to rest 73.05 m against `theory::stop`'s 73.49 m (−0.6 %, bound ±7 %); heading excursion 0.162° (≤ 2°); lateral displacement 0.085 m (≤ 1 m); no wheel locks; 4.95 s of lock samples at each wheel (≥ 2 s). The model has neither axle at its grip. Skelly's 900/850 uncoupled, in the same scenario, rests at 4.75 s after 65.2 m, 161.3° round and 7.9 m off its line, with locks; that is the baseline's reproduction, kept as the parity regression (`baseline_tests::spins_in_a_full_stop` now also checks the pedal torques it runs on are 900 and 850).
- W3.2 is re-run at both rates on the reference brakes with its lock expectation derived from the rig: the lighter rear's grip in the dive is 839 N·m against the reference's 600, so no wheel locks and all four roll (least spin shares 0.87–0.91 at 60 Hz, 0.987–0.993 at the game's step; deceleration 5.148 against the predicted 5.020 m/s², +2.5 %, bound ±8 %); on skelly's brakes the grip is 811 against 850, so the lighter rear locks as before.
- Mutations, each by hand, gates run, then reverted: scale ignored (`rig::scale_brakes` returns its rig) fails W3.5 (900 and 850 where 1350 and 425 are commanded) and G5 (the reference rig has 900/850: path 65.2 m against the 65.4–75.2 m bound, heading excursion 161°, lateral 7.9 m, locks); skelly's 900/850 uncoupled against G5 fails the path (65.2 m), direction (161°, 7.9 m), no-lock and the model's saturation check; no lock samples taken fails the 2 s sample count at every wheel.

### Revision measurements (planar speed; rest = planar < 0.05 m/s held 0.5 s)
- **Stops from 100 km/h on dry (provisional, pre-step-4 independent motors; see coupled driveline braking table below for the complete configuration):**

  | Setting | Rest at | Path | Off line | Turn | First lock | 1st shown at |
  |---|---|---|---|---|---|---|
  | 900/850 (skelly), uncoupled | 4.83 s | 67.7 m | 8.1 m | 165° | 0.85 s, rear-left; all four by 2.9 s | 87.9 km/h |
  | 900/850 (skelly), uncoupled, drag and engine braking | 4.64 s | 63.6 m | | 165° | | |
  | handbrake | 5.99 s | 88.8 m | 10.4 m | 180° | | 98.8 km/h, 0.11 s in |
  | 900/595 | 5.88 s | 81.6 m | 0.10 m | 0.16° | no lock | |
  | 900/595, drag and engine braking | | 75.0 m | | 0.17° | | |
  | 1000/600 | 5.50 s | 76.4 m | 0.09 m | 0.17° | no lock | |
  | 1000/600, drag and engine braking | 5.21 s | 70.6 m | 0.10 m | 0.19° | | |

  - The pedal-only estimate for 1000/600 is 79.1 m.
  - "Drag and engine braking" means added by the probe, the latter in a held 3rd gear stepping down below idle.
- **Stops on other surfaces**, all three balances, with drag and engine braking:
  - Wet 0.55 from 100 km/h: every wheel locks; 87.3 m; heading under 0.05°; 1st shown at 95–97 km/h.
  - Loose 0.4 from 100 km/h: every wheel locks; 117.7 m.
  - Ice 0.12 from 50 km/h: every wheel locks; still sliding at 15 s, 99 m on.
- **Coupled driveline probe (`U-YBIF2NZT4IYC7AO6_diff_probe`)**, game step (240 Hz × 8) and 60 Hz × 4 where noted, uniform dry 0.9 unless stated; built with `mise x -- goose build -o /scratch/agent2/darg/U-YBIF2NZT4IYC7AO6/U-YBIF2NZT4IYC7AO6_diff_probe /scratch/agent2/darg/U-YBIF2NZT4IYC7AO6/probe_src/U-YBIF2NZT4IYC7AO6_diff_probe.goose` and reproduced by `mise x -- /scratch/agent2/darg/U-YBIF2NZT4IYC7AO6/U-YBIF2NZT4IYC7AO6_diff_probe`:

  | Case (240 Hz × 8) | Independent (today) | Open diff + centre coupling | Locked diff + centre coupling |
  |---|---|---|---|
  | 9 s full throttle, hdg / x / max \|yr\| (>1 s) | −0.969°, −2.23 m, 0.0063 rad/s | −0.560°, −1.10 m, 0.0024 rad/s | −0.482°, −0.67 m, 0.0027 rad/s |
  | 9 s throttle 0.3, hdg / x / max \|yr\| (>1 s) | −0.039°, −0.009 m, 0.0004 rad/s | −0.039°, −0.009 m, 0.0004 rad/s | −0.002°, −0.005 m, 0.0006 rad/s |
  | L/R split 0.12 / 0.9 fwd, 0.5 s (on slabs: hdg / x) | +1.67°, +0.04 m | +0.57°, +0.01 m | +6.50°, +0.01 m |
  | L/R split 0.12 / 0.9 rev, 0.5 s (on slabs: hdg / x) | — | −0.21°, +0.005 m | −1.71°, +0.019 m |
  | L/R split 0.12 / 0.9 fwd, 5 s (z / x / v / hdg) | 25.2 m, 8.40 m, 28.9 km/h, +47.2° | 20.1 m, 0.14 m, 24.5 km/h, +0.24° | 18.9 m, 10.66 m, 15.7 km/h, −31.7° (crossed seam) |
  | L/R split 0.0 / 0.9 fwd, 5 s (z / x / v / a_[3,5s]) | 17.9 m, 5.96 m, 16.1 km/h, +0.0001 m/s² | 10.8 m, 0.13 m, 9.30 km/h, −0.0034 m/s² | 18.8 m, 10.10 m, 18.2 km/h, +0.0014 m/s² |
  | L/R split 0.3 / 0.9 fwd, 5 s (z / x / v / hdg) | 37.5 m, 10.31 m, 49.4 km/h, +31.6° | 32.6 m, 0.03 m, 43.4 km/h, −0.28° | 37.6 m, 13.42 m, 36.2 km/h, +175.0° (crossed seam) |
  | L/R split 0.12 / 0.9 rev, 3 s (z / v / hdg) | — | −6.00 m, 12.0 km/h, −0.22° | −14.4 m, 27.9 km/h, −94.7° (crossed seam) |
  | Steady corner R30 at 36 km/h (R / U / ω_in:ω_out F) | 30.27 m, 0.03°, 26.02:27.34 | 30.57 m, 0.08°, 25.97:27.31 | 41.11 m, 1.30°, 26.81:26.81 |
  | Steady corner R30 at 46 km/h (R / U / ω_in:ω_out F) | 31.08 m, 0.16°, 33.30:34.96 | 31.35 m, 0.20°, 33.25:34.92 | 47.25 m, 1.76°, 34.29:34.29 |
  | Limit corner half-lock 72 km/h (R / a_lat / ω_in:ω_out F) | 60.15 m, 6.40 m/s², 53.65:52.63 | 60.04 m, 6.38 m/s², 53.43:52.42 | 62.21 m, 6.16 m/s², 53.14:53.14 |
  | Step cost (2160 steps, warmed up; indicative) | 259.3 μs/step | 255.3 μs/step (~0 %) | 256.8 μs/step (~0 %) |

  - **F/R split grip & front overhang followed by rear unloading (open diff, measured strictly within pre- and post-step slab window, seam `z = +0.8 m`, `max_z_r < 0.4 m`, `min_z_f > 1.2 m`, `on_slabs = true`; coupling energy snapshotted strictly on accepted steps; rear-loaded share gated strictly by measured normal force `F_RL + F_RR > 100 N`):**

    | Case | Open diff (centre bypass) | Open diff + centre coupling (240 Hz) | Open diff + centre coupling (60 Hz) |
    |---|---|---|---|
    | F/R split 0.12 / 0.9 (~0.87 s, v / loaded rear share / Δω_p) | 8.59 km/h, 50.0 %, 765.4 rad/s | 13.27 km/h, 91.1 %, 6.19 max (0.02 end, `e_net_c = −26.3 J`) | 13.16 km/h, 89.0 %, 25.89 max (0.76 end, `e_net_c = −509.8 J`) |
    | F/R split 0.0 / 0.9 (~0.88–0.90 s, v / loaded rear share / Δω_p) | 6.96 km/h, 50.0 %, 986.7 rad/s | 13.24 km/h, 92.2 % (loaded 0.77 s; 91.5 % full), 7.23 max (0.01 end, `e_net_c = −34.6 J`) | 12.02 km/h, 88.5 %, 31.23 max (1.20 end, `e_net_c = −671.6 J`) |
    | Front overhang + rear unloading (0.40 s, v / loaded rear share / Δω_p) | 1.57 km/h, 50.0 %, 448.0 / 445.2 rad/s | 2.40 km/h, 91.1 % (loaded 0.36 s; 87.3 % full), 7.43 max (6.61 peak2 @ 0.317 s, 1.04 end, `e_net_c = −60.1 J`) | 2.20 km/h, 95.0 % (loaded 0.30 s; 85.6 % full), 32.36 max (25.57 peak2 @ 0.333 s, 11.07 end, `e_net_c = −984.6 J`) |

    - Front overhang + rear unloading secondary peaks (per-step tracking): at 240 Hz, `F_RR → 0 N` around `0.313 s` produces `peak2 = 6.61 rad/s` at `0.317 s` while `T_shaft = 812.0 N·m` (`F_RL = 2749.7 N, F_RR = 0 N`), before full rear unload (`0 / 0 N`) at `0.367 s`; at 60 Hz, rear normal forces drop to `0 / 0 N` at `0.317 s` while the loaded centre coupling transfers `~355 N·m`, unwinding to `peak2 = 25.57 rad/s` at `0.333 s` (`T_shaft = 922.7 N·m`, `F_RL = F_RR = 0 N`) and `11.07 rad/s` at `0.40 s`. All strict-window `max_se_c ≤ 2.5e-5 J`.

  - **Independent impulse, limiter & zero-drive checks (rounded integer step counts, 240 & 60 Hz):**
    - Zero-gravity free-floating car (open diff, 0.25 s, world-velocity orbital `L` about chassis COM): 240 Hz `J_cmd_fl = 17.149989` vs `L_w_fl = 17.149984 N·m·s` (`err = 5.0e-6`), `|L_fl − L_fr| = 0.0`, `L_ch + L_orb + ∑ L_w = −0.000198` on `68.60 N·m·s` (`0.00029 %`); 60 Hz `err = 5.9e-6`, `|L_fl − L_fr| = 0.0`, `L_total = −0.000037` on `68.60 N·m·s` (`0.00005 %`).
    - Zero-grip split (`0.0/0.9`, 1200 steps): with `rr = 0.0`, `J_fl = 836.545` vs `I_w·ω_fl = 836.540 N·m·s` (`diff = 0.0052 N·m·s`); with `rr = 0.015`, `J_fl = 945.90 > I_w·ω_fl = 836.34 N·m·s` (`v = 9.30 km/h`, `a_[3,5s] = −0.0034 m/s²` over `[3.0, 5.0] s`).
    - Airborne limiter & zero-drive guard: 240 Hz fwd `max_shaft = 187.782` vs `ω_lim = 187.773 rad/s` (`max_carrier = 53.652` vs `53.650`), rev `209.446` vs `209.440` (`59.842` vs `59.840`), zero-drive `T_shaft = 0.0`; 60 Hz fwd `187.783` vs `187.773` (`53.652` vs `53.650`), rev `209.447` vs `209.440` (`59.842` vs `59.840`), zero-drive `T_shaft = 0.0`, no NaN.
    - Dry → 0.12/0.9 → dry transition (open): recovers from `w_FL = 241.9 / w_FR = 19.0 rad/s` to `41.76 / 41.67 rad/s` (25.7 → 55.3 km/h) with no latch-up.
  - **Lock & centre stress tests (all three couplings `f, r, c`, every completed step including the last accounted for; inclusive settling windows `k + 1 >= pit_settle_at` and `rk + 1 >= win_start`; pit-lip impact-response window bounded to `35 ms` / min 2 steps on `z ∈ [6.0, 8.5] m` with `!prev_gnd && grounded` or `normal_force > 15 kN`):**
    - 240 Hz: split brake `max_dw = (2.02, 1.88, 1.16)`, `e_net = (−16.7, −11.1, −1.36) J`, `max_se ≤ 3.8e-6 J`; airborne pit (`pit_air = (35, 35)` inside `z ∈ [4.0, 6.5]`, `end_gnd = (true, true)`, `imp_win_steps = 33`, `settle_imp = 0`) `max_dw = (5.10, 7.70, 13.21)`, inclusive post-pit `[2.0, 2.5] s` `settle_dw = (0.0374, 0.0014, 0.0712)`, `end_dw = (0.022, 0.001, 0.065)`, `e_net = (−119.6, −81.6, −31.3) J`, pit-lip impact window `max_se_imp = (6.0e-8, 0.0, 0.773) J` (centre `+0.773 J` at `k = 118`, `rl_land = true`, `F_RL = 122.4 kN`, `z_RL = 6.30 m`), ordinary steps `max_se_other = (6.81e-7, 9.81e-5, 2.70e-6) J` (`≤ 9.9e-5 J`); contact reversal `max_dw = (3.72, 5.18, 2.34)`, `e_net = (−101.7, −120.2, −5.43) J`, `max_se ≤ 7.5e-6 J`; saturation (`300 N·m`, `358` sat steps each axle, `max_dw = (175.4, 175.6, 1.35)`) + release inclusive post-release window `[t_rel + 0.5 s, t_rel + 1.5 s]` `settle_win_max = (0.0038, 0.0035, 0.0049)` (settled `< 0.5` after `0.25, 0.25, 0.03 s`), `end_dw = (0.0004, 0.0009, 0.0029)`, `e_net = (−54 558, −60 616, −3.20) J`, `max_se ≤ 4.2e-6 J`.
    - 60 Hz (`ω_n = 0.40/dt = 24.0 rad/s = 3.82 Hz`): split brake `max_dw = (8.83, 6.84, 6.95)`, `e_net = (−386.0, −161.6, −50.8) J`, `max_se = 4.54e-5 J` (`≤ 4.6e-5 J`); airborne pit (`pit_air = (8, 9)` inside `z ∈ [4.0, 6.5]`, `end_gnd = (true, true)`, `imp_win_steps = 4`, `settle_imp = 0`) `max_dw = (11.80, 22.29, 38.11)`, inclusive post-pit `[2.0, 2.5] s` `settle_dw = (0.0778, 0.0772, 0.1901)`, `end_dw = (0.062, 0.051, 0.031)`, `e_net = (−577.5, −832.6, −645.3) J`, pit-lip impact window `max_se_imp = (1.1e-5, 4.951, 0.0) J` (rear `+4.951 J` at `k = 21`, following `k = 20` `~75.6 kN` front-left pit-lip impact at `z_FL ∈ [6.0, 8.5] m`), ordinary steps `max_se_other = (2.78e-6, 1.17e-5, 1.14e-6) J` (`≤ 1.2e-5 J`); contact reversal `max_dw = (21.25, 29.38, 9.56)`, `e_net = (−1129.2, −1706.9, −53.8) J`, `max_se ≤ 6.8e-6 J`; saturation (`88` sat steps each axle, `max_dw = (166.1, 166.2, 8.54)`) + release inclusive post-release window `[t_rel + 0.5 s, t_rel + 1.5 s]` `settle_win_max = (0.7128, 0.7046, 0.6362)` (settled `< 1.0` after `0.32, 0.20, 0.32 s`), `end_dw = (0.037, 0.036, 0.102)`, `e_net = (−42 897, −60 623, −134.5) J`, `max_se ≤ 1.9e-6 J`.
    - Complete-configuration dry braking `max_se_c`: 240 Hz `3.4e-6 J` (900/850), `3.1e-3 J` (1000/600); 60 Hz `+0.0586 J` (900/850), `4.5e-7 J` (1000/600).
    - Rate non-equivalence on R30 @ 36 km/h: 240 Hz × 8 `open 30.57 m / locked 41.11 m` vs 60 Hz × 4 `open 31.66 m / locked 52.23 m`.
  - **Complete-configuration braking comparison (air drag + planned off-throttle gearbox seeded in 3rd + engine braking, dry 0.9 from 100 km/h):**

    | Balance | Rate | Coupled (path / max \|hdg\| / max \|x\| / lock / rest) | Centre bypass (path / max \|hdg\| / max \|x\| / lock / rest) |
    |---|---|---|---|
    | 900/850 (skelly parity) | 240 Hz × 8 | 65.10 m, 0.24°, 0.14 m, no lock, 4.95 s | 63.50 m, 164.7°, 6.62 m, RL @ 0.72 s, 4.64 s |
    | 1000/600 (reference) | 240 Hz × 8 | 70.58 m, 0.19°, 0.11 m, no lock, 5.22 s | 70.58 m, 0.19°, 0.10 m, no lock, 5.21 s |
    | 900/850 (skelly parity) | 60 Hz × 4 | 62.81 m, 22.2°, 3.67 m, no lock, 4.88 s | 63.13 m, 141.0°, 3.28 m, RL @ 0.87 s, 4.70 s |
    | 1000/600 (reference) | 60 Hz × 4 | 67.72 m, 22.4°, 5.03 m, no lock, 5.27 s | 67.51 m, 50.2°, 5.78 m, RL @ 2.92 s, 5.20 s |

  - **Isolated mutations:** open `35/65` split on 0.12/0.9 pulls `+2.22°` at 0.5 s (`+15.4°` at 5 s); `centre_bypass = true` gives `max_prop_err = 445–987 rad/s` and `50.0 %` rear share on F/R slabs, and `164.7°` spin / RL lock @ 0.72 s on 900/850 braking; `lock_bypass = true` gives `max |Δω| = 353.6 rad/s` on split grip and `−0.56° / −1.10 m` on launch.
  - On uniform dry W2.1 `constant_drive` (490 N·m, no wheelspin): −0.223°, −0.21 m (test).
- **Steer sweeps, front slip where lateral acceleration stops rising:** about 2.2° on dry at 36 km/h, 1.7° on wet at 72, 0.9° on ice at 36.
- **Held key for 4 s, then release: today's key against a 3° window** (steady lateral acceleration, then the front slip at its largest, the settling time after release, and the heading overshoot after release):

  | Ground | Speed | Steady lateral accel. | Front slip | Settle | Heading after release |
  |---|---|---|---|---|---|
  | dry | 36 km/h | 6.41 vs 6.59 | 14.0° vs 3.8° | 0.29 vs 0.23 s | |
  | dry | 72 km/h | 6.33 vs 6.37 | 15.2° vs 3.4° | 0.66 vs 0.57 s | 5.5° vs 4.0° |
  | dry | 100 km/h | 6.46 vs 6.28 | 15.0° vs 3.4° | | |
  | wet | 72 km/h | 3.95 vs 3.96 | | 0.48 vs 0.38 s | |
  | ice | 72 km/h | 0.88 vs 0.89 | | | |
  | ice | 100 km/h | 0.89 vs 0.89 | | | |

  - At 100 km/h on dry, lateral acceleration at 1 s is 6.14 vs 7.66 m/s², and peak side-slip 2.7° vs 3.7°.
  - On ice at 100 km/h the radius is 863 m both ways.
  - Dry to ice at 2.5 s, at 72 km/h: peak side-slip 85° vs 36°, heading after release 70° vs 23°. At 36 km/h both spin.
- **Typed data, 1st-gear diagnostic probe (`U-YBIF2NZT4IYC7AO6_first_gear_probe`), and gearbox ice-launch probe (`U-YBIF2NZT4IYC7AO6_gearbox_probe`).**
  - `brakingNm = 70` and manual `shiftSimSeconds = 0.25` are in the golden (`classic_4x4_golden.json:237–251`). Skelly simulates an automatic clutch on manual-typed gearboxes (`vehicleDriveline.ts:471–482,657–660,777–781`), opening the drive completely (`drive = 0`, `braking = 0`, `revs = freeRevs(throttle)`) for `0.25 s` on each shift; skelly's automatic shifts in zero time (`vehicleDriveline.ts:626,646`).
  - **1st-gear diagnostics (`U-YBIF2NZT4IYC7AO6_first_gear_probe`):** `classic_4x4`'s no-slip 1st-gear redline equivalent is `72.43 km/h` (`2.9 × 3.5`, `5200 rpm`, `0.375 m`, not a bound on chassis speed). Today's `best_gear` holds 1st to `72.08 km/h` (dry), `72.05 km/h` (wet), `72.02 km/h` (loose), and `71.99 km/h` (half-throttle dry), while ice (`mu = 0.12`) reaches `39.41 km/h` after 12 s in 1st (establishing sustained wheelspin, not 80 km/h). Uneven ground, landings and interrupted contact under full throttle (`washboard_65kmh`, `washboard_82kmh`, `drop_landing_82kmh`, `pit_lip_82kmh`, all reaching `min_gnd = 0` airborne) record `0` steps in 1st above `72.43 km/h` (`max_v_ovr_in_1st = 72.09 / 72.16 km/h` on washboard; drop and pit never entered 1st). Brake/handbrake release into full throttle after the braking downshift holds 1st briefly under `throttle = 1.0`: `1 step` (`4.2 ms`, `v_ovr = 87.81 km/h`, `v_pln = 87.83 km/h`, `a_inst = −5.01 m/s²`, `a_01s = −5.27 m/s²`) on immediate brake release, `5 steps` (`20.8 ms`, `v_ovr = 85.90 → 85.61 km/h`, `a_inst = −5.14 → −4.85 m/s²`, `a_01s = −5.30 → −5.22 m/s²`) after +0.10 s brake, and `1 step` (`4.2 ms`, `v_ovr = 98.75 km/h`, `a_inst = −4.38 m/s²`, `a_01s = −3.13 m/s²`) on immediate handbrake release — `0` steps with positive acceleration while in 1st. The owner's 80 km/h observation is **not reproduced under uninterrupted acceleration**; tall gearing is retained as a plausible contributor.
  - **Ice-launch hunting, bounded anti-hunting recovery & G2(g) progression (`U-YBIF2NZT4IYC7AO6_gearbox_probe`, coupled driveline + proposed automatic rule + 0.25 s open-clutch shift; metric is clutch-engaged time `shift_left == 0`):**
    - 15 s full-throttle ice (`mu = 0.12`): `int = false` gives `4` up, `0` down, `end_g = 5`, `15.00 s (100.0 %)` clutch-engaged time, `end_v = 47.24 km/h`; `int = true` **without recovery rule** hunts 1↔2 (`25` up, `25` down, `end_g = 1`, `2.43 s (16.2 %)` clutch-engaged time, `end_v = 40.71 km/h`); `int = true` **with bounded recovery rule** (`vehicle.anti_hunting`: `1.15`, `1.0 m/s`, `0.5 s` hold, `2.0 s` wheelspin-inhibit cap) gives `4` up, `0` down, `end_g = 5`, `13.98 s (93.2 %)` clutch-engaged time, `max_ws_veto_s = 0.0 s`, `end_v = 47.24 km/h`.
    - 15 s half-throttle ice (`thr = 0.5`): `int = false` gives `2` up, `0` down, `end_g = 3`, `15.00 s (100.0 %)` clutch-engaged time, `47.25 km/h`; `int = true` without rule `18` up / `18` down (`39.0 %` clutch-engaged time); post-upshift hold alone still hunted 2↔3 (`9` up / `8` down, `72.4 %` clutch-engaged time); with combined bounded rule `2` up, `0` down, `end_g = 3`, `14.49 s (96.6 %)` clutch-engaged time, `max_ws_veto_s = 0.083 s`, `end_v = 47.25 km/h`.
    - 10 s rolling 55 km/h ice entry (`thr = 1.0` / `0.5`): `int = false` gives `4` up / `2` up, `0` down, `end_g = 5 / 3`, `100.0 %` clutch-engaged time, `79.71 / 79.75 km/h`; `int = true` without rule (`thr = 1.0`) gives `19` up / `18` down (`0.73 s = 7.3 %` clutch-engaged time, `57.94 km/h`); with combined bounded rule `4` up / `2` up, `0` down, `end_g = 5 / 3`, `89.8 % / 94.9 %` clutch-engaged time, `max_ws_veto_s = 0.0 / 0.083 s`, `79.40 / 79.42 km/h`.
    - Wheelspin-specific upshift suppression mutation: passes dry full-throttle launch (`1→2` at `69.85 km/h`, `2→3` at `107.77 km/h`), while on ice (`thr = 1.0` and `0.5`) stays stuck in 1st with `0` up, `0` down, `100.0 %` clutch-engaged time, `end_g = 1` — caught by G2(g)'s upshift progression bound (`end_g >= 4` full throttle, `>= 3` half throttle).
    - Partial-throttle dry shifts & recovery cases: `thr = 0.3` 1→2 at `wheel_v = 64.00 km/h` (`v_pln = 63.52`, predicted ~64.0 km/h) with `max_shift_T = 0.0 N·m` clean vs `47.80 N·m` if engine braking is left connected; `thr = 0.2` 1→2 at `wheel_v = 54.51 km/h` (`v_pln = 54.21`, predicted ~54.5 km/h); steady dry kickdown (`50 km/h` in 3rd, `dh = 0`) shifts `3→2→1` on step 1; partial-throttle `0.3` / `0.2` upshift → immediate full throttle has `0` downshifts while `downshift_hold > 0`, with `0.2` kicking down `2→1` on the first eligible step (`0.504 s` engaged, `60.80 km/h`; `0.3` accelerates in 2nd to `69.78 km/h`); ice launch (`1→5`) crossing onto dry `0.9` slab settles and returns `5→4→3→2→1` in `0.90 s` (`end_v = 64.20 km/h`); low-speed restart in 5th with `dh = 0.5 s` shifts `5→4` on the first eligible step (`t = 0.504 s`, step 121) and down to 1st; stationary 5th-gear split-grip (`0.0/0.9`, `thr = 0.5`, `dh = 0.5 s`) shifts `5→4` at `t = 2.504 s` (`0.5 s` hold + `2.0 s` wheelspin inhibit) vs `0` downshifts unbounded.

### Step 4 (coupled driveline), measured
- **Rig and tuning.** `vehicle.differential` (`"open"` | `"locked"`, `tuning::Differential`, validated, shipped `"open"`, partial-overridable) reaches `rig::Rig.driveline.differential`, which `rig::read` builds on every F5 reload. `rig::Rig.links` holds the typed vehicle's couplings (`Vehicle.outputs`, `Vehicle.coupled_legs`) as power-dual gains, skelly's `couplingsOf`: the 4x4's one coupling joins the rear prop shaft (the typed vehicle lists the rear's output first) and the front's, each its axle's two wheels at a gain of half the final drive, 1.75. A coupling of more than two shafts is refused by the rig (the 4x4 has two; a third shaft has no gate). `rig::Driveline` also carries the coupling's and the axle lock's torque limits (`CENTRE_MAX_TORQUE`, `AXLE_LOCK_MAX_TORQUE`, 4000 N m, mechanism limits named in `rig.goose` since the rig carries them for G4b's 300 N m saturation test) and the seams PLAN's isolated mutations set on a copy of the rig: `centre_bypass`, `lock_bypass`, `open_left_share`.
- **The coupling primitive** (`src/coupling.goose`: `COUPLING_HZ` 15, `OMEGA_DT_MAX` 0.40, `begin`, `finish`, `reduced`, `energy`, `Coupling { twist, last_dw, last_tau, active, work }`; `work` is the zero-order-hold estimate −τ·Δθ of the step finished, kept for G4b's loaded-work envelopes). Free pair of inertias 0.3 and 0.5 kg m², an initial 12 rad/s apart, stepped as the car steps it, at 240, 120, 60, 30, 10 and 1 Hz: ω_n 94.25 rad/s at 240 Hz (ω_n·dt 0.3927) and 0.40/dt at every rate from 60 Hz down (24 rad/s at 60 Hz); the most energy any step adds to the shafts and twist 1.9e-6 J (the bound is 1e-3), the energy never above its start (−12.57 to −12.63 J at the end), the angular momentum drifts 1e-6 N m s, the speed difference ends under 0.0002 rad/s after 4 s (or 40 steps), and crosses zero once, by 0.102 of where it began at every rate: a critically damped spring's e^-2 is 0.135, so the pair is not monotone and the test bounds the crossing, not "never grows".
- **The seam and the car's driveline** (`wheel::Command { drive_torque, brake_torque, steer_angle }`; `car::apply(car, c, dt)`, `car::plan`, `car::finish(car, dt)`). A wheel's drive is an equal and opposite `physics::apply_torque` pair on the wheel (about its joint frame's z) and the chassis, continuous over the 8 sub-steps; its brake is the spin motor at speed 0 with `brake_torque` as its limit. `car::plan` takes the gear (redline-aware `best_gear`: each gear's torque scaled by its limiter share), one signed gearbox output `T_shaft = dir·|thr|·engine_torque(revs)·ratio·limiter_share` (no engine braking until step 5; a brake or the handbrake zeroes the throttle), gives each wheel `T_shaft·drive_share·final_drive`, adds each typed coupling's `τ` on its first shaft's wheels by their gains and `−τ` on the second's, then divides each driven axle's torque in halves (open) or in halves with a lock's `τ` (locked). `car::finish` follows `physics::step` and moves every engaged coupling's twist on, `car::place` clears them. Their state and the last step's torques (`Car.links`, `Car.locks`, `Car.delivered`) are public for the gates. `sim::step` and `scenario::step` call `apply` then `finish`.
- **Baselines flipped by the coupling** (the reproductions that need the shafts independent run on `scenario::uncoupled(r)`, `driveline.centre_bypass = true`). On the bypassed rig: 1st first shown in the full-pedal stop at 86.4 km/h, the slowest wheel's tread then at 0.457 of road speed (was 87.9, 0.482), under the handbrake at 98.5 km/h (was 98.8); the 900/850 stop 4.75 s, 65.2 m, 7.9 m off its line, 161° at rest (was 4.83 s, 67.6 m, 8.1 m, 165°), the locks RL 0.867 s at 2.4°, FL 2.00 s at 37.2°, RR 2.77 s at 79.5°, FR 2.92 s at 89.1° (was 0.854/2.4°, 1.975/37.0°, 2.733/78.9°, 2.883/88.2°), centre of mass on the midline 148.9° (was 155°); the full-throttle drift −0.964°, −2.07 m (was −0.969°, −2.23 m). The spin is chaotic in its detail, so the figures moved with the new gear rule and the torque seam and the baselines' bounds hold unchanged. On the coupled rig: the full-throttle drift is −0.572°, −1.07 m (probe: −0.56°, −1.10 m), and the 900/850 stop (G5's parity regression) rests at 5.05 s after 67.20 m, 0.21° and 0.12 m off its line, no wheel locking; `theory::stop` with the coupling at its physical limit (`theory::centre_force_cap`, 37.3 kN) gives 67.60 m (−0.6 %). At 60 Hz × 4 the 900/850 stop turns 23.1° and the reference 21.8° (probe 22°): rest and no lock are gated, the heading is not.
- **Existing tests whose expectations the coupling changed**, each re-derived from what the coupling does, W11.1 alone relaxed: W2.3 (a torque past any grip: the open differentials let the wheel that loses its grip take the axle's torque and the redline limit, on the shafts' mean, closes on the wheels that spin: 0.095 of grip; with the axles locked 0.986, the bound 0.9–1.02, and the open figure recorded); W3.2 (skelly's 850 N m locks the rear left wheel uncoupled, as before, and no wheel locks coupled; each balance runs both ways; deceleration 5.60 against 5.48 predicted coupled, 5.56 uncoupled); W3.3 (the handbrake on the rear alone: 3.24 m/s² uncoupled against 3.14 predicted; 5.52 coupled, 1.76 times the rear alone's, every wheel rolling at 0.89 of road speed or better, the front wheels dragged by the transfer case); W11.1 (the car rolls back 1.16 m after the wall against 0.69 uncoupled: the 0.5 m/s rebound over rolling resistance, bound 1.0 → 1.5 m; the non-continuous control no longer bounds the front tyres' reach past the far face, 0.45 m coupled against −0.06 uncoupled, which is chaos of a 0.4 m step into a 0.05 m wall and no claim of the control); the W2.4 gear test asks `best_gear` of an unlimited shaft, which is the torque rule it hand-works.

### Design measurements (ff4720e; the stop rows were void and are replaced above)

- **Rig.** 1687 kg; wheelbase 2.54 m; centre-of-gravity height 0.648 m; rear share 0.495. Centre x −0.023 m. Corner shares FL 0.244, FR 0.261, RL 0.239, RR 0.256. Frontal area by skelly's rule 2.11 × 1.85 = 3.91 m².
- **Full throttle.**
  - 1st to 72.1 km/h; shifts at 72, 109, 148 and 201 km/h.
  - 0–100 km/h in 6.39 s.
  - Launch wheelspin: wheels at 53 km/h against the car's 34 km/h at 2 s.
  - Heading −0.97° and x −2.23 m at 9 s.
- **Coast from 100 km/h.** 0.143 m/s² (rolling resistance only), in 2nd.
- **Steer sweeps.**
  - Peak lateral acceleration: 0.679 g at 36 km/h, 0.655 g at 72 km/h, 0.678 g at 100 km/h.
  - U at 72 km/h: 0.016° at 0.08 g, 0.08° at 0.34 g, 0.33° at 0.47 g, 1.0° at 0.59 g.
  - At the limit the front slips 3.5–4.2° and the rear 1.65°.
  - Below the limit the slip angle is 0.05° at 0.08 g: an order-of-magnitude stiffness of about 100·Fz per rad, against the 4.17·Fz of skelly's lateral law. This is not a measured derivative.
  - Roll is linear, 0.19° to 3.06°.
- **Constant steer for a 30 m radius, speed ramped.** The radius holds at 30 m up to 0.4 g and reaches 39.9 m at 0.6 g.
- **Understeer candidates at 72 km/h**, peak lateral acceleration:

  | Change | Peak |
  |---|---|
  | base | 0.655 g |
  | centre of mass 0.3 m forward | 0.661 g |
  | centre of mass 0.3 m back | 0.639 g |
  | front tyre +10 % | 0.717 g |
  | contact 60 Hz | 0.662 g |

- **Held key**, radius done against radius asked, then front and rear slip:
  - 72 km/h (half lock): 60.2 m against 9.3 m; front slip −14.6°, rear −1.7°.
  - 100 km/h: 117 m against 11.1 m.
  - 36 km/h: 15.0 m against 7.0 m.
  - 36 km/h on ice: 111 m against 7.0 m.
  - At 0.95 of the peak's steer at 72 km/h: 77 m against 61.5 m.
- **Drift options at 9 s full throttle**, heading and sideways:

  | Option | Heading | x |
  |---|---|---|
  | none | −0.97° | −2.23 m |
  | yaw assist k = 0.5 s | −0.57° | −1.50 m |
  | yaw assist k = 2 s | −0.37° | −0.91 m |
  | yaw assist k = 8 s | −0.26° | −0.48 m |
  | 16 sub-steps | −0.70° | |
  | contact 60 Hz | −1.19° | |
  | centred centre of mass | +0.013° | 0.016 m |
  | drive shares by load | +0.11° | 0.21 m |


- **Slip-curve spike** (friction = μ·clamp(s, 0.05, 1), with s skelly's combined slip; the floor-free min(1, s) is unmeasured):
  - At 72 km/h: the front slip runs 0.3° → 10.3° at 0.66 g; U 0.17° → 1.23°; side-slip −7.8° at the peak.
  - At 100 km/h: peak 0.629 g.
  - 0–100 km/h in 7.19 s, against 6.39 s unscheduled (12.5 % slower).
  - Drift −3.75° (x −6.75 m); with drive shares by load, +0.37°.
  - Full pedal: 103° spin with skelly's brakes, and also with the rear at 0.7.
  - Held key at 72 km/h: side-slip −45°, a spin.
  - At the peak's steer: R 82.9 m against 58.5 m.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the automatic gearbox follows skelly's automatic rule (pullIn with the limiter, the typed automatic margin or, for a manual-typed vehicle, the 5 % bench fallback, hold off throttle), plus an over-rev guard on planar road speed, skelly's open-clutch shift (`shift_interruption = true` shipped default: `drive = 0`, `braking = 0`, `revs = freeRevs(|throttle|)` for `shiftSimSeconds = 0.25 s`), and the bounded anti-hunting recovery rule (empirical calibrations in `content/tuning.json` under `vehicle.anti_hunting`: bounded wheelspin downshift inhibit up to `2.0 s` + `0.5 s` post-upshift engaged hold under throttle). It exposes held gear, shift state and an inhibit for S5b.
- [ ] decision: air drag and engine braking follow skelly's rules, with values from the typed vehicle and `vehicle_tuning`'s pinned stand-ins
- [ ] decision: reverse is a latch in the sim, entered under `reverse_below` of planar speed with the brake held and the throttle off, held while they stay so, cleared by release, throttle or reset
- [ ] decision: the coupled driveline (one signed engine output through the gearbox, typed centre coupling, and open/locked per-axle differentials via equal-and-opposite `apply_torque` across all 8 sub-steps, with wheel brakes applied separately via Box3D's spin motor) replaces independent per-wheel spin motors in `car.goose`; shipped defaults are `differential = "open"`, `brake_scale = 1.0/1.0` (skelly's 900/850 N·m, kept tunable in `content/tuning.json`), `shift_interruption = true`, and `steering_aid = "keys"`, with parity/override settings gated alongside them
- [ ] decision: the steering aid stays on the input side (D-F3G7J4PTL2L7V7IN) and keeps the key's steer within a 3° window of the front axle's course while leaving the stick raw (pipeline (a) shipped default)
- [ ] decision: the tyre stays Coulomb in S5a; progressive slide (slip-curve spike) is deferred to backlog against G10's baseline and PLAN's kill criteria
- [ ] decision: the debug overlay gains a `0.1 s`-smoothed fixed-step acceleration readout (`sim::acceleration`) and `darg.goose` pauses stepping when the window loses focus (`!scripted && !gfx::focused()`, freezing the overlay on `last_stepped_cmd` and discarding both unfocused and first-focused-frame `delta_time()`) so the owner can capture readouts during `s5a-feel`
- [ ] decision: `vehicle.brake_scale` multiplies each axle's pedal torque over the typed vehicle's and leaves the handbrake as typed: the scale is the pedal's balance, and the handbrake's job is to lock the rear
- [ ] learning: a tiny change to a coarse landing cell flips its outcome: W8's 2.0 m drop at 60 Hz × 4 sinks 7.5 mm without the air and 85 mm with the car's drag, with the flip between 0.5 and 0.6 of the drag, so the coarse cells test the joint in still air and the game's step holds the landing with the air
- [ ] learning: equal drive torques do not give equal ground forces; the 4x4's full-throttle drift builds during wheelspin, and W2.1's constant drive does not show it
- [ ] learning: braking measures need planar speed and a sustained rest; signed forward speed passes zero in a spin
- [ ] learning: the 4x4's hard-stop spin starts with a rear wheel locking under uncoupled (independent-motor or centre-bypassed) 900/850 brakes while the car is near straight; the off-centre centre of mass is not needed for it, and skelly's coupled transfer case prevents rear-only lock at the 240 Hz × 8 game rate
- [ ] learning: the gearbox drops to 1st as the brakes slow the wheels, before any wheel locks
- [ ] learning: a latch is needed to hold reverse on planar speed; a stateless rule hovers at the threshold
- [ ] learning: a steering aid cannot raise the Coulomb tyre's cornering limit; it removes front scrub and shortens recovery
- [ ] backlog: slip-curve tyre spike (progressive slide), gated against G10's baseline and PLAN's kill criteria
- [ ] backlog: ABS as an alternative to brake balance, for steering under full pedal on low grip
- [ ] backlog: tell S5b that drag changes J1's lip speed (B-FT6UP4XCLR5DH2AK) and that the gearbox interface is ready for its in-air inhibit and low-range selector
- [ ] backlog: S5b driver lock control (key, optional speed refusal, HUD), on the low-range pattern
- [ ] backlog: cross-slice note for S5b (and S5c): with open differentials, redline limiting acts on shaft/carrier speed rather than the fastest individual wheel (update S5b R8.5's fastest-rim assertion and low-range motor-target check); recheck S5b's climb and landing predictions after centre coupling; re-check `vehicle.anti_hunting` recovery on steep slopes and hill starts in S5b (S5a does not simulate slopes, hill starts, or mud, and its automatic engine model does not stall); include differential and centre-coupling state in S5c's reset and isolation checks

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 design: measured coast, gearing, understeer sweeps, drift, braking and a slip-curve spike; wrote DESIGN.md and PLAN.md
- 2026-12-16 design revised for astra's FIX review: re-measured stops, drift and the steering aid; kept the baselines as tests; set the gearbox interface for S5b
- 2026-12-16 design revised for astra's second FIX review: steering law in the command's conventions, the reverse latch, the reference configuration for gates, independent bounds; the baselines now record lock order, rest and the held key through the bindings
- 2026-12-16 design revised for astra's third FIX review: steps ordered so each gate's configuration exists first; the aid's two input pipelines; G7 and G8 bounds the physics can meet; the reverse latch on reset; owner-option consequences
- 2026-12-16 design revised for astra's fourth FIX review: G1's provisional form at step 2; neutral first in the aid's targets; G8's countersteer checked frame by frame
- 2026-12-16 design revised for astra's fifth FIX review: the countersteer oracle uses each pipeline's own target and a piecewise deadline across centre; held for the owner's answers
- 2026-12-16 design revised: replaced rejected load-split assist with per-axle differential (open default, locked mode), measured via U-YBIF2NZT4IYC7AO6_diff_probe, updated G4/G4b and removed drift owner question
- 2026-12-16 design revised for astra's FIX review of 7b09b08: unified signed engine output and separate wheel brakes via apply_torque + spin_motor, added skelly's typed centre coupling, passive energy-bounded torsional couplings (Jury stability + stored-twist energy clamp, engaged under brakes), separated physical invariants from trajectory calibrations, ran isolated mutations, and logged S5b/S5c cross-slice note in Harvest
- 2026-12-16 design revised for astra's FIX review of 3cf091d: rate-adapted compliant torsional coupling (ω_n = min(2π·15, 0.40/dt), safe at 240 and 60 Hz) with pre-step free-pair passivity bound and scoped compliant approximation, real dt passed through car::apply, independent 0g wheel/chassis impulse and rr=0/0.015 tests, airborne/reverse limiter & zero-drive guard, separated forward/reverse G4b expectations, F/R measured strictly on assigned slabs, genuinely airborne pit wheel + contact reversal + saturation release stress tests, G5 centre-bypass mutation, G6 centre-transfer demand model, and complete-configuration braking comparison (drag + planned gearbox + engine braking) at 240 and 60 Hz
- 2026-12-16 design revised for astra's round-3 FIX review of c5333f6: measured all three couplings (f, r, c) including the final step in every stress scenario, physically justified the O(dt) vertical pit-lip ZOH reversal residual (+4.95 J on 60 Hz rear lock = 0.6 % of −832.6 J net dissipation) while tightening non-impact residuals to ≤ 1e-2 J, added separate saturation-release and 60 Hz unloaded-front recovery criteria, enforced pre- and post-step F/R slab windows and geometric pit crossing/recovery, separated physical invariants from numerical/rate-dependent coupling envelopes and game-rate Coulomb-tyre calibrations (explicitly noting handling is not rate-equivalent: locked R30 41.1 m at 240 Hz vs 52.2 m at 60 Hz), and addressed all probe and doc nits
- 2026-12-16 design revised for astra's round-4 FIX review of c962d5b: separated proven free-pair passivity from estimated loaded-step work (making single-step and cumulative loaded-work caps explicitly empirical regression envelopes, restricting the elevated pit cap to observed impact/reversal steps, dropping the 5 %·|E_net| bound and 4× dt scaling claim, and accounting for 60 Hz 900/850 braking +0.0586 J), measured explicit post-release and post-pit settling windows to substantiate no rebound, reported the unloaded-front time history showing continued engine forcing rather than free decay and classified its limits as scenario regression envelopes, snapshotted strict-window F/R coupling energy on accepted steps only, moved sampled airborne counts, numerical endpoint tolerances and loaded-work checks into numerical envelopes, and resolved all three nits (two brake balances with ABS separate, no 4× dt claim, PLAN verification summary)
- 2026-12-16 owner (s5-decisions sheet): a-braking skelly's 900/850 with the coupled shafts (owner asks that it stay tunable); a-engine keep skelly's curve and judge it after drag and engine braking; a-shift a drive cut at each shift (owner: skelly simulates a clutch); a-first-gear 1st at about 80 km/h was seen while accelerating, a cause the braking and handbrake probes do not cover (owner asks for an acceleration readout in the debug overlay, and a pause on unfocus to capture it); a-steering aid on the keys, stick raw; a-slide progressive slide deferred
- 2026-12-16 design revised for astra's round-5 FIX review and owner s5-decisions answers: explained overhang-then-rear-unloading secondary peaks (6.61 rad/s @ 0.317 s at 240 Hz, 25.57 rad/s @ 0.333 s at 60 Hz) and gated rear torque share strictly by measured normal force (F_RL + F_RR > 100 N); replaced unrestricted reversal predicate with bounded 35 ms / min-2-step pit-lip impact-response window (z ∈ [6.0, 8.5] m + landing/force > 15 kN, 0 settling steps, recomputed max_se_other ≤ 9.9e-5 J / 1.2e-5 J); fixed settling-window off-by-ones (k + 1 >= pit_settle_at, rk + 1 >= win_start) and both nits; folded all owner decisions into DESIGN/PLAN/STATE (skelly's open-clutch 0.25 s shift with drive=0 & braking=0, 1st-gear acceleration probe, overlay accel readout + host pause on unfocus in S5a, progressive slide deferred to backlog, shipped defaults set)
- 2026-12-16 design revised for astra's round-6 FIX review: marked owner's 80 km/h-in-1st observation not reproduced under uninterrupted acceleration (retaining tall 72.43 km/h no-slip redline equivalent as plausible contributor) and added brake-release-into-throttle (4.2–20.8 ms in 1st under full throttle, 0 steps positive accel) and uneven-ground/landing/pit cases (0 steps > 72.43 km/h) to `U-YBIF2NZT4IYC7AO6_first_gear_probe`; reproduced open-clutch ice-launch hunting in `U-YBIF2NZT4IYC7AO6_gearbox_probe` (25 reversals, 16.2 % drive on full-throttle ice; 7.3 % on rolling 55 km/h ice), specified and verified combined anti-hunting recovery rule (wheelspin downshift inhibit + 0.5 s post-upshift engaged hold → 0 reversals, 89.8–96.6 % drive, dry kickdown unaffected), added G2 (b′) partial/off-throttle shift engine-braking disconnect check and G2 (g) sustained ice-launch regression, and labeled partial-throttle crossover speeds as predictions; specified `last_stepped_cmd` overlay freeze and resume-frame `delta_time()` discard with full host pause tests; resolved all three nits (~390 N·m 2nd-gear torque, full-throttle overspeed approximation vs skelly's overrun blend, initial contiguous loaded interval & retriggerable 35 ms impact window)
- 2026-12-16 design revised for astra's round-7 FIX review: moved empirical anti-hunting calibrations (`1.15`, `1.0 m/s`, `0.5 s`, `2.0 s` wheelspin-inhibit cap) into validated `content/tuning.json` (`vehicle.anti_hunting`) per `PILLARS.md`; documented and gated the deliberate 0.5 s post-upshift kickdown trade-off (dropping the broad unaffected-kickdown claim) and bounded wheelspin-inhibit recovery (`wheelspin_inhibit_max_s = 2.0 s`, recovering stationary 5th-gear split-grip spinning at `t = 2.504 s` while uniform ice launches peak at `max_ws_veto_s = 0.083 s`); added G2(g) recovery cases (partial-throttle 0.2/0.3 upshift → immediate dry kickdown with hold active, ice launch → restored dry grip returning to 1st in `0.90 s`, low-speed restart in 5th with `0.5 s` hold downshifting at `0.504 s`, and stationary split-grip spinning recovery) and recorded the slope/hill-start limitation for S5b; added G2(g) upshift-progression bounds (`>= 4th` full throttle, `>= 3rd` half throttle), wheelspin-specific upshift-suppression mutation, and renamed the metric to clutch-engaged time; expanded `U-YBIF2NZT4IYC7AO6_gearbox_probe` with the complete interruption-off matrix, 0.2-throttle, hold-only, recovery cases, and mutation; resolved all four nits (`STATE.md:13` keeps 80 km/h observation open through `s5a-feel`, `DESIGN.md:68` includes G2(g), `PLAN.md` step 8 calls aid-off provisional, `PLAN.md` step 5 preserves the complete probe matrix in tests)
- 2026-12-16 design approved by astra round 8 (6d97b9a); implementation starts at PLAN step 1 with the pi Sonnet coder, each step reviewed by astra
- 2026-12-16 PLAN step 1 done: `scenario` (uniform materials, legal seeded gears, held-speed runs, runs through the bindings at a frame rate), `motion` (rest, path, lateral and heading excursion, lock samples, slip, front course, moving mean, peak, plateau, progression), `theory` (drag, engine braking, gear rule, launch and top-speed integrals, the stop's force balance, friction circle) with helper and hand-worked tests; the baselines moved onto the helpers
- 2026-12-16 PLAN step 2 done: `rig::Air` (density and coefficient from `vehicle_tuning`, the frontal area from every fitting's boxes), `car::drag` on the chassis's centre of mass, G1 in its provisional form (rolling alone, drag, in the air, the drag-limited top speed) with drag-removed and planar-only mutations; the wheel-mechanism tests that predict no air run in still air
- 2026-12-16 PLAN step 3 done: `vehicle.brake_scale` (validated, partial-overridable, applied by `rig::scale_brakes`, rebuilt on reload), G5 in its provisional form on the reference 1000/600 brakes with its three mutations, W3.2 re-derived for the scale
- 2026-12-16 review-2 fix: the centre coupling carries no more than the receiving axle can absorb (900/1400 stop 54.482 m, both axles locked); `front_saturated`/`rear_saturated` renamed `front_locked`/`rear_locked`
- 2026-12-16 review-5 fix: the braking reference's domain with engine braking is all-rolling stops (shaft at road speed), rejected by an error return otherwise; the half-speed shaft logic removed
