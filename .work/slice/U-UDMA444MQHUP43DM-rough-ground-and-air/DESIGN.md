# Design

## Problem
W proved the 4x4's parts on level ground, with level four-wheel landings. The proving ground (content/course/grades, rough, jumps, rollover) asks for more: hills to 100 %, cross slopes, kerbs to 0.5 m, humps and washboards, two kickers, and rails to trip a sliding car. Nobody yet knows where the 4x4 climbs, holds, rolls or breaks there, or which of those limits are physics and which the solver's. D-RVOUF5ERZNJVVNK6 keeps the Box3D wheel joint until a test shows it failing, so S5b has to find that failure and pin it. S5b also owns the transfer case's low range, which the 4x4 reads but never uses, because crawling and slopes are S5b's ground.

## Approach
Every gate runs on the 4x4 at the game's step (240 Hz × 8, D-WLIIH7NBQGAYV46D) and names it (D-2DG5BJ2GEKOAFV5T). Other rates and solver settings appear only as controls or evidence.

The gates drive test-owned worlds that copy each course feature's shape: a slab for a kerb, a hull for a hump or kicker, a tilted ground for a hill. They do not drive the shipped course, because the tests' rule is that a designer's edit to content/ never fails a behaviour test. Only J1's reconciliation measures the real course, and that is a measurement, not a gate.

**The envelope.** "At speed" means the speeds the course authors: kerbs at 15 and 40 km/h, humps at 60, washboard w2 at 80, J2 at 100, the rollover rig at 60. A gate holds that envelope, with two exceptions inside it:
- washboard w2 fails, and R9 pins it;
- a 0.19 m kerb at 15 km/h hangs the rear axle rather than being crossed, and R2 records it.

Strikes beyond the envelope are recorded.

**Bounds.** Every bound is one of four kinds:
- a prediction from physics, computed by a theory function from the rig and valid over a stated interval, so S5a's retune moves the bound with the car;
- a W bound reused, and named as reused or extended;
- a control run, the same scenario without the feature;
- an engineering requirement, labelled as one, with its reason.

No bound is a measured value plus padding.

**Proof of exercise.** Each gate also proves that it exercised what it claims: the obstacle was touched and crossed, the car really cornered, lifted or flew. A gate cannot pass on a car that stood still.

**Mutations.** Each gate names the mechanism changes that must turn it red, and which assertion each one kills (PLAN.md).

**Boundary with S5a** (S5a DESIGN.md, approach 3 and 9). S5a owns the gearbox mechanism and its state transitions: hysteresis, shift interruption, holding the gear off throttle, the over-rev guard. It also owns the gearbox's interface: the held gear, the shift state with its time left, and an inhibit flag that, while set, holds all of it. S5b builds two things on that interface after S5a merges: the in-air inhibit with its integration tests, and the low-range selector. Neither is a second gear selector. Their code, and every gate whose prediction needs S5a's drive terms (launch torque, brake split, engine braking, drag), wait for S5a to merge. PLAN.md splits the steps that way.

## Gates
μ is the mixed friction, tyre × ground (multiply mixing, D-D6H3QNYNRVQ63EBN); on dirt it is 0.775 × 0.65 = 0.504. Every row runs at 240 Hz × 8.

**Static stability factor, per side.** The whole car's centre of mass sits 23 mm right of centre (`theory::centre`), so the static stability factor is not one number:
- tipping to the right, it is (0.743 − 0.023) / 0.648 = **1.111**, the 48.0° of `theory::tipping_bank`;
- tipping to the left, it is (0.743 + 0.023) / 0.648 = **1.182**.

### R1 Slopes (grades.json hills and cross slopes, on dirt) — after S5a
The predictions need S5a's launch torque, brake split, engine braking and drag, so these gates are written after S5a merges. The "Today" column checks each prediction against today's drive.

**The climb bound holds for any drive whose torque stays on the engine's curve.** Over the observation interval, each driven wheel pushes at least the lesser of two things:
- its share of the curve's *least* torque between idle and redline (280 N·m) through 1st;
- μ times its load, with load moved by the grade.

The interval ends at the first of three events: 2 s, the first shift starting, or 1st's redline speed. So it holds whether S5a launches at idle or peak torque, as revs climb and torque falls, and it never spans a drive cut.

| Gate | Scenario | Bound and its source | Today |
|---|---|---|---|
| R1.1 climbs | From rest, full throttle, on the fixed 0.3 grade, and on the grade where the bound falls to 0.25 m/s² | Mean acceleration over the interval ≥ a_min. a_min = that per-wheel force summed, less gravity, rolling drag and drag at the interval's top speed, over effective mass. The fixed grade stops a friction loss from making the hill silently easier. | 0.3: 1.61 m/s² against 1.26; 0.4: 0.72 against 0.29 |
| R1.2 refuses | As R1.1 at 1.1 × the friction limit (tanθ = μ) | Drive engaged (driven rims at least 1 m/s faster than the road). Signed down-slope travel ≥ 0.5 m in 4 s. Source: Coulomb; nothing driven climbs past tanθ = μ. | 0.55: slides back 21 m in 10 s |
| R1.3 handbrake holds | Rear-only handbrake, nose up and nose down, at 0.9 × theory | Largest excursion over 1–6 s ≤ 0.05 m either way. Theory: the lesser of the handbrake's torque and the rear axle's friction under load transfer. These are thresholds: 0.286 nose up, 0.221 nose down. | holds 0.25 up, 0.20 down |
| R1.4 handbrake slides | As R1.3 at 1.2 × theory | Signed downhill progress ≥ 0.5 m over 1–6 s. | 0.30 up slides 1.8 m; 0.25 down slides 6.0 m |
| R1.5 stops downhill | From 8 m/s down a 0.3 grade, full pedal | Stops below 1 m/s, and fails if it never does. Distance within 0.95–1.05 of (v₀² − v₁²)/2a. | 17.0 m against 17.09 (0.995) |
| R1.6 coasts downhill | Coasting 3 s from 8 m/s down absolute grades 0.3 and 0.55 | Upper: speed gain ≤ g sinθ · t · m / m_eff, since nothing adds energy. Lower: the same less rolling drag, drag at the end speed and engine braking at its most in the held gear. | 0.55: 13.3 against an upper 13.7 |
| R1.7 crosses a side slope | The course's cross-slope face (12 m across, 40 m long), along it from mid-width at 5.6 m/s, throttle 0.3, on banks 0.1, 0.2 and 0.3 | Covers the 40 m within 1.5 × 40/5.6 s. Every wheel stays on the face: drift ≤ 6 m less the car's half width over its tyres. Largest lean below the compliant tipping angle. | 0.3: 2.5 m drift, lean 18° |

**R1.5's model.** S5a's axle-limited braking, per axle. An axle pushes the lesser of:
- its brake torque over the radius;
- μ times its load, which moves forward on the grade and under braking (F·H/L).

Rolling drag helps. The torque-limited axles decelerate the wheels' inertia too, so the sum is over effective mass; gravity acts on the car's mass.

Today the front axle is torque-limited (4800 N against 5049 of grip) and the rear is grip-limited. The model gives 17.09 m, and the probe measured 17.0. After S5a, its brake split, drag and engine braking in the held gear enter the same sum.

The tolerances:
- **The 0.95** is the spread of one modelling choice: whether the grip-limited axle's wheels count as effective mass. With the whole car at its plain mass, the model gives 16.55 m, 3.2 % shorter, which the band covers with room for rounding.
- **The 1.05** covers the load transfer's onset. The pedal is applied in one step, while the pitch that moves load forward takes about a quarter of the suspension's period (≈ 0.03 s at 8 Hz) to build. At 8 m/s that is about 0.25 m, 1.5 % of the distance, which the band covers three times over.

### R2 Kerbs (rough.json kerbs: tops 0.05 to 0.5 m, 12 m wide, 6 m deep), straight on, coasting
Every run checks:
- **finite** at every sample;
- **struck:** a pressed contact between the kerb's body and a car body. The test records which came first, the tyre or the chassis.

Each speed has one **flat control**: the same car coasting as far on flat ground, as W6.1 does.

| Gate | Scenario | Bound and its source | Today |
|---|---|---|---|
| R2.1 crossed | 0.05 and 0.10 at 4.2 and 11.1 m/s (the authored speeds); 0.19 at 11.1 m/s. Runs at 4.2 m/s last 12 s, since the rear hub is only 5.7 m past the near face at 6 s. | Struck, tyre first. **Crossed:** both axles' hubs passed the near face, then the far face, and the run went on at least 1 s after the rear hub left. **No gain:** speed after ≤ 1.01 × the control's. **Kept speed, an engineering requirement:** ≥ the control's × (cos α)², where cos α = (r − h)/r is the edge's contact angle. That ratio is what one rigid axle keeps through a plastic impact at the edge, squared for two axles. It is not a physics bound for a sprung car, which climbs, dissipates in its springs and meets the edge more than once. It is held as the least a car that rides kerbs at its authored speeds should keep. **No launch:** chassis rise over standing ≤ h + bump travel (0.2 m), the most riding over the kerb can lift it. Tyre into the kerb ≤ 0.05 m (W11.3's bound on the same quantity). Hub separation 1 s after ≤ 0.005 (W8's settle). | kept 0.62–0.95 of the control, against (cos α)² 0.24–0.75; least margin 0.09 at 4.2 m/s; rise ≤ 0.28 m |
| R2.2 kerbs as walls | 0.30, 0.375 and 0.50 at 4.2 and 11.1 m/s, run 10 s | Struck. First contact as the geometry predicts: the tyre where the kerb's top is below the chassis's lowest front point, else the chassis. **W11.3's outcomes:** climbs, hangs, stands against it or rebounds. Rebound ≤ 0.15 of approach (MAX_REBOUND). Rolled back ≤ the distance a MAX_REBOUND rebound coasts under rolling drag. Ground speed < 0.05 m/s for the last 1 s. Facing the way it came. Lean at the end ≤ 30°. Neither chassis nor tyre past the far face. Tyre into the kerb ≤ 0.05. **No launch:** peak rise ≤ the kerb's height + bump travel. | rebound ≤ 0.077; rolled back ≤ 2.72 m against 9.76 at 11.1 m/s; tyre first on 0.30 and 0.375 (chassis 4–37 ms after), chassis only on 0.50 |

**Outside the gates: 0.19 m at 4.2 m/s.**
- The front axle climbs and the rear does not.
- The car comes back at 0.22 of its approach, past W11.3's 0.15, rolls back 1.04 m, and is still moving at 0.72 m/s at 6 s.
- Step 3 runs it for 10 s and records it. It is not gated until its outcome is known.

The kerbs' peak hub separation is measured, not gated:
- On the crossed kerbs it is ≤ 0.010 m.
- On walls the joint takes the whole stop, and it reaches 0.044 m (0.375 at 11.1 m/s) and 0.037 m (0.30 at 16.7 m/s). That is a separate case from R9's, with no W bound to borrow, and it is recorded for the superseding decision.

### R3 Bumps (rough.json humps and washboard w1), on dirt
| Gate | Scenario | Bound and its source | Today |
|---|---|---|---|
| R3.1 humps | 0.05, 0.10, 0.15 (4 m base, 1 m top) at 16.7 m/s (authored), coasting, with a flat control | Finite. Struck and crossed, as R2. No gain against the control. The chassis never touches. Travel never more than 0.03 past the upper limit. Peak separation ≤ 0.03. Separation 1 s after ≤ 0.005. The 0.03 bounds are W8's sub-metre ones, which S5b extends here as limits. | separation ≤ 0.001, lean ≤ 4.6° |
| R3.2 washboard w1 | 0.05 every 1.2 m, 16 ridges, at 16.7 m/s, throttle 0.5, with a flat control at the same throttle | Finite. Every ridge struck. Rear hub past the last. No gain. The rest as R3.1. | (at 22.2: separation 0.017) |

Washboard w2 is not in R3: it fails R3's separation bound at its authored speed, and R9 pins it.

### R4 Landings (B-EA6ZAZUCLD7INNAF): dropped in each pose, coasting
The scenario sets the contact order, and the test asserts it from each wheel's first grounded sample. The measured orders, at 2.0 m:
- **Three wheels:** level, onto a platform 0.10 m high under three wheels, with the rear right over open ground. Front left, front right and rear left touch together (0.642 s); the rear right touches 16 ms later.
- **One side:** rolled 15°. Both right wheels touch first; the left ones 75 ms later.
- **One wheel:** pitched 12° nose down and rolled 12°. The front right touches alone first; the front left 54 ms later, then the rears.
- **Pitched:** nose up 15°, nose down 30°.

Proposed but not yet measured: rolled 30° from 2.0 m keeps the one-side order. Step 4 asserts it once measured.

| Gate | Scenario | Bound and its source | Today (2.0 m) |
|---|---|---|---|
| R4.1 wheels first | The poses above from 2.0 m; level and rolled 30° from 6.6 m (as hard as J2's 11 m/s touchdown) | Finite. Contact order as set. Sink ≤ 0.05 (W8's MAX_SINK, which W8 holds at 2.0 m too). Fastest rise ≤ 1.05 × the fall (W8's ENERGY_SLACK). **Extended by S5b from W8's sub-metre gates:** peak over the upper limit ≤ 0.03; peak separation ≤ 0.03. Lean never grows by more than atan(full travel / track) = 15.1°, the most the springs can let the car roll past its pose on flat ground. Settled over the last 1 s: vertical speed ≤ 0.02, separation ≤ 0.005, and on flat ground pitch and roll ≤ 0.5° (on the platform, the rest pose the step sets). | sink ≤ 0.012 (6.6 m: 0.027); separation ≤ 0.014 (6.6 m: 0.028); lean growth ≤ 2.5° |
| R4.2 on its side, on its roof | 90° and 180° from 2.0 m | Finite. The chassis is supported: its contact with the ground is pressed and it is no more than 0.05 into it. Settled over the last 1 s: angular speed ≤ 0.05 rad/s, vertical speed ≤ 0.02. It rests as it fell: lean within 80–100° for the side, ≥ 170° for the roof. | ends at 94° and 179°, separation ≤ 0.019 |

W8 gates total speed after 4 s; R4 does not, because a nose-down or one-wheel landing turns fall into roll that a free-rolling car keeps (0.5 m/s at 4 s). W8's clearance bound is also left out: at 2.0 m the chassis meets the ground, as in W8's own structural drop.

### R5 Jumps (jumps.json J1 and J2: kickers whose ramps rise 1.2 and 2.0 m over 5.5 m in plan) onto flat ground — after R8
**Take-off** is the first sample with no wheel grounded past the lip. **Touchdown** is the first sample after it with one grounded.

| Gate | Scenario | Bound and its source | Today |
|---|---|---|---|
| R5.1 flight | J1 at 23.6 and 29.7 m/s approach; J2 at 27.8 m/s (authored); full throttle | Take-off at least 1 s before touchdown. **Trajectory, the independent test:** in flight, the whole car's centre of mass stays within 0.02 m of the parabola from its position and velocity at take-off, S5a's drag included. **Ballistic consistency:** airtime within two steps of the ballistic time from the take-off state to the measured touchdown height. The two steps are the sampling of take-off and touchdown. | on the gated runs, path within 5 mm and airtime within 0.002 s |
| R5.2 landing | as R5.1 | Finite. Sink ≤ 0.05 (W8, and the success criterion). Never past 90°. Settled over the last 1 s: vertical speed ≤ 0.02, pitch and roll ≤ 0.5°, separation ≤ 0.005. | J2: sink 0.046 today; 0.023 with the gear held (emulated); lean ≤ 61° |

R5 shares its runs with R8. J2 at 33.3 m/s, outside the envelope, landed past 90° with the gear held and upright without it. Its flight left the parabola by 13.5 m, because the car struck the ramp's side on the way up. It is recorded, not gated.

### R6 Rollover — the circles after S5a (S5a's steering aid lives in the car); the trips before
| Gate | Scenario | Bound and its source | Today |
|---|---|---|---|
| R6.1 course surfaces slide first | Full lock, throttle ramped 0.03/s, both directions, on asphalt (0.9) and dirt | **Demand:** sustained lateral acceleration over 0.1 s reaches ≥ 0.9 μ g, and sideslip ≥ 10°, so the car is at the grip limit. **Outcome:** the inner wheels are never both off for 0.25 s, and it never passes 90°. Source: μ (0.70, 0.50) is below the compliant stability factor on either side (≥ 1.03), so it must slide before it tips. | 0.65 g and 0.49 g, sideslip 16° |
| R6.2 grip ground tips at its stability factor | As R6.1 on ground friction 10, both directions | **Lift:** both inner wheels off for 0.25 s or more. The lateral acceleration at lift onset (from world velocity over 0.1 s, per L-ZKHGBSKAS25GP6BY) is within ±5 % of the compliant prediction, and below the rigid per-side factor. The prediction is a = (arm − m_s/m · h_s · sin φ(a)) / H, with roll φ from `theory::roll`. That is the springs letting the sprung centre lean outward, the only compliance the 4x4 has. | left 1.033 g against 1.037; right 1.097 against 1.103 |
| R6.3 tripped on a kerb | Sliding sideways on ice (μ 0.093) into a 0.15 m kerb, both sides | **CSV**, the critical sliding velocity, is √[2g(d − (H − h))(I/m + d²)] / (H − h). Here d is the pivot distance from the centre of mass to that side's kerb edge, I is the whole car's roll inertia, and the speed is the **impact speed**. Strike at ≤ 0.9 × CSV and end upright (lean ≤ 10° at 5 s). Strike at ≥ 1.1 × CSV and end on its side or roof (≥ 80°). **Recovery case:** right side at 9.0 m/s (impact 8.91). The car passes its 64.0° balance angle (65.5°) and ends upright. A sprung car can cross the angle and come back, so the outcome, not the angle, is what is asserted. | right, CSV 9.19: upright at 9.110, over at 9.160; left, CSV 9.75: upright at 9.564, over at 9.614 |
| R6.4 rail (finding) | As R6.3 into rollover.json's 0.27 m rail, right side | Finite. The rail was struck. A coarse behavioural regression check, not a physics prediction: upright at 0.6 × CSV, on its side at 1.1 × CSV. The transition itself is recorded. | CSV 13.36; tips between 9.92 and 10.43 (0.74–0.78 × CSV), not understood |

**The trip's transition is a bracket, not a point.** It sits 0.3–0.9 % under the CSV on the right and 1.4–1.9 % under on the left. The ±10 % gates leave room for the springs and the tyre's contact compliance that the theory leaves out, which put the transition low on both sides. The balance angles are 64.0° (right) and 65.0° (left); the 64.5° quoted earlier was the centred car's.

### R7 Recovery — after S5a
In the sim, the test overrides the fixture's 60 Hz to 240 Hz.
- **Setup:** before the reset the car has a non-default state, asserted as the precondition: gear 3rd, a shift underway with interruption on, low range. It is then settled on its roof by physics (lean ≥ 170°, at rest).
- **Then a reset command arrives.** It passes resets_to_its_start's bounds: at its spawn, every body ≤ 0.1, facing its start.
- **It also checks:**
  - the drawn pose's history is the spawn, so nothing interpolates from the roof;
  - gear 1st, no shift underway, high range;
  - 1 s on, lean ≤ 0.5°.

### R8 Gearbox in the air (B-DTCOKS3Q6YYFOX7M) — after S5a
**The inhibit is S5a's, set from the air.** Each step, before the gearbox decides, the car works out whether any driven wheel touches. While the inhibit is in force, S5a's contract holds everything.
- The air's reason is kept apart from S5a's own flag, which S5a's tests set independently for their seeded-gear runs.
- The gearbox sees the inhibit as S5a's flag or the air's.
- Contact clears only the air's reason, never S5a's flag.

What it holds:
- the gear;
- the shift state, a shift's countdown included, which freezes in the air and resumes on contact;
- range changes.

Its parts:
- **The predicate.** "Touches" is wheel::read's own contact test, factored out so both use it, and filtered to the driven corners. It means pressed contact with anything but the chassis, so a wheel scraping a wall or a prop counts as touching. That limit is accepted and stated in the code.
- **Timing.** apply runs before the physics step, so the flag for step n comes from the sample after step n − 1. The tests compare each step's gearbox state against the predicate as apply saw it.
- **Reverse.** A reverse request in the air is held like any other change. A throttle whose sign opposes the held gear gives no drive torque until a driven wheel touches.
- **Over-rev.** The wheel motor's target is the held gear's redline, so the wheels can spin no faster in the air.
- **A test seam.** The car has an `air_hold` switch, on by default, which tests clear for the matched runs below.

| Gate | Scenario | Bound and its source |
|---|---|---|
| R8.1 holds | J1 at 29.7 m/s, full throttle, interruption off and on. Airborne ≥ 1 s and take-off gear below top, both asserted. | At every step, the air's inhibit equals "no driven wheel touched in the previous sample", the sample apply saw. At every step whose apply saw no driven wheel touching, gear, shift state and time left are all unchanged from the step before. |
| R8.2 there was something to hold | The same runs with `air_hold` cleared | The matched run starts at least one shift while airborne (today it shifts up three times). This proves the hold in R8.1 prevented real shifts. |
| R8.3 a shift underway at take-off | J1 at 29.7 m/s, interruption on, gear seeded one below the rule's choice, placed so that the upshift starts less than 0.25 s before take-off. Asserted: at take-off a shift is underway with time left > 0. | The time left is frozen through the flight. The shift completes after touchdown, within the time that was left plus one step, counted from the first driven contact. |
| R8.4 resumes on contact | J2 at 27.8 m/s, gear seeded so the held gear is wrong for the landing speed | **Precondition, from the held landing state itself:** at the first sample with a driven wheel touching, S5a's shift rule gives a shift. The rule is pullIn(g ± 1) > 1.05 · pullIn(g), computed by theory from the held gear and that sample's grounded wheel speed. This is asserted, so the demand is legal under S5a's rule and is not inferred from a diverged comparison run. **Then,** with `air_hold`, a shift starts within one step plus S5a's decision time after that contact. |
| R8.5 no overspin | as R8.1 | Fastest rim speed on the last airborne sample ≤ the held gear's redline rim speed × 1.001. The motor holds its target: today 72.930 against 72.930, and with the gear held 30.707 against 30.71. The 0.1 % is float rounding. |

Measured with the hold emulated: no shift in the air, wheels at 2nd's redline (30.7 m/s) rather than 5th's (72.9), J2's sink 0.023 rather than 0.046. Today the gearbox shifts up to 5th three times in the air, and then down to 2nd after touchdown.

### R9 Finding: fast strikes throw the hub off its joint's line at the game's settings
This pins the wheel-joint failure the milestone asks for (D-RVOUF5ERZNJVVNK6). The quantity is the joint's own constraint error: wheel::read takes both anchors into the world and removes travel along the suspension, so neither travel nor tyre penetration is counted. At 33.3 m/s the hub is 0.110 m off line while the tyre is only 0.005 m into the kerb.

Peak hub separation in m; "rise" is the chassis's peak rise in m.

| Run, coasting (w2 at throttle 0.5) | 240 × 8, continuous collision on (the game) | 240 × 8, continuous off | 480 × 8, on | approach shifted by ¼, ½, ¾ of a step (240, on) |
|---|---|---|---|---|
| 0.10 kerb at 33.3 m/s | **0.110**, rise 0.43 | 0.010, rise 0.22 | 0.006, rise 0.22 | 0.098, 0.063, 0.115 |
| 0.19 kerb at 27.8 m/s | **0.077**, rise 1.89, ends on its side | 0.020, rise 0.49, upright | 0.014, rise 0.42 | 0.067, 0.058, 0.064; rise 1.77, 1.65, 0.52 |
| washboard w2 at 22.2 m/s (authored) | **0.047** | 0.003 | — | 0.046, 0.045, 0.044 |
| washboard w2 at 16.7 m/s | 0.037 | 0.003 | — | — |
| 0.30 kerb at 22.2 m/s (a wall; not a clean control) | 0.082, rise 0.77 | 0.045 | 0.036 | 0.063, 0.046, 0.053 |

**Sweeps:**
- On the 0.10 kerb at 240 Hz, the error stays ≤ 0.006 up to 19.5 m/s with continuous collision on or off. At 21 m/s it is 0.040 with it on and 0.006 with it off. That onset is the 0.10 kerb's.
- w2 is 0.0025 at 14 m/s and already 0.037 at 16.7 m/s.
- The walls are a separate case, recorded under R2:
  - 0.375 at 11.1 m/s: 0.044 with continuous collision on;
  - 0.30 at 22.2 m/s: 0.082 on, 0.045 off, 0.036 at 480 Hz.

  The walls' error falls with the step but does not vanish.
- 32 sub-steps did not cure the peak errors on either kerb strike.

**What this shows and what it does not.** These are associations, and no cause is claimed. The reviewer's hypothesis fits them, and it stays a hypothesis:
- Box3D switches a body to continuous collision by its motion including rotation. For this sphere that happens at about 18.6 m/s at 240 Hz and 37.3 m/s at 480 Hz.
- Its time-of-impact correction moves the wheel and not the chassis it is jointed to.

Nobody has yet traced the wheel's and the chassis's displacement through one step to test it.

**The test** has three cases.
- **The two kerb strikes** (0.10 at 33.3 m/s, 0.19 at 27.8 m/s):
  - At the game's settings: finite; struck; hub off line ≥ 0.05 m at each of the four approach phases (smallest today 0.058).
  - Control, continuous collision off at 240 × 8: finite; struck; off line ≤ 0.03.
  - Control at 480 × 8: finite; struck; off line ≤ 0.03.
- **Washboard w2 at its authored 22.2 m/s, throttle 0.5:**
  - At the game's settings: finite; the rear hub passes the last hump; at least 10 of the 12 humps struck (today the car skips 2); off line ≥ 0.03 at each of the four phases (smallest today 0.044).
  - Control, continuous collision off: the same traversal checks, off line ≤ 0.01 (today 0.003).

Launch height and end pose are recorded and not asserted, since they swing from 0.52 to 1.89 m with the approach phase.

**The test's header records the conditions:**
- coasting and straight on (w2 at throttle 0.5);
- contact hertz 30;
- the tyre a 0.375 m sphere;
- the joint's constraint hold at 60 Hz with damping 2 (tuning's hold); the spring's own ≈ 8 Hz is a different thing;
- kerb face vertical, ground friction 1.0 (w2 on dirt).

If a goose_physics bump cures it, the test goes red. That bump (D-23IZ7YJAH4XQ4H5O) checks the formerly failing configuration and turns the test into a positive gate. Nobody widens the assertion.

**What a superseding decision needs, recorded and not designed:**
- the onsets above, per feature;
- the controls;
- the wall case;
- a second, separate mode. An overspun wheel landing tilts its axis 17.8° off the axle at 240 Hz and 9.2° at 960 Hz; holding the gear brings it to 8.9° at 240 Hz. Its cause is not established.

### R10 Low range — after S5a
**The mechanism** follows skelly's rule (deadvox decision 0015, `Powertrain.changeRange`), with darg's planar-speed guard:
- One ratio, 2.7213 for this 4x4 (`vehicle::low_range`), gears the whole drive behind the gearbox. S5a's gearbox, its motor target and its engine braking all work on the overall ratio, gear × range.
- **The request.** A `change_range` field on command::Command (input reaches the sim only as a command, D-F3G7J4PTL2L7V7IN).
  - It is a request edge: the bindings set it on the frame the key goes down, and the sim takes each command carrying it as one request.
  - Holding the key asks once.
  - **Across frames,** a frame runs zero or several sim steps. The frame loop carries the edge as it carries reset (src/darg.goose:203–209): kept until a step consumes it, then cleared for the frame's later steps. Reset and range share one helper for that carry, so a press is neither lost in a zero-step frame nor repeated in a multi-step one.
- **The crawl rule.** The car takes the request only while both of these would turn the engine slower than its idle in low range's 1st:
  - the wheels' speed behind the range;
  - the planar road speed.

  For this build that is 0.995 m/s. The bound comes from the build's own idle and ratios, with no tuning value. Taking the larger of the two speeds refuses a sliding car whose wheels are locked, which skelly's wheel-speed test alone would let through.
- **Refused:**
  - faster than the crawl;
  - while a shift is underway (S5a's shift state);
  - while S5a's inhibit is set, which covers the air.

  A refused request is dropped, not queued.
- **Allowed:**
  - in reverse, with the same crawl rule on |speed|;
  - with the wheels spinning or locked, provided both speeds pass the crawl rule.
- **State and feedback.** The range starts high, and a reset returns it to high. The sim publishes the range and whether the last request was refused. The overlay shows both.

**What low range is for, as measured.** The emulation geared the final drive down by the low range on today's car.
- **On dirt it climbs no steeper.** Both ranges stop at 0.5 (tanθ ≈ μ), because grip, not torque, is the limit there. With S5a's peak-torque launch, high range has 10.83 kN at its peak, against 8.34 kN of level dirt grip.
- **On high-grip ground it climbs what high range's torque cannot.** On ground friction 10, at grade 1.0:
  - high range's best case, the curve's peak 400 N·m through 1st, gives 10.83 kN against 11.70 kN of gravity: an upper bound of −0.62 m/s². It slid back 15.6 m in 4 s.
  - low range at full throttle climbed 27.8 m in 4 s, but lifted its front axle, and its mean acceleration (3.95 m/s²) fell under the full-torque lower bound (5.0).
  - At throttle 0.65 the numbers met the least-torque bound (1.27, 0.91 and 0.60 m/s² against 1.20, 0.86 and 0.56 on grades 0.9, 1.0 and 1.1). But a front wheel still left the ground with 0 N of load, so that agreement proves no bound.

| Gate | Scenario | Bound and its source |
|---|---|---|
| R10.1 changes only at a crawl | Asks at 0.9 × and 1.1 × the crawl bound, by wheels and by road speed separately (locked wheels sliding); during a shift; airborne; key held for 1 s | Taken below the bound. Refused above it, during a shift and in the air, each with the refusal published. One change per key press. |
| R10.4 one press, one request | The edge carry, driven frame by frame: a press on a frame that runs zero steps, followed by a frame that runs one; a press on a frame that runs three steps | The first step after the press sees the request, and no other step does, in both cases. The same holds for reset, which shares the carry. |
| R10.2 climbs what high range's torque cannot | Ground friction 10, grade 1.0, from rest, full throttle in each range (so S5a's engine braking, scaled by 1 − throttle, is zero) | **High range, a physics bound:** the upper bound from the curve's peak torque is negative, so signed up-slope travel over 4 s ≤ 0. **Low range, a direct comparison:** up-slope travel over 4 s ≥ 2 wheelbases (5.1 m), and the chassis never pitches more than 30° off the slope. The travel is an engineering requirement, not a bound: no acceleration bound holds, because the front axle unloads and lifts a wheel at every throttle that climbs (probe 5). Two wheelbases is far beyond what a wheel-hop, a stall or a slide could read as progress. It is the least that shows the car climbing a grade on which high range must slide back. | high range slid back 15.6 m; low range climbed 27.8 m (24.0 on grade 1.1) |
| R10.3 holds a descent | Coasting from rest for 15 s in low range's 1st down a 0.2 grade on dirt; the same in high range | **Low range:** speed stays within ±10 % of where S5a's engine braking (70 N·m × rev fraction × ratio) balances gravity less rolling drag, for every sample over 10–15 s. That is 4.72 m/s at 3320 rpm, below the 5200 redline, so S5a's off-throttle rule (up only past redline) keeps 1st. The equilibrium is stable because engine braking rises with speed (806 N per m/s) and gravity does not. That gives a time constant of m_eff / 806 = 2.2 s, so by 10 s, over four time constants, the approach has died out. The ±10 % covers the torque curve's interpolation. **High range:** speed passes 1.5 × that within 10 s, since 1st's most engine braking (1895 N) is below gravity's pull (3002 N). |

## Car and content changes
- **car / wheel (after S5a):**
  - the in-air setting of S5a's inhibit, with its `air_hold` test seam;
  - wheel::read's contact test, factored out for it;
  - the range state, the overall ratio through it, and the crawl rule;
  - a `change_range` command field, its key and the overlay's range and refusal;
  - the reset clearing gear, shift and range state.
- **Test layer:**
  - scenario helpers: a hull feature (kicker, hump), a pose of the whole car, a body-contact query for "struck", per-axle crossing, the whole car's centre of mass;
  - theory functions for each prediction above;
  - R9, a test that asserts a failure.
- **Content:** none for the gates. J1's start and note are decided after S5a, on the real course.

## Other slices
- **S5a owns tuning and the gearbox.** S5b's inhibit, low range and reset are written against S5a's merged interface.
- **PLAN step 6 re-measures everything S5a changes:**
  - coasting and retained speed: engine braking, drag;
  - braking: the brake split;
  - climbing: launch torque, drive shares;
  - lift and cornering: the steering aid;
  - R9's approaches: engine braking slows the coast to the kerb.
- **R9 needs exact approach speeds.** At the 0.4 s coast to the kerb, S5a's engine braking takes some 0.2 m/s off. That stays inside the 0.10 kerb's onset margin, and step 6 confirms it.

## B-6HQ4DFTH67RYX6NT: hang the wheels on the axle beams
Not needed by S5b, so it stays in the backlog. No gate here fails or is shaped by independent corners. Beams would change how load spreads on crossed ground (W6.3), which is a realism matter rather than a limit S5b proves, and would reset every bound here.

## Alternatives considered
- **Gate on the shipped course:** lost. Content is the designers'.
- **Bounds as today's values plus padding:** lost. They pass or fail for the wrong reason after S5a, and cannot tell physics from the solver.
- **Fix R9 inside S5b:** lost. Continuous collision on wheels, a finer step and cast wheels are all candidate remedies with unmeasured costs. Continuous collision is what keeps W11's walls from being tunnelled. The choice is a superseding decision's, not this slice's.
- **The gear from road speed while airborne:** lost. It is a second selector beside S5a's.
- **Finishing a shift that is underway at take-off:** lost. S5a's inhibit holds the shift state, and its G2(f) asserts that.
- **Physical self-righting:** lost. Nothing in the milestone asks for it, and the reset recovers the car.
- **Low range by its own automatic:** lost. skelly selects it by hand near a standstill, because the dogs have no synchromesh. An automatic would need a rule for when crawling is meant.
- **A low-range dirt-climb gate:** lost. On dirt grip, not torque, limits both ranges, so there is no advantage to gate.

## Risks & open questions
- **S5a's merge moves R1, R6's circles, R7, R8, R10 and the coasting controls.** Mitigation: the predictions are functions of the rig with stated intervals, and those gates are written after S5a.
- **R10.2's low-range half is an engineering requirement, not a bound.** No acceleration bound survives the front axle unloading. Step 6 re-measures it under S5a's launch.
- **R9 asserts a failure.** A bump that cures it turns the suite red on purpose.
- **Washboard w2 fails inside the authored envelope** from 60 km/h up. R9 pins it; whether S5b must also fix it is question 3.
- **The rail trips at 0.74–0.78 of the predicted critical sliding velocity, unexplained.** R6.4 records it.
- **Chaotic outcomes** (launch height, J2 at 33.3 m/s, the 0.19 m hang at 4.2 m/s) are never asserted; the robust quantities are.
- **Suite time.** S5b's budgets add about 47 s to a 38.8 s suite (PLAN.md).

## For the owner
1. **Holding the car on a hill.** Today the brake pedal becomes reverse once *forward* speed is under 1 m/s (D-FPHPJDPBSYO2GXX2). S5a will change that to *planar* speed under 1 m/s. Either way, at a standstill only the rear handbrake holds. Theory puts its limit on dirt at 29 % nose up and 22 % nose down; those are thresholds, not guaranteed holds. Braking all four wheels directly held 45 % in the probe, but the game's pedal mapping does not give that.
   - (a, recommended) Keep it: the pedal reverses at a standstill, and the handbrake is the hill hold.
   - (b) The pedal holds at a standstill, and reverse needs the pedal released and pressed again. This changes D-FPHPJDPBSYO2GXX2 in S5a's area.
   - (c) A hill-hold that keeps the brakes on until throttle.
2. **J1 from rest: which landing is it for?** The 4x4 reaches J1's lip at 107 km/h today, against the course note's 85, and S5a will change that. Once S5a merges, S5b measures J1 on the real course from the chosen start and sets the start and note to match.
   - (a, recommended) Landing on the down ramp, past the table.
   - (b) Clearing the whole table and ramp.
   - (c) Landing on the table.
3. **Washboard w2 fails at its own authored speed. Is that acceptable for this slice?** At the game's settings, w2 at its authored 80 km/h throws a hub 4.7 cm off its joint's line, and 3.7 cm at 60 km/h. S5b holds 3 cm, extending W8's limit for landings under 1 m; the joint has no other stated limit. With continuous collision off it is 0.3 cm. R9 pins this either way.
   - (a, recommended) Accept it for S5b: R9 pins it, and a later slice decides the fix once its options are measured.
   - (b) S5b must fix it before it closes.

   **Separately, the kerb strikes beyond the envelope.** A 0.10 m kerb at 120 km/h throws the hub 11 cm off line. A 0.19 m kerb at 100 km/h can launch the car 1.9 m and roll it. On the 0.10 kerb this starts between 70 and 76 km/h. The course authors no kerb that fast. The recommendation is to record these, pinned by R9, and not require them; say if they must hold.
