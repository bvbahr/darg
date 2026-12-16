# Design

## Problem
W proved the 4x4's parts on level ground, with level four-wheel landings. The proving ground (content/course/grades, rough, jumps, rollover) asks for more: hills to 100 %, cross slopes, kerbs to 0.5 m, humps and washboards, two kickers, and rails to trip a sliding car. Nobody yet knows where the 4x4 climbs, holds, rolls or breaks there, or which of those limits are physics and which the solver's. D-RVOUF5ERZNJVVNK6 keeps the Box3D wheel joint until a test shows it failing, so S5b has to find that failure and pin it. S5b also owns the transfer case's low range, which the 4x4 reads but never uses, because crawling and slopes are S5b's ground.

## Approach
Every gate runs on the 4x4 at the game's step (240 Hz × 8, D-WLIIH7NBQGAYV46D) and names it (D-2DG5BJ2GEKOAFV5T). Other rates and solver settings appear only as controls or evidence.

The gates drive test-owned worlds that copy each course feature's shape: a slab for a kerb, a hull for a hump or kicker, a tilted ground for a hill. They do not drive the shipped course, because the tests' rule is that a designer's edit to content/ never fails a behaviour test. Only J1's reconciliation measures the real course, and that is a measurement, not a gate.

**The envelope.** "At speed" means the speeds the course authors: kerbs at 15 and 40 km/h, humps at 60, washboard w2 at 80, J2 at 100, the rollover rig at 60. A gate holds that envelope. Strikes beyond it are recorded, and R9 pins the failure the envelope's edge already reaches.

**Bounds.** Every bound is one of three kinds:
- a prediction from physics, computed by a theory function from the rig, so S5a's retune moves the bound with the car;
- a W bound reused, and named as reused or extended;
- a control run, the same scenario without the feature, which absorbs drag, engine braking and rolling losses whatever S5a makes them.

No bound is a measured value plus padding. Where a test needs a prediction no theory gives yet, the gate waits rather than guess.

**Proof of exercise.** Each gate also proves that it exercised what it claims: the obstacle was touched and crossed, the car really cornered, lifted or flew. A gate cannot pass on a car that stood still.

**Boundary with S5a.** S5a owns the gearbox mechanism and its state transitions: hysteresis, shift time, holding the gear off throttle, the road-speed guard. S5b owns two things on top of S5a's merged interface: the in-air inhibit with its integration tests, and the low-range selector. Neither is a second gear selector. Their code, and every gate whose prediction needs S5a's drive terms (launch torque, engine braking, drag, brake balance), wait for S5a to merge. PLAN.md splits the steps that way.

## Gates
μ is the mixed friction, tyre × ground (multiply mixing, D-D6H3QNYNRVQ63EBN); on dirt it is 0.775 × 0.65 = 0.504. Every row runs at 240 Hz × 8.

**Static stability factor, per side.** The whole car's centre of mass sits 23 mm right of centre (`theory::centre`), so the static stability factor is not one number:
- tipping to the right, it is (0.743 − 0.023) / 0.648 = **1.111**, the 48.0° of `theory::tipping_bank`;
- tipping to the left, it is (0.743 + 0.023) / 0.648 = **1.182**.

### R1 Slopes (grades.json hills and cross slopes, on dirt) — after S5a
The predictions need S5a's launch torque, brake split and engine braking, so these gates are written after S5a merges. The numbers below are today's, against today's theory, to show the predictions hold.

| Gate | Scenario | Bound and its source | Today |
|---|---|---|---|
| R1.1 climbs | From rest, full throttle, on the course's fixed 0.3 grade, and on the grade where the predicted acceleration falls to 0.25 m/s² | Mean acceleration over 0–2 s ≥ a_min, and up-slope progress at 4 s. a_min is the tractive force with each driven wheel at the lesser of its torque at launch and μ of its load (load transfer by grade), less rolling drag and gravity, over effective mass. It is a lower bound because revs only rise from launch. The fixed grade stops a friction loss from making the hill silently easier. | 0.3: 1.61 m/s² against a_min 1.26; 0.4: 0.72 against 0.29 |
| R1.2 refuses | As R1.1 at 1.1 × the friction limit (tanθ = μ) | Drive engaged (driven rims at least 1 m/s faster than the road), and signed down-slope travel ≥ 0.5 m in 4 s. Source: Coulomb; nothing driven can climb past tanθ = μ. | 0.55: slides back 21 m in 10 s |
| R1.3 handbrake holds | Rear-only handbrake, nose up and nose down, at 0.9 × theory | The largest excursion over 1–6 s is ≤ 0.05 m either way. Theory is the lesser of the handbrake's torque and the rear axle's friction under load transfer: 0.286 nose up, 0.221 nose down, both theoretical thresholds. | holds 0.25 up, 0.20 down |
| R1.4 handbrake slides | As R1.3 at 1.2 × theory | Signed downhill progress ≥ 0.5 m over 1–6 s. | 0.30 up slides 1.8 m, 0.25 down slides 6.0 m |
| R1.5 stops downhill | From 8 m/s down a 0.3 grade, full pedal | Stops below 1 m/s, and fails if it never does. Distance is 0.95–1.10 × (v₀² − v₁²) / 2a, where a = Σ min(brake torque/r, μ N_i) / effective mass − g sinθ, with grade-normal loads and S5a's brake split. The 0.95 is the chassis-against-centre-of-mass difference as the car pitches; nothing stops shorter than friction allows. The 1.10 is the brake's onset and the dive's transient, which the quasi-static theory leaves out. | 17.0 m against 16.45 (1.03) |
| R1.6 coasts downhill | Coasting 3 s from 8 m/s down absolute grades 0.3 and 0.55 | Speed gain ≤ g sinθ · t · m / m_eff, since nothing adds energy. Gain ≥ the same less rolling drag, air drag and engine braking at their largest (S5a's theory), since gravity beats them there. | 0.55: 13.3 against an upper 13.7 |
| R1.7 crosses a side slope | The course's cross-slope face (12 m across, 40 m long), along it from mid-width at 5.6 m/s, throttle 0.3, on banks 0.1, 0.2 and 0.3 | Covers the 40 m within 1.5 × 40/5.6 s. Every wheel stays on the face: drift ≤ 6 m less the car's half width over its tyres. The largest lean stays under the compliant tipping angle. The corridor is the feature itself. | 0.3: 96 m along, 2.5 m drift, lean 18° |

### R2 Kerbs (rough.json kerbs: tops 0.05 to 0.5 m, 12 m wide, 6 m deep), straight on, coasting
Every run is paired with a **flat control**: the same car coasting as far on flat ground, as W6.1 does. Each run must also show:
- **Struck:** a wheel's contact with the kerb body was pressed.
- **Crossed**, for kerbs it can climb: both axles' hubs passed the kerb's near face, then its far face, and the run went on at least 1 s after the rear hub left.

| Gate | Scenario | Bound and its source | Today |
|---|---|---|---|
| R2.1 climbable kerbs | 0.05, 0.10, 0.19 at 4.2 and 11.1 m/s (the authored speeds) | Struck and crossed. **No gain:** speed after ≤ 1.01 × the control's. **No more than a rigid axle loses:** speed after ≥ the control's × (cos α)², where cos α = (r − h)/r is the edge's contact angle. That is each axle carrying half the car into the edge plastically, the most a rigid car can lose; tyres and springs lose less. **No launch:** chassis rise over standing ≤ h + bump travel (0.2 m), the most riding over the kerb can lift it. Tyre into the kerb ≤ 0.05 m (W11.3's bound on the same quantity). Hub separation 1 s after ≤ 0.005 (W8's settle). | rise ≤ 0.28 m (0.19 at 11.1, limit 0.39); tyre ≤ 0.012 m; 0.19 at 4.2 m/s does not get its rear axle up, as at W11.3 |
| R2.2 kerbs as walls | 0.30, 0.375, 0.50 at 4.2 and 11.1 m/s | Struck. W11.3's outcomes: climbs, hangs, stands against it or rebounds, then settles. Neither chassis nor tyre passes the far face. Rebound ≤ 0.15 of approach (MAX_REBOUND). Tyre into the kerb ≤ 0.05. Lean 1 s after ≤ 30°. **No launch:** peak rise ≤ the wall height + bump travel. Separation 1 s after ≤ 0.005. | rebound ≤ 0.05; tyre ≤ 0.031 m |

The kerbs' peak hub separation is measured, not gated:
- On climbable kerbs at the authored speeds it is ≤ 0.010 m.
- On walls the joint takes the whole stop, and it reaches 0.044 m (0.375 at 11.1 m/s). That is the 60 Hz hold's compliance under a wall-stop impulse, with no W bound to borrow. It is recorded for the superseding decision.

### R3 Bumps (rough.json humps and washboards), on dirt
| Gate | Scenario | Bound and its source | Today |
|---|---|---|---|
| R3.1 humps | 0.05, 0.10, 0.15 (4 m base, 1 m top) at 16.7 m/s (authored), coasting, with a flat control | Struck and crossed, as R2. No gain against the control. The chassis never touches. Travel never more than 0.03 past the upper limit. Peak separation ≤ 0.03. Separation 1 s after ≤ 0.005. The 0.03 bounds are W8's sub-metre ones, extended here as limits. | separation ≤ 0.001, lean ≤ 4.6° |
| R3.2 washboard w1 | 0.05 every 1.2 m, 16 ridges, at 16.7 m/s, throttle 0.5, with a flat control at the same throttle | Every ridge struck by both axles, in order. No gain. The rest as R3.1. | (at 22.2: separation 0.017) |

Washboard w2 (0.08 every 2.4 m) at its authored 22.2 m/s breaks R3's peak separation: 0.047 m. That is R9's failure inside the envelope (below), so it is R9's to pin, and the For the owner section asks about it.

### R4 Landings (B-EA6ZAZUCLD7INNAF): dropped in each pose, coasting
The scenario sets the contact order, and the test asserts it from each wheel's first grounded sample:
- **Three wheels:** level, dropped 2.0 m onto a platform 0.10 m high under three wheels, the rear right over open ground. Three touch together (0.642 s); the fourth is clear and touches 16 ms later.
- **One side:** rolled 15° and 30°. Both right wheels touch first, the left ones 75 ms later.
- **One wheel:** pitched 12° and rolled 12°. The rear right touches alone first.
- **Pitched:** nose up 15°, nose down 30°.

(The first design's "three-wheel 8°/8°" pose touched one wheel first; it is now the one-wheel case's alternative.)

| Gate | Scenario | Bound and its source | Today (2.0 m) |
|---|---|---|---|
| R4.1 wheels first | The poses above from 2.0 m; level and rolled 30° from 6.6 m (as hard as J2's 11 m/s touchdown) | Finite. Contact order as set. Sink ≤ 0.05 (W8's MAX_SINK, which W8 holds at 2.0 m too). Fastest rise ≤ 1.05 × the fall (W8's ENERGY_SLACK). **Extended from W8's sub-metre gates:** peak over the upper limit ≤ 0.03 and peak separation ≤ 0.03. Lean never grows by more than atan(full travel / track) = 15.1°, the most the springs can let the car roll past its pose on flat ground. Settled over the last 1 s: vertical speed ≤ 0.02, separation ≤ 0.005, and on flat ground pitch and roll ≤ 0.5° (on the platform, the rest pose the step sets). | sink ≤ 0.012 (6.6 m: 0.027); separation ≤ 0.014 (6.6 m: 0.028); lean growth ≤ 2.5° |
| R4.2 on its side, on its roof | 90° and 180° from 2.0 m | Finite. The chassis is supported: its contact with the ground is pressed and it is no more than 0.05 into it. Settled over the last 1 s: angular speed ≤ 0.05 rad/s, vertical speed ≤ 0.02. It rests as it fell: lean within 80–100° for the side, ≥ 170° for the roof. | ends at 94° and 179°, separation ≤ 0.019 |

W8 gates total speed after 4 s. R4 does not, because a nose-down or one-wheel landing turns fall into roll that a free-rolling car keeps (0.5 m/s at 4 s). W8's clearance bound is also left out: at 2.0 m the chassis meets the ground, as in W8's own structural drop.

### R5 Jumps (jumps.json J1 and J2: kickers whose ramps rise 1.2 and 2.0 m over 5.5 m in plan) onto flat ground — after R8
| Gate | Scenario | Bound and its source | Today |
|---|---|---|---|
| R5.1 flight | J1 at 23.6 and 29.7 m/s approach; J2 at 27.8 m/s (authored); full throttle | **Take-off** is the first sample with no wheel grounded past the lip. **Touchdown** is the first sample with one grounded. Take-off is asserted at least 1 s before touchdown. Airtime is within two steps of the ballistic time from the whole car's centre-of-mass position and velocity at take-off to its height at touchdown. During the flight, the centre of mass stays within 0.02 m of the ballistic path, which includes S5a's drag. The two-step allowance is the sampling of take-off and touchdown. | airtime within 0.002 s of prediction on all runs; path within 5 mm |
| R5.2 landing | as R5.1 | Finite. Sink ≤ 0.05 (W8, and the success criterion). Never past 90°. Settled over the last 1 s: vertical speed ≤ 0.02, pitch and roll ≤ 0.5°, separation ≤ 0.005. | with R8: J2 sink 0.023 (0.046 without), lean ≤ 61° |

R8 decides J2's sink, which is why R5 comes after it. Measured with the gear held (emulated in the probe), J2 at full throttle sinks 0.023 m and its axle tilts 8.9° rather than 17.8°. Without the hold it sinks 0.046 m, under the criterion's 0.05 but not by much.

J2 at 33.3 m/s, outside the envelope, landed past 90° once with the gear held, and upright without it. The landing is chaotic there, and it is recorded, not gated.

### R6 Rollover — the circles after S5a (S5a's steering aid lives in the car); the trips before
| Gate | Scenario | Bound and its source | Today |
|---|---|---|---|
| R6.1 course surfaces slide first | Full lock, throttle ramped 0.03/s, both directions, on asphalt (0.9) and dirt | **Demand:** sustained lateral acceleration over 0.1 s reaches ≥ 0.9 μ g, and sideslip ≥ 10°, so the car is at the grip limit. **Outcome:** the inner wheels are never both off for 0.25 s, and it never passes 90°. Source: μ (0.70, 0.50) is below the compliant stability factor on either side (≥ 1.03), so it must slide before it tips. | 0.65 g and 0.49 g, sideslip 16° |
| R6.2 grip ground tips at its stability factor | As R6.1 on ground friction 10, both directions | **Lift:** both inner wheels off for 0.25 s or more. The lateral acceleration at lift onset (from world velocity over 0.1 s, per L-ZKHGBSKAS25GP6BY) is within ±5 % of the compliant prediction, and below the rigid per-side factor. The prediction is a = (arm − m_s/m · h_s · sin φ(a)) / H, with roll φ from `theory::roll`. That is the springs letting the sprung centre lean outward, the only compliance the 4x4 has. | left 1.033 g against 1.037 predicted; right 1.097 against 1.103 |
| R6.3 tripped on a kerb | Sliding sideways on ice (μ 0.093) into a 0.15 m kerb, both sides | **CSV** (the critical sliding velocity of a tripped car) is √[2g(d − (H − h))(I/m + d²)] / (H − h). Here d is the pivot distance from the centre to the kerb's edge on that side, I is the whole car's roll inertia, and the speed is the **impact speed**. The car must strike at ≤ 0.9 × CSV and end upright (lean ≤ 10° at 5 s). It must strike at ≥ 1.1 × CSV and end on its side or roof (≥ 80°), not merely pass the balance angle. The ±10 % covers what the theory leaves out: the springs and the tyre's contact compliance. Measured, that puts the threshold 1–3 % low. | right: CSV 9.19; upright at 8.91 impact, over at 9.16. Left: CSV 9.75; upright at 9.41, over at 9.66 |
| R6.4 rail (finding) | As R6.3 into rollover.json's 0.27 m rail, right side | Finite. The rail was struck. Upright at 0.6 × CSV and over at 1.1 × CSV, both far from the measured transition. The transition itself is recorded, not gated. | CSV 13.36; tips between 9.92 and 10.43 (0.74–0.78 × CSV), not understood |

At 9.0 m/s on the right-side kerb the car passed its 64.5° balance angle (65.5°) and came back. The car is not rigid, so crossing the angle does not prove a rollover, and R6.3 asserts the outcome.

### R7 Recovery — after S5a
In the sim, the test overrides the fixture's 60 Hz to 240 Hz. The 4x4 is settled on its roof by physics (lean ≥ 170°, at rest), then a reset command arrives. It passes resets_to_its_start's bounds (at its spawn, every body ≤ 0.1, facing its start), and also:
- the drawn pose's history is the spawn, so nothing interpolates from the roof;
- gear 1st, no shift underway, high range;
- 1 s on, lean ≤ 0.5°.

car::place clears motion today but not the gear. Once S5a makes the gear a state that persists, the reset has to clear it, and the shift and range state too.

### R8 Gearbox in the air (B-DTCOKS3Q6YYFOX7M) — after S5a
**The inhibit.** While no driven wheel touches, the gearbox starts no shift: not up, not down, not to or from reverse, and no range change. As soon as one driven wheel touches, S5a's rules resume as they are. Its parts:
- **The predicate.** "Touches" is wheel::read's own contact test, factored out so both use it, and filtered to the driven corners. It means pressed contact with anything but the chassis, so a wheel scraping a wall or a prop counts as touching. That limit is accepted and stated in the code.
- **A shift already underway at take-off** completes. Its target was chosen on the ground, and stopping it would leave S5a's drive cut open.
- **Reverse.** The gear holds even against a reverse request, as the backlog's done-when says without exception. A throttle whose sign opposes the held gear gives no drive torque until a driven wheel touches.
- **Over-rev.** The wheel motor's target is the held gear's redline, so the wheels can spin no faster in the air. No other protection is needed.

| Gate | Scenario | Bound and its source |
|---|---|---|
| R8.1 holds | J1 at 29.7 m/s, full throttle. Airborne ≥ 1 s and take-off gear below top, both asserted. | No shift starts at any step whose apply saw no driven wheel touching. apply runs before the physics step, so each step's gear is compared against the predicate as of the previous sample, not its own. |
| R8.2 there was something to hold | as R8.1 | At touchdown, S5a's gear choice (a pure query on the current state) asks for a different gear than the held one, so without the inhibit it would have shifted. |
| R8.3 no overspin | as R8.1 | Fastest rim speed on the last airborne sample ≤ the held gear's redline rim speed × 1.001. The motor holds its target: today 72.930 against 72.930, and held 30.707 against 30.71. The 0.1 % is float rounding. |
| R8.4 resumes | J2 at 27.8 m/s. Take off in 2nd, landing at a road speed where S5a chooses another gear. | A legal shift starts within S5a's shift time plus one hysteresis decision after the first driven wheel touches. |

Measured with the hold emulated: no shift in the air, wheels at 2nd's redline (30.7 m/s) rather than 5th's (72.9), J2's sink 0.023 rather than 0.046. Today the gearbox shifts up to 5th three times in the air, and then down to 2nd after touchdown.

### R9 Finding: a fast kerb strike throws the hub off its joint's line at the game's step
This pins the wheel-joint failure the milestone asks for (D-RVOUF5ERZNJVVNK6). The quantity is the joint's own constraint error: wheel::read takes both anchors into the world and removes travel along the suspension, so neither travel nor tyre penetration is counted. At 33.3 m/s the hub is 0.110 m off line while the tyre is only 0.005 m into the kerb.

| Strike, coasting | 240 × 8, continuous collision on (the game) | 240 × 8, continuous off | 480 × 8, on | approach shifted by ¼, ½, ¾ of a step (240, on) |
|---|---|---|---|---|
| 0.10 kerb at 33.3 m/s | **0.110** off line, rise 0.43 | 0.010, rise 0.22 | 0.006, rise 0.22 | 0.098, 0.063, 0.115 |
| 0.19 kerb at 27.8 m/s | **0.077**, rise 1.89, ends on its side | 0.020, rise 0.49, upright | 0.014, rise 0.42 | 0.067, 0.058, 0.064; rise 1.77, 1.65, 0.52 |
| 0.30 kerb at 22.2 m/s (wall) | 0.082, rise 0.77 | 0.045 | 0.036 | 0.063, 0.046, 0.053 |
| washboard w2 at 22.2 m/s (authored) | **0.047** | 0.003 | — | — |

**Speed sweep**, 0.10 kerb at 240 Hz: off line ≤ 0.006 up to 19.5 m/s with continuous collision on or off; 0.040 at 21 m/s with it on and 0.006 with it off. 32 sub-steps leave both strikes as they are. These are associations only, and no cause is claimed. The reviewer's hypothesis fits them: Box3D switches a body to continuous collision by its motion including rotation, which for this sphere happens at about 18.6 m/s at 240 Hz and 37.3 m/s at 480 Hz. Its time-of-impact correction moves the wheel and not the chassis it is jointed to. The 0.30 wall is not a clean control: its error falls with the step but stays 0.03–0.04 m, the wall-stop compliance R2 records.

**The test** asserts the failure on both climbable strikes (0.10 at 33.3 m/s, 0.19 at 27.8 m/s):
- **At the game's settings:** finite; the kerb was struck; hub off its line ≥ 0.05 m at each of the four approach phases (smallest today 0.058).
- **Control, continuous collision off at 240 × 8:** finite; struck; off line ≤ 0.03.
- **Control at 480 × 8:** finite; struck; off line ≤ 0.03.

Launch height and end pose are recorded and not asserted, since they swing from 0.52 to 1.89 m with the approach phase.

The test's header records the conditions:
- coasting, straight on;
- contact hertz 30;
- tyre a 0.375 m sphere;
- the joint's constraint hold at 60 Hz with damping 2 (tuning's hold); the spring's own ≈ 8 Hz is a different thing;
- kerb face vertical, ground friction 1.0.

If a goose_physics bump cures it, the test goes red. That bump (D-23IZ7YJAH4XQ4H5O) checks the formerly failing configuration and turns the test into a positive gate. Nobody widens the assertion.

**What a superseding decision needs, recorded and not designed:**
- the onset, between 19.5 and 21 m/s at 240 Hz;
- that washboard w2 at its authored 80 km/h is past it;
- the four controls above;
- a second, separate mode. An overspun wheel landing tilts its axis 17.8° off the axle at 240 Hz and 9.2° at 960 Hz. Holding the gear brings it to 8.9° at 240 Hz, and its cause is not established.

### R10 Low range — after S5a
**The mechanism** follows skelly's rule (deadvox decision 0015, `Powertrain.changeRange`):
- One ratio, 2.7213 for this 4x4 (`vehicle::low_range`), gears the whole drive behind the gearbox.
- A range change is asked for by a `change_range` field on command::Command. Input reaches the sim only as a command (D-F3G7J4PTL2L7V7IN), and a key binding gives it.
- The car takes the change only while the wheels would turn the engine slower than its idle in low range's first gear. For this build that is 0.99 m/s. The bound comes from the build's own engine and ratios, so it needs no tuning value. Asked faster, the change is refused.
- S5a's gearbox selects on the overall ratio, gear × range. The range starts high, and a reset returns it to high.

| Gate | Scenario | Bound and its source |
|---|---|---|
| R10.1 changes only at a crawl | Ask at 0.9 × and 1.1 × the crawl bound | Taken below, refused above. The bound is computed from idle, first gear, low range and final drive. |
| R10.2 climbs what high range cannot | From rest on the grade where high range's a_min (R1.1) is negative and low range's is positive, both below the friction limit | High range: no progress in 4 s. Low range: mean acceleration ≥ its a_min. |
| R10.3 holds a descent | Coasting in low range's first gear down a 0.3 grade | Speed settles within ±10 % of where S5a's engine braking through the low gearing balances gravity less rolling drag. The ±10 % is the revs-to-torque curve's interpolation and the effective-mass transient. Mutation: in high range it runs away. |

## Car and content changes
- **car / wheel (after S5a):**
  - the in-air inhibit, against S5a's gearbox;
  - wheel::read's contact test factored out for it;
  - the range state, and its change through a new `change_range` command field and a key;
  - the reset clearing gear, shift and range state.
- **Test layer:**
  - scenario helpers: a hull feature (kicker, hump), a pose of the whole car, a body-contact query for "struck";
  - theory functions for each prediction above;
  - R9, a test that asserts a failure.
- **Content:** none for the gates. J1's start and note are decided after S5a, on the real course.

## Other slices
- **S5a owns tuning and the gearbox.** S5b's inhibit, low range and reset are written against S5a's merged interface.
- **Everything S5a changes is re-measured:**
  - coasting and retained speed: engine braking, drag;
  - braking: the brake split;
  - climbing: launch torque, drive shares;
  - lift and cornering: the steering aid;
  - the R9 approach: engine braking slows the coast to the kerb.
- **R9 needs exact approach speeds.** At the step's 0.4 s coast to the kerb, S5a's engine braking takes some 0.2 m/s off. That stays inside the measured onset margin, and step 10 confirms it.
- **The 1st-gear redline on slopes is S5a's.** On a slope the gearbox stays in 1st at its redline (20.1 m/s), because 1st's torque at redline beats 2nd's. That is S5a's "80 km/h in 1st". R1's climb predictions take S5a's shift rule as given.

## B-6HQ4DFTH67RYX6NT: hang the wheels on the axle beams
Not needed by S5b, so it stays in the backlog. No gate here fails or is shaped by independent corners. Beams would change how load spreads on crossed ground (W6.3), which is a realism matter rather than a limit S5b proves, and would reset every bound here.

## Alternatives considered
- **Gate on the shipped course:** lost. Content is the designers'.
- **Bounds as today's values plus padding:** lost. They pass or fail for the wrong reason after S5a, and cannot tell physics from the solver.
- **Fix R9 inside S5b:** lost. Continuous collision on wheels, a finer step and cast wheels are all candidate remedies with unmeasured costs. Continuous collision is what keeps W11's walls from being tunnelled. The choice is a superseding decision's, not this slice's.
- **The gear from road speed while airborne:** lost. It is a second selector beside S5a's.
- **Physical self-righting:** lost. Nothing in the milestone asks for it, and the reset recovers the car.
- **Low range by its own automatic:** lost. skelly selects it by hand near a standstill, because the dogs have no synchromesh. An automatic would need a rule for when crawling is meant.

## Risks & open questions
- **S5a's merge moves R1, R6's circles, R7, R8, R10 and the coasting controls.** Mitigation: the predictions are functions of the rig, and those gates are written after S5a.
- **R9 asserts a failure.** A bump that cures it turns the suite red on purpose.
- **Washboard w2 at 80 km/h is inside the authored envelope and past R9's onset.** R3 cannot gate it until the owner rules on the envelope (question 3).
- **The rail trips at 0.74–0.78 of the predicted critical sliding velocity, unexplained.** R6.4 records it.
- **Chaotic outcomes** (launch height, J2 at 33.3 m/s) are never asserted; the robust quantities are.
- **Suite time.** The budget is set per group, in PLAN.md.

## For the owner
1. **Holding the car on a hill.** The brake pedal reverses below 1 m/s (D-FPHPJDPBSYO2GXX2), so at a standstill only the rear handbrake holds. Theory puts its limit on dirt at 29 % nose up and 22 % nose down; those are thresholds, not guaranteed holds. Direct all-wheel braking held 45 % in the probe, but the game's pedal mapping does not give that.
   - (a, recommended) Keep it: the pedal reverses below 1 m/s, and the handbrake is the hill hold.
   - (b) The pedal holds at a standstill, and reverse needs the pedal released and pressed again. This changes D-FPHPJDPBSYO2GXX2 in S5a's area.
   - (c) A hill-hold that keeps the brakes on until throttle.
2. **J1 from rest: which landing is it for?** At its course note's 85 km/h the run-up was meant for one landing; the 4x4 reaches 107 km/h today, and S5a will change that. Once S5a merges, S5b measures J1 on the real course from the chosen start and sets the start and note to match.
   - (a, recommended) Landing on the down ramp, past the table.
   - (b) Clearing the whole table and ramp.
   - (c) Landing on the table.
3. **Are fast strikes inside the envelope S5b must prove now?** The course authors kerbs at 15 and 40 km/h, washboard w2 at 80, J2 at 100. At the game's settings:
   - a 0.19 m kerb at 100 km/h can launch the car 1.9 m and roll it;
   - a 0.10 m kerb at 120 km/h throws the hub 11 cm off its joint's line;
   - washboard w2 at its own 80 km/h throws it 4.7 cm, against the 3 cm W8 holds;
   - below about 20 m/s none of this happens.

   The choices:
   - (a, recommended) The kerb strikes at 100 km/h and more are outside the required envelope. w2 at 80 is inside, so it stays a known failure pinned by R9, and its fix is decided in a later slice once its options are measured.
   - (b) The kerb strikes are outside, and w2's failure must be fixed within S5b.
   - (c) All of them are inside, and the fix belongs to S5b.
4. **Low range's control.**
   - (a, recommended) A key toggles the range, taken only at a crawl, as skelly does.
   - (b) The same, plus a display of the range.
