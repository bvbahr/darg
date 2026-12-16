# Design

## Problem
W proved the 4x4's parts on level ground, with level four-wheel landings. The proving ground (content/course/grades, rough, jumps, rollover) asks for more: hills to 100 %, cross slopes, kerbs to 0.5 m, humps and washboards, ledges and gaps, two kickers, and rails to trip a sliding car. Nobody yet knows where the 4x4 climbs, holds, rolls or breaks there, or whether those limits are physics or the solver. D-RVOUF5ERZNJVVNK6 also keeps the Box3D wheel joint until a test shows it failing, so S5b has to find that failure and pin it.

## Approach
Every gate runs on the 4x4 at the game's step (240 Hz × 8, D-WLIIH7NBQGAYV46D) and names it (D-2DG5BJ2GEKOAFV5T); 60 Hz figures are recorded where they explain something, never gated.

The gates drive test-owned worlds that copy each course feature's shape (a slab for a kerb, a hull for a hump or kicker, a tilted ground for a hill), not the shipped course: the tests' rule is that a designer's edit to content/ never fails a behaviour test.

Where physics gives a limit, the bound comes from a theory function that reads the rig: tyre friction times ground friction (multiply mixing, D-D6H3QNYNRVQ63EBN), axle loads with load transfer, the static stability factor, the critical sliding velocity of a tripped car, a projectile's flight. So when S5a retunes the tyre or drivetrain, the bound moves with the car rather than going stale. The bounds that depend on power and gearing (how steep it climbs from rest, the lip speed, the overspin a held gear allows) are marked as tuning-dependent. S5b merges after S5a and measures them again before closing.

The car changes in one place, for B-DTCOKS3Q6YYFOX7M. car::apply keeps the gear it has while no driven wheel touches the ground, and otherwise picks it as now. The wheel seam already decides `grounded` from contacts (L-7GPZS5R3EZML2HV3), so the gearbox asks the wheels and owns no contact logic.

No content changes for the gates. J1's start and note wait on the owner (see For the owner), after S5a.

## Gates
μ is the mixed friction: tyre 0.775 × dirt 0.65 = 0.504. SSF = half track / centre-of-mass height = 0.743 / 0.648 = 1.147. Every row is at 240 Hz × 8 unless it says otherwise. "Theory" means a function of the rig in tests/theory.

### R1 Slopes (grades.json hills and cross slopes, on dirt)
| Gate | Scenario | Bound | Source | Measured |
|---|---|---|---|---|
| R1.1 climbs | from rest, full throttle, grade 0.7 μ | mean up-slope speed over 5–10 s ≥ 2 m/s | measured margin: it stalls at 0.45 = 0.89 μ | 0.4: 4.9 m/s; 0.3: 12.9 m/s |
| R1.2 refuses | from rest, full throttle, grade 1.1 μ | up-slope travel over 10 s ≤ 0 | physics: tanθ ≤ μ with every wheel driven | 0.55: −15.6 m |
| R1.3 handbrake holds | rear-only handbrake, nose up and nose down, at 0.9 × theory | travel 2–8 s ≤ 0.05 m | physics: rear-axle friction with load transfer; theory 0.286 up, 0.221 down | up holds 0.25, slides 0.30; down holds 0.20, slides 0.25 |
| R1.4 handbrake slides | as R1.3 at 1.2 × theory | travel 2–8 s ≥ 0.5 m | physics, as R1.3 | up 0.35: −15 m; down 0.25: 6 m |
| R1.5 descends | from 8 m/s down a 0.3 grade, pedal | distance to under 1 m/s within 0.8–1.2 × v²/2g(μcosθ − sinθ) | physics (all-wheel braking; theory takes the lesser of brake torque and friction) | 17.0 m against 16.45 |
| R1.6 no free energy | coasting 3 s down 0.1 and 1.1 μ | speed gained ≤ 3 g sinθ | physics: drag only takes energy away | 2.40 ≤ 2.93; 13.3 ≤ 14.2 |
| R1.7 cross slope | 5.6 m/s along a 0.3 bank, throttle 0.3, 8 s | heading change ≤ 10°, drift across ≤ 5 m, lean < static tipping angle (48°) | measured margin (3°, 2.5 m, 18°); tipping from theory | 0.5 bank turns 31° downhill |

R1.1 and R1.7 depend on tuning: R1.1 on idle torque, first gear and drive share, R1.7 on the tyre's side response. S5a owns both, so S5b measures them again after S5a merges. R1.2 to R1.6 move with the rig's friction and brakes.

### R2 Kerbs (rough.json kerbs: tops 0.05 to 0.5 m, 12 m wide), straight on, coasting
| Gate | Scenario | Bound | Source | Measured |
|---|---|---|---|---|
| R2.1 road kerbs | 0.05 and 0.10 at 33.3 m/s | finite; keeps ≥ 0.8 of its speed; lean ≤ 10°; top ≤ 0.5 m over standing; tyre into kerb ≤ 0.05 m; joint separation 4 s on ≤ 0.005 | W11.3 depth 0.05 and W8 settle 0.005; the rest measured margins | 0.89 of speed, 4.5°, 0.43 m, 0.005 m |
| R2.2 half-wheel kerb | 0.19 at 22.2 m/s | finite; climbs over (keeps ≥ 0.5 of its speed); lean ≤ 15°; tyre into kerb ≤ 0.05 | measured margin | 0.72, 11.3°, 0.005 |
| R2.3 kerb as a wall | 0.30, 0.375, 0.50 at 11.1 and 22.2 m/s | finite; climbs, hangs, stands against it or rebounds, never passes through; rebound ≤ 0.15 of approach; tyre into kerb ≤ 0.1 m; end lean ≤ 30° | W11.3's outcomes, MAX_REBOUND and lean; W11's TUNNELLED 0.1 for depth | depth ≤ 0.065; rebound ≤ 0.036; end lean ≤ 1° |
| R2.4 peak joint hold | 0.10 and 0.19 at 16.7 m/s | peak hub off its line ≤ 0.03 m | W8's peak separation bound | 0.006, 0.014 |

Above about 22 m/s the peak separation passes W8's 0.03, and at 27.8 m/s the 0.19 kerb launches and rolls the car. That is the failure R9 pins, so R2 holds the speeds below it.

### R3 Bumps (rough.json humps and washboards), on dirt
| Gate | Scenario | Bound | Source | Measured |
|---|---|---|---|---|
| R3.1 humps | 0.05, 0.10, 0.15 (4 m base, 1 m top) at 25 m/s, coasting | finite; chassis never touches (clearance > 0); lean ≤ 10°; travel never past the upper limit by > 0.03; peak separation ≤ 0.03; keeps ≥ 0.9 of speed; separation 4 s on ≤ 0.005 | W8 overshoot/separation; the rest measured margins | clearance 0.13, lean 5.3°, travel 0.10 short of the stop, separation 0.024, 0.963 of speed |
| R3.2 washboard | w1 (0.05 every 1.2 m) at 22.2 m/s, throttle 0.5 | as R3.1 | as R3.1 | separation 0.017, lean 1.5° |

w2 (0.08 every 2.4 m) at 30 m/s drives the hub 0.096 m off its line, which is R9's mode again. It is measured and not gated.

### R4 Landings: dropped posed (B-EA6ZAZUCLD7INNAF)
Dropped from 2.0 m (W8's structural height) in each pose, and from 6.6 m (as hard as J2's 11 m/s touchdown) level and rolled 30°, coasting.
| Gate | Poses | Bound | Source | Measured at 2.0 m (6.6 m) |
|---|---|---|---|---|
| R4.1 wheels first | nose up 15°, nose down 30°, rolled 15° and 30° (one side first), three wheels (8°/8°), one wheel (−12°/12°) | finite; sink ≤ 0.05; fastest rise ≤ 1.05 × fall; peak over upper ≤ 0.03; peak separation ≤ 0.03; lean ≤ pose + 5°; 4 s on: pitch and roll ≤ 0.5°, height within 0.01, vertical speed ≤ 0.02, separation ≤ 0.005 | W8's bounds (MAX_SINK, ENERGY_SLACK, overshoot, settle) | sink ≤ 0.012 (0.027); separation ≤ 0.014 (0.028); over upper ≤ 0.004 (0.014); end lean ≤ 0.04° |
| R4.2 on its side, on its roof | 90° and 180° | finite; chassis into the ground ≤ 0.05; stays as it lies (end lean within 5° of where it came to rest); peak separation ≤ 0.03 | W8 sink; physics (no energy to right itself) | separation ≤ 0.019; ends at 94° and 179° |

W8 gated speed 4 s on, but here it does not hold: a nose-down or one-wheel landing turns fall into roll, and a free-rolling car keeps it (0.37 to 1.9 m/s at 4 s). So R4 holds vertical speed, pose and height. W8's clearance bound is left out because at 2.0 m the chassis meets the ground, as W8's own structural drop does.

### R5 Jumps (jumps.json J1 and J2: 5.5 m run-up, rise 1.2 and 2.0 m) onto flat ground, full throttle
| Gate | Scenario | Bound | Source | Measured |
|---|---|---|---|---|
| R5.1 flight | J1 at 23.6 and 29.7 m/s; J2 at 27.8 m/s | airtime within 0.85–1.15 × a projectile's from the measured take-off velocity | physics; air drag (S5a) shortens it by about 2 % | 1.04–1.07 × theory on all six runs |
| R5.2 landing | as R5.1 | finite; sink ≤ 0.05; never rolls over (lean < 90°); 4 s on: lean ≤ 2°, separation ≤ 0.005 | W8 | J1: sink 0.022, lean ≤ 18.7°; J2 100: sink 0.046, lean 50° |

J2 at full throttle lands its wheels overspun, which sets its sink of 0.046 and an axle 18° off line. R8 changes that, so R5.2's sink bound on J2 gets confirmed after R8, in plan step 6.

### R6 Rollover
| Gate | Scenario | Bound | Source | Measured |
|---|---|---|---|---|
| R6.1 course surfaces slide first | full lock, throttle ramped, on asphalt (0.9) and dirt | inner wheels never both off the ground; never past 90° | physics: μ (0.70, 0.50) < SSF (1.147), so it slides before it tips | peak lateral 0.65 g and 0.53 g, slides at 16° |
| R6.2 grip ground tips at SSF | as R6.1 on ground friction 10 | inner wheels lift at a lateral acceleration within 0.8–1.0 × g·SSF | physics; the band is W12's tilt band | 1.03 g = 0.90 × SSF |
| R6.3 tripped on a kerb | sliding sideways on ice (μ 0.093) into a 0.15 m kerb | does not pass the balance angle (64.5°) at 0.9 × CSV; passes it at 1.1 × CSV | physics: critical sliding velocity (angular momentum about the kerb edge, energy to lift the centre over it) = 9.46 m/s | rolls between 9.0 and 9.5 m/s |
| R6.4 tripped on a rail | as R6.3 into rollover.json's 0.27 m rail | does not tip at 0.7 × CSV; tips at 1.1 × CSV | CSV 13.74 m/s; the 0.7 lower band is a measured margin | tips between 10 and 11 m/s (0.77 × CSV); onto its roof from 15 |

R6.3 and R6.4 depend on how the tyre's side meets the kerb face (tyre_sides, S5a's slip work), so they are measured again after S5a.

### R7 Recovery
| Gate | Scenario | Bound | Source |
|---|---|---|---|
| R7 reset from overturned | in the sim, the 4x4 on its roof, then a reset command | the reset test's own bounds: at its spawn within tolerance, every body still (≤ 0.1), facing its start; and 1 s on: lean ≤ 0.5° | sim_tests' resets_to_its_start |

Measured: car::place from the roof leaves it at rest (0.001 m/s), upright and at standing height. The gear needs no reset, since apply picks it every step.

### R8 Gearbox in the air (B-DTCOKS3Q6YYFOX7M)
| Gate | Scenario | Bound | Source | Measured now |
|---|---|---|---|---|
| R8.1 holds | R5's J1 at 29.7 m/s, full throttle | no gear change while no driven wheel is grounded | the backlog item's done-when | 3 changes, 2nd up to 5th, and back down to 1st on touchdown |
| R8.2 no overspin | as R8.1 | fastest wheel's rim speed at touchdown ≤ 1.02 × the take-off gear's redline rim speed | the drive's own redline | 72.9 m/s (5th's redline) on a 20–26 m/s road |
| R8.3 picks up | as R8.1 | within 0.5 s of all four wheels being down, the gear is best_gear's again | the gearbox's rule (D-FPHPJDPBSYO2GXX2) | n/a |

R8.2's bound is tuning-dependent through the ratios (redline rim speed: 1st 20.1, 2nd 30.7, 3rd 41.7, 4th 58.3, 5th 72.9 m/s), so it reads them from the rig.

### R9 Finding: a kerb strike at speed beats the wheel joint at the game's step
This pins the wheel-joint failure the milestone asks for (D-RVOUF5ERZNJVVNK6). The test asserts that the failure is there, against a control at a finer step. If a superseding decision changes the wheels or the step, the test turns into a gate.
| Strike | Step | Hub off its line, peak | Time > 0.05 m | Top over standing | Peak roll | Ends |
|---|---|---|---|---|---|---|
| 0.10 kerb at 33.3 m/s | 60 × 8 | 0.415 | 183 ms | 2.65 | 75° | upright |
| | 120 × 8 | 0.180 | 92 ms | 0.44 | 5.7° | upright |
| | **240 × 8** | **0.110** | 38 ms | 0.43 | 3.3° | upright |
| | 240 × 32 | 0.111 | 79 ms | 0.43 | 1.9° | upright |
| | 480 × 8 | 0.006 | 0 | 0.22 | 3.2° | upright |
| | 960 × 8 | 0.004 | 0 | 0.18 | 2.3° | upright |
| 0.19 kerb at 27.8 m/s | 120 × 8 | 0.106 | 25 ms | 1.50 | 28° | upright |
| | **240 × 8** | **0.077** | 13 ms | **1.89** | **86°** | **on its side (104°)** |
| | 240 × 32 | 0.077 | 25 ms | 1.81 | 89° | on its side (102°) |
| | 480 × 8 | 0.014 | 0 | 0.42 | 2.8° | upright |
| | 960 × 8 | 0.009 | 0 | 0.39 | 5.3° | upright |

At the game's step a sphere wheel moves 0.12 to 0.14 m per step at these speeds, a third of its radius, so it meets the kerb's edge deep. The contact throws it back while the joint ties it to a chassis still going forward. The hub leaves its line by 8 to 11 cm (W8 holds 3 cm). On the half-wheel kerb, the strike throws the car 1.9 m up and over onto its side. A 1/480 s step converges, and sub-steps don't help (240 × 32 matches 240 × 8). So this is a step-size failure at the wheel's joint and contact, not a solver-iteration one. It starts between 22.2 m/s (0.19 kerb: 0.039 off line, upright) and 27.8 m/s. The 0.30 kerb at 22.2 m/s converges (top 0.77 at 240 Hz against 0.85 to 0.89 at 480 and 960), so walls are physics, not this.

R9's test makes two runs:
- **R9.1:** the 0.10 kerb at 33.3 m/s. At 240 × 8 the hub's peak off line is ≥ 0.05 m. At 480 × 8 it is ≤ 0.03 m.
- **R9.2:** the 0.19 kerb at 27.8 m/s. At 240 × 8 the top over standing is ≥ 1.0 m. At 480 × 8 it is ≤ 0.6 m.

Peak roll and the end pose are only recorded, because whether a launched car lands on its side is chaotic. The conditions are recorded in the test's header: coasting, straight on, continuous collision on, contact hertz 30, tyre a 0.375 m sphere, joint hertz about 8, kerb face vertical.

What a superseding decision would need, recorded and not designed:
- the speeds and heights where it starts (above);
- that a 2× step removes it, and what that costs per frame (not measured here);
- that 60 Hz is four times worse;
- a second mode, which is the joint's own compliance and not the step. An overspun wheel landing (J2 at full throttle, rim 72.9 m/s against 23 m/s road) tilts its axis 17.8° off the axle at 240 Hz, and still 9.2° at 960 Hz. R8 removes the overspin that provokes it in play.

## Car and content changes
- car::apply: hold the gear while no driven wheel is grounded (R8). The wheel seam gains a cheap `grounded` read for the gearbox to ask. Why: the gearbox hunts in the air and lands the wheels at 5th's redline (B-DTCOKS3Q6YYFOX7M).
- Test layer only: scenario helpers to add a hull feature (kicker, hump) and to pose the car; theory functions for each physics bound above. R9 is a test that records the failure.
- Content: none for the gates. J1's start or note per the owner's answer, after S5a.

## Other slices
- S5a owns tuning: gearing, torque, air drag, tyre slip. S5b's tuning-dependent bounds are R1.1, R1.7, R5.1 (slightly), R6.3, R6.4 and R8.2, plus J1's lip speed. S5b merges after S5a and measures them again before closing.
- S5a's car.goose work and R8's touch the same function (car::apply). Merging after S5a keeps R8 a small rebase.
- S5a owns the climb result too. On every slope the gearbox stays in 1st at its redline (20.1 m/s), because 1st's torque at redline (290 × 2.9) beats 2nd's (≈390 × 1.9). This is S5a's "80 km/h in 1st" note, so the climb speeds in R1.1 move when S5a changes the shift.

## B-6HQ4DFTH67RYX6NT: hang the wheels on the axle beams
Not needed by S5b, so it stays in the backlog. No R gate fails or is shaped by independent corners. The landings, bumps and trips pass with them, and R9 has nothing to do with the hanging. Beams would change how load spreads on crossed ground, which is a feel and realism matter for W6.3, not a limit S5b has to prove, and changing them would reset every bound here.

## Alternatives considered
- **Gate on the shipped course:** lost. Content is the designers', and the tests only check that it loads. The test worlds copy each feature's shape instead.
- **Gate at 60 Hz too:** lost. D-2DG5BJ2GEKOAFV5T gates the game's step. 60 Hz figures are evidence only.
- **Fix R9 inside S5b, with a 480 Hz step or cast wheels:** lost. Cast wheels need a superseding decision (D-RVOUF5ERZNJVVNK6), and the step is the owner's trade of cost against fidelity. S5b pins the failure and records what that decision needs.
- **Pick the gear from road speed instead of wheel spin:** lost. It would also stop the hunting, but it changes the gearbox on the ground too, and that is S5a's retune. Holding the gear while airborne is the smallest change that fixes the item.
- **Physical self-righting** (a torque that rolls the car back, as some arcade games do): lost. skelly has none, nothing in the milestone asks for it, and the reset already recovers the car (see For the owner).
- **Bounds as fixed numbers measured today:** lost where physics gives the limit. A theory function of the rig survives S5a's retune; a fixed number would fail or pass for the wrong reason.

## Risks & open questions
- **S5a moves the tuning-dependent bounds.** Mitigation: merge after S5a and measure them again (plan step 9). R1.1 sits at 0.7 μ against a stall at 0.89 μ, so it has room.
- **J2's sink may still be near its bound after R8.** At full throttle it is 0.046 against 0.05. If R8 does not bring it down, R5.2 on J2 becomes a recorded finding like W8's "design's 5 cm not met", not a widened bound.
- **R9 asserts a failure.** A goose_physics bump that fixes the contact or joint at 1/240 s turns R9 red. That is wanted, and the bump's change (D-23IZ7YJAH4XQ4H5O) then turns R9 into a gate.
- **The rail trip is not understood.** It tips at 0.77 × CSV, where the kerb matches theory within 3 %. Contact restitution or the near wheel climbing the 1 m wide rail are suspects. R6.4's band is a measured margin for that reason.
- **Suite time.** The probe ran 1300 simulated seconds in 290 s. The gates as planned are about 170 simulated seconds, so about 40 s more on a 39 s suite.
- **Settle in posed landings.** A free-rolling car keeps the roll it lands into, so R4 holds vertical speed and pose, not total speed.

## For the owner
1. **Holding the car on a hill.** At a standstill the brake pedal becomes reverse (D-FPHPJDPBSYO2GXX2), so only the rear-only handbrake holds a slope. On dirt that is to 29 % nose up and 22 % nose down; the course's g30 and steeper hills cannot be held.
   - (a, recommended) Keep it, as skelly does ("only the handbrake holds it on a slope"). R1 gates the handbrake against physics.
   - (b) The pedal holds at a standstill, and reverse needs the pedal released and pressed again. This holds to 0.9 μ (45 %), but changes D-FPHPJDPBSYO2GXX2 and is S5a's area.
   - (c) A hill-hold that keeps the brakes on until throttle.
2. **Recovery.** The recovery is the reset. Physical self-righting is out of scope.
   - (a, recommended) The reset to start only, gated by R7.
   - (b) Also a "right in place" command that puts the car upright where it lies. It would go to the backlog, not S5b.
3. **J1's lip speed (B-FT6UP4XCLR5DH2AK).** From s5b_jump_j1_standing the 4x4 reaches 29.7 m/s (107 km/h) at the lip, in 3rd after 8.0 s. The note says about 85. At 85 km/h J1 lands at 23.6 m, on its down ramp (22–27.5 m); at 107 it flies to 37.5 m, past the ramp onto the flat. This depends on S5a's gearing and drag, so S5b measures it again after S5a merges.
   - (a, recommended) Move the start so J1 from rest lands on the down ramp, and have the note say that rather than a speed.
   - (b) Keep the start, and restate the note with the measured speed.
   - (c) Leave both until the drive is final.
4. **The wheel joint at kerb speeds (R9).** At the game's step, a 0.19 m kerb hit at 100 km/h launches and rolls the car, and a 1/480 s step does not.
   - (a, recommended) Accept it for now, pinned by R9, and decide the fix (finer step, cast wheels) in a later slice once the step's frame cost is measured.
   - (b) Make that decision part of S5b.
