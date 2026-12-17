# Design

## Problem
After S4 the C3 line drives skelly's 4x4 on the proving ground, and W0 to W12 hold it to its parts on level ground with level four-wheel landings. The course asks for more (content/course/grades.json, rough.json, jumps.json, rollover.json): hills to 100 %, side slopes, kerbs to 0.5 m, humps and two washboards, rubble, a causeway and ledges, two kickers, and rails on an ice lane to trip a sliding car, each with an `s5b_` start at its authored speed. Nobody knows where the C3 car climbs, holds, rolls or breaks there, or which of those limits are physics and which the solver's. D-NX224MMW3L42D7YP keeps the wheel joint until a test shows it failing, and W found no such failure on this line (L-TEX4ZT457BV4FB7M), so S5b has to find one and pin it. Two known faults are also S5b's: the gearbox hunts in the air (B-DTCOKS3Q6YYFOX7M; `drivetrain::best_gear` takes the gear from the wheels' spin every step, airborne or not), and the car reaches J1's lip at about 107 km/h from rest against the course note's 85 (B-FT6UP4XCLR5DH2AK).

The authority is the Goose S5b, U-UDMA444MQHUP43DM at d4e4fb3: five criteria and an empty design. The Goose line designed it after that commit, through three reviews, on its branch slice/rough-ground-and-air (c575a8c), and its owner answered four questions there (afe1778, sheet s5-decisions). That design's gates R1 to R10 are the starting point here: its derivations are carried, its figures are not, since they were measured on the Goose car under Goose's friction mixing (dirt 0.504 where this line's rule gives 0.650, D-G56RCNKVLOCELJNC), and its owner's answers came after the authority, so each is put again here (D-UJCKJY3HR4YHVRY7). Pomar has no S5b.

## Approach
Every gate runs on the 4x4 at the game's step (`harness::the_games()`, 240 Hz in 8 sub-steps, D-WLIIH7NBQGAYV46D) and says so in its name. Other rates and settings appear only as controls or measurements.

**Bounds.** Each bound is one of four kinds, named beside it: a prediction worked by a theory function from the rig, valid over a stated interval, so that S5a's retune moves the bound with the car; a W bound reused or extended, named as such; a control run, the same scenario without the feature; or an engineering requirement, labelled, with its reason. No bound is a measured value with a margin added. A gate the car fails at a bound worked this way goes to the owner with the run, never to a wider bound.

**Proof of exercise.** Each gate also asserts that it did what it claims: the obstacle was pressed and crossed, the car really cornered, lifted or flew. A car that stood still fails every gate.

**Mutations.** Each PR names the mechanism changes that must turn each gate red and which assertion each kills; each is applied alone, run and reverted, and the PR records the test that caught it (S4's harvest: ablations made in sets hid which test caught which).

**Test worlds, shipped surfaces.** A gate builds its own world from the harness's flat ground and a feature whose dimensions the test states (a 0.19 m kerb, a 0.10 m hump 4 m long), so that a designer's edit to the course moves no gate; the feature's surface is read from content/course/surfaces.json by id, the one source of grip (D-G56RCNKVLOCELJNC), as the harness already reads it. Only J1's reconciliation runs the shipped course, as a measurement that sets content, not a gate.

**The envelope.** "At speed" means the speeds the course authors: kerbs at 4.2 and 11.1 m/s, humps at 16.7, washboard w2 at 22.2, J2 at 27.8, the rollover rig at 16.7, rubble at 2.8, the causeway at 8.3, the ledges at 3.0. A gate holds the envelope; what question 4 lets stand inside it is recorded with its run, and strikes beyond it are measured, not gated.

### The pieces, and where each lives
| piece | where | new or reused |
|---|---|---|
| A hull feature (kicker, hump, washboard), a pose of the whole car, "struck" (a pressed contact between a named body and the chassis or a wheel, and which came first), per-axle crossing of a feature's faces, the whole car's centre of mass and its velocity | src/scenario (ground.c3, keyed.c3, obstacle.c3, motion.c3) | extended: `ground::add_ridge`, `keyed::lift`, `obstacle::pressed_on`, `Scenario.add_slab` and `fixture::Car.centre` are the starting points |
| The predictions: per-side static stability factor, the compliant lift, the critical sliding velocity and balance angle over an edge, the rigid-axle kerb ratio, the ballistic path and airtime, the most lean the springs allow, the axle-limited stop on a grade, the climb's lower bound | src/scenario/theory.c3 | extended, beside `tipping_bank`, `roll` and `axle_stiffness` |
| The gates | src/sources_tests: rough_tests.c3 (R2, R3, R9, R10), air_tests.c3 (R4, R5, R8), rollover_tests.c3 (R6, R7), slope_tests.c3 (R1) | new; they build the shipped 4x4, so they live where W's do |
| Whether a driven wheel touches | src/sim/vehicle/wheel.c3 | the contact test factored out of `Wheel.read_contacts`, so the reading and the hold share it |
| The gear held in the air | src/sim/vehicle/car.c3, drivetrain.c3 | `Car.apply` keeps `Car.gear` while no driven wheel touches; `drivetrain::answer` takes the gear it is held in |
| J1's start and note | content/course/jumps.json | changed once, by the measurement, as question 3 says |

### The gates
μ is the mixed friction, the tyre's 0.775 times the surface's factor (D-G56RCNKVLOCELJNC): dirt 0.650, concrete and dry asphalt 0.775, ice 0.120. The Goose figures quoted are Goose's, for comparison only; each PR measures this line's and records them in Evidence beside them.

**R1 Slopes** (grades.json's hills and side slopes, on dirt), after S5a, since the predictions need S5a's launch, brake split, engine braking and drag.
- R1.1 climbs: from rest, full throttle, on a fixed 0.3 grade and on the grade where the bound falls to 0.25 m/s². Mean acceleration over the interval at least the bound: each driven wheel pushing the lesser of its share of the curve's least torque between idle and redline through first and μ times its load moved by the grade, less gravity, rolling drag and drag at the interval's top speed, over the effective mass. The interval ends at 2 s, the first shift or first's redline, whichever comes first, so the bound holds whatever S5a does to the launch.
- R1.2 refuses: as R1.1 at 1.1 times the friction limit (tan θ = μ, 0.715 on dirt): drive engaged (the driven rims at least 1 m/s faster than the road) and at least 0.5 m down the slope in 4 s. Coulomb: nothing driven climbs past tan θ = μ.
- R1.3 holds and R1.4 slides: nose up and nose down at 0.9 and 1.2 times the theory's limit, the lesser of the holding torque and the held axle's grip under load transfer. Held: the largest excursion over 1 to 6 s at most 0.05 m; sliding: at least 0.5 m down over the same. Which brake holds is question 2: the handbrake alone under (b), and the pedal at a standstill as well under (a), each with its own limit.
- R1.5 stops downhill: from 8 m/s down a 0.3 grade, full pedal: stops below 1 m/s (and fails if it never does), the distance within 0.95 to 1.05 of the axle-limited model (each axle the lesser of its brake torque over the radius and μ times its load, moved forward by the grade and by braking), whose two tolerances are Goose's, each with its reason (the grip-limited axle's wheels as effective mass or not; the load transfer's onset).
- R1.6 coasts downhill: 3 s from 8 m/s down 0.3 and 0.55: the gain at most g sin θ t m / m_eff, nothing adding energy, and at least that less rolling drag, drag and the most engine braking in the held gear.
- R1.7 crosses a side slope: a test-built face of the course's cross section (12 m of slope across) but 60 m long, so that the whole car can be on it while it is measured; the car enters at mid-width at 5.6 m/s, throttle 0.3, banks 0.1, 0.2 and 0.3. The span measured is the face's middle 40 m: the front axle's hubs enter it and the rear axle's leave it within 1.5 times (40 m + wheelbase) / 5.6 s; while each axle's hubs are within the span, each hub stays on the slope (at least half the tyre's width inside both of its edges); and the largest lean stays below the compliant tipping angle.
- R1.8 measured, not gated (question 1): on dirt from rest at full throttle in the highest range S5a ships, grades stepped by 0.05 up to tan θ = μ, the steepest the car climbs (at least 0.5 m up in 10 s, the drive engaged), recorded against 0.9 μ.

**R2 Kerbs** (rough.json's: 0.05 to 0.5 m tops, 12 m wide, 6 m deep), straight on, coasting. Every run is finite and struck; each speed has one flat control coasting as far, as W6.1 has.
- R2.1 crossed: 0.05 and 0.10 at 4.2 and 11.1 m/s, 0.19 at 11.1. Struck tyre first; both axles' hubs past the near face and then the far face, the run going on at least 1 s after; no gain (at most 1.01 of the control's speed); kept speed at least the control's times (cos α)², cos α = (r − h) / r, labelled an engineering requirement (one rigid axle's plastic impact at the edge, squared for two axles; not a bound for a sprung car); no launch: chassis rise over standing at most h plus bump travel, tyre into the kerb at most 0.05 m (W11.3's), hub separation 1 s after at most 0.005 m (W8's settle).
- R2.2 kerbs as walls: 0.30, 0.375 and 0.50 at both speeds, 10 s. First contact as the geometry predicts (the tyre where the kerb's top is below the chassis's lowest front point, else the chassis); W11.3's outcomes and bounds (`obstacle::ending`: thrown back at most 0.15 of the approach, rolled back no further than that rebound coasts, at rest over the last second, facing the way it came); lean at the end at most 30 degrees; nothing past the far face; tyre into the kerb at most 0.05 m; no launch.
- R2.3 the slow 0.19 m kerb, at 4.2 m/s, 10 s: on the Goose car the front climbed, the rear hung, and the car came back at 0.22 of its approach, past W11.3's 0.15, still moving at 6 s. Its gate is question 4's: under (a) it is an exception gated on its bounded outcome only (finite; struck tyre first; the front axle's hubs past the near face; nothing past the far face; tyre into the kerb at most 0.05 m; no launch; thrown back at most 0.3 of the approach, twice W11.3's 0.15, labelled an engineering requirement that bounds a hang without asserting how it settles), the run recorded; under (d) it is held to R2.2's walls' bounds whole.
- Recorded, not gated: the walls' peak hub separation, which the superseding decision will want.

**R3 Bumps** (rough.json's humps and washboard w1), on dirt.
- R3.1 humps 0.05, 0.10 and 0.15 (4 m base, 1 m top) at 16.7 m/s, coasting, with a flat control: struck and crossed as R2.1; no gain; the chassis never touches; travel never more than 0.03 m past the upper limit; peak separation at most 0.03 m and 0.005 m 1 s after (W8's sub-metre bounds, extended here as limits).
- R3.2 washboard w1 (0.05 m every 1.2 m, 16 ridges) at 16.7 m/s, throttle 0.5, with a flat control at that throttle: every ridge struck, the rear hub past the last, the rest as R3.1.
- Washboard w2 is R9's, as question 4 has it.

**R4 Landings** (B-EA6ZAZUCLD7INNAF): the car posed and dropped, coasting. The pose sets the contact order and the test asserts it from each wheel's first grounded sample: three wheels (level, onto a 0.10 m platform under three, the fourth over open ground), one side (rolled 15 and 30 degrees), one wheel (pitched 12 degrees nose down and rolled 12), pitched (15 up, 30 down).
- R4.1 wheels first, from 2.0 m, and level and rolled 30 degrees from 6.6 m (as hard as J2's touchdown): finite; the order as set; sink at most 0.05 m and fastest rise at most 1.05 of the fall (W8's MAX_SINK and ENERGY_SLACK, reused); peak past the upper limit and peak separation at most 0.03 m (W8's, extended to these heights); lean never growing by more than atan(full travel / track), the most the springs let the car roll past its pose on flat ground; settled over the last second (vertical speed at most 0.02 m/s, separation at most 0.005 m, on flat ground pitch and roll at most 0.5 degrees).
- R4.2 on its side and on its roof, from 2.0 m: finite; the chassis pressed on the ground and no more than 0.05 m into it; settled (angular speed at most 0.05 rad/s, vertical speed at most 0.02 m/s); lean 80 to 100 degrees for the side, at least 170 for the roof.
- W8's speed after 4 s and its clearance are not gated here: a tilted landing turns fall into roll that a free-rolling car keeps, and at 2.0 m the chassis meets the ground as in W8's own structural drop.

**R5 Jumps** (jumps.json's J1 and J2, kickers rising 1.2 and 2.0 m over 5.5 m) onto flat ground, after R8, at full throttle. Take-off is the first sample past the lip with no wheel grounded; touchdown the first after it with one.
Three sets of runs, each its own case:
- the authored fly-bys: test-built kickers with the car placed as the authored starts place it, s5b_jump_j1_70 (19.4 m/s) and s5b_jump_j2_100 (27.8 m/s) at their distance before the kicker, at full throttle from there. Each start's speed and distance is a snapshot frozen into the test as a constant, copied from content/course/jumps.json when the test is written and named so, so that a designer's edit of the course moves no gate (the isolation rule above, and the Goose design's). Whether the shipped starts still match their snapshots is a measurement, not a gate: PR 8's run on the shipped course records each start's speed and distance beside its snapshot, and a difference goes into Evidence and to the PR's review;
- the fixed lip speeds: J1 at 23.6 and 29.7 m/s, the Goose design's, set at the lip by the approach so that they do not move with S5a's drive;
- the reconciled J1: added by PR 8, at the lip speed its measurement on the shipped course from s5b_jump_j1_standing records.

Each run asserts its lip speed before it gates (proof of exercise).
- R5.1 flight: airborne at least 1 s; the whole car's centre of mass within 0.02 m of the parabola from its take-off state, drag included once S5a has it; the airtime within two steps of the ballistic time to the measured touchdown height (the two steps are the sampling of take-off and touchdown).
- R5.2 landing: finite; sink at most 0.05 m (W8's, and the criterion's); never past 90 degrees; settled as R4.1.
- Recorded: J2 at 33.3 m/s, beyond the envelope, which on the Goose car struck the ramp's side going up.

**R6 Rollover.**
- R6.1 the course's surfaces slide first (after S5a, whose steering and differential live in the car): full lock, throttle ramped 0.03 a second, both ways, on dry asphalt and dirt. Demand: sustained lateral acceleration over 0.1 s at least 0.9 μ g and sideslip at least 10 degrees; outcome: the inner wheels never both off for 0.25 s and never past 90 degrees. μ (0.775, 0.650) is below the compliant stability factor on either side, so it must slide first.
- R6.2 grip ground tips at its stability factor (after S5a): as R6.1 on ground friction 10: both inner wheels off for at least 0.25 s, the lateral acceleration at the lift's onset (world velocity over 0.1 s, L-ZKHGBSKAS25GP6BY) within 5 % of the compliant prediction. The prediction is a factor, dimensionless: k = (arm − m_s / m · h_s · sin φ(k g)) / H, where `theory::roll` takes the physical lateral acceleration k g in m/s² and gives the sprung mass's roll φ, solved for k by fixed-point iteration from the rigid factor arm / H. The measured side is a / g at the onset. Both stay below the rigid per-side factor. Per side, because the whole car's centre sits off the midline (D-DU42U7DAXOV6LMZ7).
- R6.3 tripped on a kerb: sliding sideways on ice into a 0.15 m kerb, both sides. The critical sliding velocity at impact, √[2g(d − (H − h))(I/m + d²)] / (H − h), d the pivot distance from the centre to that side's edge, I the whole car's roll inertia. Two runs a side, each with its impact speed asserted inside a narrow window before its outcome is read (the approach is chosen so that it lands there): struck at 0.85 to 0.90 of it, upright (lean at most 10 degrees at 5 s); struck at 1.10 to 1.15 of it, on its side or roof (at least 80 degrees). A run whose impact falls outside its window fails as unexercised, so a slide that reaches the kerb at 0.2 or 2.0 of the velocity proves nothing and passes nothing. A recovery case near the balance angle asserts the outcome, not the angle, since a sprung car can pass it and come back.
- R6.4 the rail (a finding): as R6.3 into rollover.json's rail, whose top is at 0.27 m and the ice lane's at 0.02 m, so 0.25 m stands above the surface the car slides on; the test-built rail stands 0.25 m and the critical velocity is worked with h = 0.25 m. Finite, struck, upright with impact at 0.55 to 0.60 of the critical velocity and over at 1.10 to 1.15, windows asserted as in R6.3, a coarse regression check; the transition recorded. The Goose design named it a 0.27 m rail and found the car tipping at 0.74 to 0.78 of that velocity, unexplained; whether the height accounts for part of that is recorded with this line's figure.

**R7 Recovery**, as question 5 settles. Under (a): from a car settled on its roof by physics, in a gear above first (asserted before), a reset command meets S4's reset bounds (src/tests/sim_tests.c3, `a_reset_puts_the_car_back_at_rest`: every body at its placement and still, the previous pose the placement), here from the roof rather than from a drive; the gear first and the air's hold disarmed; and 1 s on the lean is at most 0.5 degrees. Once S5a's gearbox has more state than the gear (a shift with its time left, interruption, a range), the setup asserts a non-default value of each before the car is rolled (as the Goose design: a gear above first, a shift under way with interruption on, the range not the default), and the reset is gated to clear every one of them to its default; the S5a PR that adds the state extends R7 with it, or PR 6 does if that PR has merged first.

**R8 The gear held in the air** (B-DTCOKS3Q6YYFOX7M). Each step, before the gearbox decides, the car asks whether any driven wheel touches: the contact test `Wheel.read` already makes (pressed contact with anything but its own chassis), factored out and filtered to the driven corners; so a wheel scraping a wall or a prop counts as touching, a limit stated in the code. `Car.apply` runs before the world steps, so the step's answer comes from the contacts the last step left; the tests compare each step's gear with the predicate as apply saw it. While no driven wheel touches, the gear is held: a reverse asked in the air is held like any change, and a throttle against the held gear drives nothing until a wheel touches; the motor's target stays the held gear's redline, so the wheels spin no faster in the air.

The hold is armed only once a driven wheel has touched since the car was built or last placed (`car::build`, `Car.place`, and so every reset); until then the gearbox decides as it does today. A car built or placed in the air, as W2.4's `a_reversing_throttle_drives_every_wheel_back_towards_the_redline` builds one (src/sources_tests/drivetrain_tests.c3, a car never stepped and never grounded that is asked for reverse and must take it at once), is therefore not held, and a car placed again is unarmed and back in first, as that test also asserts. Why not exempt a selected reverse instead: the Goose design holds a reverse asked in the air like any change, so that a car cannot land driving backwards; arming keeps that and leaves every W2.4 case, none of which leaves the ground after touching it, as it is. A test seam on the car turns the hold off for the matched runs. Where S5a's gearbox has more state than the gear (a shift under way, its time left, a range), the hold freezes all of it, and S5a's PR that adds the state extends R8 to it (question 6), or PR 6 does if that PR has merged first; R8.1 then compares the whole state step to step, R8.3 becomes a timed shift's start, and R8.6 is added.
- R8.1 holds: J1 at 29.7 m/s, full throttle, airborne at least 1 s with the take-off gear below top (both asserted): at every step the hold equals "no driven wheel touched in the sample apply saw", and at every step that saw none the gearbox's state is unchanged from the step before.
- R8.2 something to hold: the same run with the hold off starts at least one shift in the air (the Goose car shifted up three times), so R8.1's hold prevented real shifts.
- R8.3 resumes on contact: J2 at 27.8 m/s with the held gear wrong for the landing speed (asserted from the held state: the gearbox's rule gives another gear at the first sample with a driven wheel touching): on today's stateless gearbox, the gear changes within one step of that contact. On a gearbox whose shift takes time, the gate is the Goose design's instead: a shift starts within S5a's decision latency plus one step of that contact (its completion is the shift's own time, S5a's to gate), and the precondition reads S5a's shift rule from the held gear and that sample's grounded wheel speed.
- R8.4 no overspin: the fastest rim speed at the last airborne sample at most the held gear's redline rim speed times 1.001 (float rounding).
- R8.5 arming: a car built in the air and never grounded takes reverse on a reversing throttle at once, and a car placed again after a held flight is unarmed and in first; a car that has touched and then leaves the ground is held. W2.4's tests in src/sources_tests/drivetrain_tests.c3 pass unchanged, which PR 5's CI run shows. Mutations: the hold armed from the start (kills R8.5's first case and W2.4's reverse test); `Car.place` leaving it armed (kills the second).
- R8.6 a shift under way at take-off, once S5a's gearbox times its shifts: J1 at 29.7 m/s with interruption on (and off, if S5a makes it optional), the gear seeded one below the rule's choice and the car placed so that the upshift starts less than 0.25 s before take-off; asserted at take-off: a shift under way with time left above zero. Gated: the time left frozen, to the float, at every airborne step; the shift completes after touchdown within the time that was left plus one step, counted from the first driven contact. Mutation: the countdown left running in the air (kills the frozen assertion).

**R9 The wheel-joint failure** (D-NX224MMW3L42D7YP). The quantity is the joint's own constraint error, `wheel::State.separation`: both anchors taken into the world and travel along the suspension removed, so neither travel nor tyre penetration counts. The Goose car, on this Box3D revision, threw the hub 0.058 to 0.115 m off line on a 0.10 m kerb at 33.3 m/s and a 0.19 m kerb at 27.8, and 0.044 to 0.047 m on washboard w2 at its authored 22.2 m/s, at the game's settings; 0.003 to 0.020 m with continuous collision off, and 0.006 to 0.014 at 480 Hz. PR 1 measures this line's first, at four approach phases a quarter step apart. The test then reproduces the failure question 4 names, each case with its controls:
- at the game's settings: finite; struck; off line at least the failure's floor at each of the four phases (Goose's floors: 0.05 m for the strikes, 0.03 for w2, the 0.03 being W8's limit extended here);
- control with continuous collision off at 240 Hz in 8, and at 480 Hz in 8: finite; struck; within the limit.
The test's header records the conditions: coasting and straight on (w2 at throttle 0.5), the tyre a 0.375 m sphere, the joint's hold hertz and damping from content/tuning.json, the kerb's face vertical, the ground's surface. A Box3D bump that cures it turns the test red on purpose; the bump (D-X6QECLN7S6XDHDR5's pin, a change of its own) then turns it into a positive gate, never a wider assertion. No cause is claimed: the Goose reviewer's hypothesis (Box3D's time-of-impact correction moving the wheel and not the chassis once the sphere's motion triggers continuous collision, about 18.6 m/s at 240 Hz) is recorded as a hypothesis, with the onsets, the controls, the walls' separate case and the overspun landing's axle tilt, as what a superseding decision would need.

**R10 Crossed ground** (rough.json's rubble, causeway and ledges, which no Goose gate ran), test-built copies of each feature by its dimensions, run at the authored start's speed and a fixed throttle from the start's distance. Gated from the start, every run:
- finite at every sample;
- struck: `obstacle::pressed_on` the feature's bodies, with which wheel (or the chassis) touched first recorded, and at least one tyre pressed on each rubble block in the car's path and on each causeway bank, so a car that rolled round it fails;
- crossed: both axles' hubs past the feature's far end, the run going on at least 1 s after;
- no launch: the chassis's rise over its standing height at most the feature's highest point plus bump travel (0.2 m), the bound R2.1 uses; off a ledge's far edge, the landing held to R4.1's sink (0.05 m) and settle;
- no tunnelling, judged against the feature's solid volume and never by the car's place along the track, so that crossing over a feature and passing through it read differently: at every sample no tyre deeper than 0.05 m into a feature body and no chassis shape overlapping one by more than 0.05 m (W11.3's bound; a Box3D distance query between the shapes); and between samples, a shape cast of each chassis shape and each tyre from its pose at one sample to its pose at the next finds no feature body it would enter deeper than that bound, so a body that passes through a feature within one step is caught as well; peak hub separation at most 0.03 m (W8's, extended as in R3), a breach of which is R9's material and recorded there as well.

Each wheel's load and travel are recorded, and whether a wheel goes unloaded while its axle-mate carries. A failure goes to the owner with the run, never to a weaker gate, sorted by its cause:
- through the independent corners (a wheel hanging unloaded where a beam axle would load it, the car stopped or turned by it): the scope change the milestone names for B-6HQ4DFTH67RYX6NT;
- through the joint (separation past its bound): recorded with R9 as a further case of the joint's failure, and question 4's ruling applies to it as to w2;
- anything else (clearance, grip on rubble, the drivetrain at a crawl, a launch, tunnelling): a gate failure of this slice, put to the owner as a question with the run and the fix options, S5a's if it is the drivetrain's.

### J1's lip speed (B-FT6UP4XCLR5DH2AK)
After S5a's gearing and drag are merged, PR 8 drives the shipped course from s5b_jump_j1_standing at full throttle, records the lip speed and where the car lands, and sets the start's distance and its note so that the car lands where question 3 says; s5b_jump_j1_70's note is checked against the same run. The measured lip speed becomes R5's reconciled J1 run, gated as R5.1 and R5.2 gate the others. This is the one content change of the slice, measured and not gated, and it drops the backlog item.

### The owner's notes
The S4 first drive (sheet c3-s4-first-drive) has not come back. Where its notes touch this slice's ground they land here: a note on slopes, kerbs, landings, rollover, the reset or the gear in the air is recorded in STATE.md's Context with the gate it bears on; one asking for a bound or a recorded exception to change goes to the owner as a question before the PR it shapes; one asking for a mechanism (a hill hold, low range, beam axles, self-righting) is a scope change put to the owner, and if it is the drivetrain's it is S5a's. Notes that come before execute are folded into this design's revision; notes after it are taken in by the PR that touches them, or by PR 8. The slice ends with the owner's own drive of the grades, rough ground, jumps and rollover rig on a dert sheet with the build and tuning identity (`mise run drive`).

### Shared pieces with S5a and S5c
- S5a owns the drivetrain, the pedals, the gearbox and the tyre. S5b's gear hold is a change in S5a's files that S5a's lead reviews; its surface is the contact predicate, the held gear passed to `drivetrain::answer`, and the test seam. Whichever of S5a and S5b merges second rebases onto the other.
- The gates whose bounds read S5a's drive terms (R1, R6.1 and R6.2, R5's drag, J1) are written after S5a merges; PR 6 re-measures every earlier gate on S5a's car and re-derives, never widens, a bound that moves.
- S5c owns the second vehicle and its reset; nothing here builds a second car.

## Pull requests
Each with its tests, its STATE.md update and the C3 CI job green, after an independent review; each merges on its own and leaves c3 working, W0 to W12 and W2.4 passing. No PR starts before the unit is in execute, which needs the review through and every question answered. Each states its added suite time against its budget (a simulated second at the game's step costs about 0.085 s on the Goose host; PR 1 measures this line's), and cuts a run to the interval it measures before it thins a required case.

One dependency graph (an arrow: merged before the next starts):
- 1 → 2, 1 → 3, 1 → 4, 1 → 5
- S5a and 1 to 5 → 6 → 7
- S5a and 5 → 8

1. **Helpers, theory and the joint failure** (R9). The scenario helpers and theory functions, each theory function held by hand-worked cases on made-up inputs and by the 4x4's own figures; the joint failure measured on this line and pinned with its controls; its learning harvested. Shaped by question 4.
2. **Kerbs, bumps and crossed ground** (R2, R3, R10). Shaped by question 4 (the recorded exceptions).
3. **Landings** (R4). Drops B-EA6ZAZUCLD7INNAF's note as met. Shaped by no question.
4. **Trips and the recovery** (R6.3, R6.4, R7). Shaped by question 5.
5. **The gear held in the air and the jumps** (R8, R5 on today's drive). The predicate, the hold and its seam, reviewed by S5a's lead; B-DTCOKS3Q6YYFOX7M dropped. Shaped by question 6: under (b) it moves after S5a and joins PR 6's side of the graph.
6. **Slopes, on S5a's car** (R1, and every earlier gate re-measured; R1.8's climb limit reported to the owner and S5a). Shaped by questions 1 and 2.
7. **The circles** (R6.1, R6.2). Shaped by no question.
8. **J1 reconciled and the notes taken in.** The J1 start and note, R5's reconciled run at the measured lip speed, B-FT6UP4XCLR5DH2AK dropped, the S4 notes that remain. Shaped by question 3.
Then the owner's drive on a dert sheet, and the five-dimension learning at finalize.

Two lanes can run at once (AGENTS.local.md allows three agents, and S5a and S5c hold the others): after PR 1, PRs 2 to 5 in any order, two at a time.

## Alternatives considered
- **Gates on the shipped course**: a designer's edit to a kerb's height would fail a physics gate; the features are copied by dimension and the surfaces read from their one source.
- **Bounds as today's figures with a margin**: they pass or fail for the wrong reason once S5a retunes, and cannot tell physics from the solver.
- **Carrying the Goose design's figures**: measured on another friction mixing; the derivations carry, the numbers do not.
- **Fixing R9 inside S5b**: continuous collision on wheels, a finer step and cast wheels are candidate remedies with unmeasured costs, and continuous collision is what keeps W11's walls from tunnelling; the choice is a superseding decision's.
- **The gear from road speed in the air**: a second selector beside S5a's gearbox.
- **The hold inside the drivetrain**: the drivetrain is pure over the controls and the wheels' spins; contact is the car's to read, and the drivetrain takes the held gear as an input.
- **Physical self-righting**: nothing in the milestone asks for it, and the reset recovers the car (question 5).
- **Low range in S5b**, as the Goose design took it: question 1.
- **One slice of thirteen steps**, as the Goose plan: past the 6 to 9 PRs a slice ships in; question 1 says how it is split.

## Risks & open questions
- **S5a's merge moves R1, R5, R6.1, R6.2 and the coasting controls**; the bounds are functions of the rig over stated intervals, and those gates are written after S5a.
- **S5a reworks the gearbox in parallel** while PR 5 changes it; the hold's surface is kept small, S5a's lead reviews it, and the second to merge rebases. If S5a's gearbox gains a shift state, R8 freezes it too and S5a's PR extends the test.
- **The joint may not fail at the envelope on this line**: the friction and the drivetrain differ from the Goose car's. PR 1 measures before it asserts; if w2 does not fail, what R9 pins is the departure question 4 puts to the owner separately.
- **R9 asserts a failure**: a Box3D bump that cures it turns the suite red on purpose.
- **Unexplained findings** (the rail's early trip, how the 0.19 m hang at 4.2 m/s settles, the walls' separation) are recorded, never asserted as a bound; the hang's outcome is bounded by R2.3 as question 4 rules.
- **Chaotic outcomes** (launch height, J2 at 33.3 m/s) are never asserted; the robust quantities are.
- **Suite time**: the Goose plan's budgets added about 47 s to a 38.8 s suite; sources-tests needs the pinned cache in CI, and each PR states its cost.
- **The S4 notes may move this design**, or ask for a mechanism; they land as "The owner's notes" says.

## Owner questions
Each with the options, a recommendation first and its reason, and the PRs it shapes. Four carry rulings the Goose owner gave after the authority's commit, so they are this line's questions (D-UJCKJY3HR4YHVRY7, D-5JO7DWGY6YPT64RZ); pomar has no S5b, so there is no pomar ruling beside them.

### 1. Low range, and the slice's size (shapes the whole plan)
The authority gives the transfer case's ranges to S5a ("the transfer case's ranges are decided", S5a at d4e4fb3); the Goose S5b's later design took low range into S5b, with a sixth criterion, a range command, a crawl rule and four gates, in a plan of thirteen steps.
- **(a) Low range stays with S5a; S5b is eight PRs, recommended.** Why: the authority puts it there, S5a owns the drivetrain, and the slice then ships in eight PRs. What it does not rest on is the Goose probe's finding that on dirt both ranges are grip-limited: that was under Goose's mixing (8.34 kN of level dirt grip against 10.83 kN at the wheels), and on this line the review's working from the rig gives the reverse, first gear giving about 7.58 kN at the wheels against about 10.75 kN of level dirt grip, so high range is torque-limited on dirt and low range may climb grades it cannot. Whether it does is a C3 measurement, made by PR 6 on S5a's car (R1.8): the steepest dirt grade climbed from rest at full throttle in the highest range S5a ships, against the Coulomb limit tan θ = μ (0.650). If that grade falls short of 0.9 μ, the gap is low range's to close, and it goes back to the owner and S5a with the run as a finding, not into a weaker slope gate; if S5a makes low range, S5b's slopes gate it in PR 6.
- **(b) Low range in S5b, as the Goose design.** Two more PRs (the range command through `loop::carry`, the crawl rule, the overlay's line, R10's four gates on grip ground), ten in all, past the size a slice ships in, so the air half (PRs 3, 4, 5 and 7) would split into a slice of its own.
- **(c) Split S5b in two now**, rough ground (PRs 1, 2, 6) and air (3, 4, 5, 7, 8), low range in neither.

### 2. Holding the car on a hill (shapes PR 6; the mechanism is S5a's)
Today the brake pedal drives backwards below 1 m/s (D-FPHPJDPBSYO2GXX2), so at a standstill on a hill only the rear handbrake holds. The Goose owner ruled, after the authority, that the pedal holds at a standstill and reverse needs it released and pressed again (with manual gearing later, a key selects reverse).
- **(a) The Goose owner's: the pedal holds at a standstill, reverse on release and a second press, recommended.** Why: a car that backs down the hill it was held on is the surprise a driver meets first on the grades; the same owner ruled it on the other line, and the lines then drive alike. It changes D-FPHPJDPBSYO2GXX2 and `controls::from_command`, S5a's files, so S5a makes it; R1.3 gates the pedal's hold beside the handbrake's.
- **(b) Keep it: the pedal reverses at a standstill and the handbrake is the hill hold.** R1.3 gates the handbrake alone.
- **(c) A hill hold that keeps the brakes on until the throttle.**

### 3. Which landing J1 from rest is for (shapes PR 8)
The car reaches J1's lip at about 107 km/h against the note's 85, and S5a's gearing will change that. The Goose owner chose the down ramp.
- **(a) Landing on the down ramp past the table, recommended.** Why: it is the landing a table-top is built for, the softest of the three, and the Goose owner's.
- **(b) Clearing the whole table and ramp.**
- **(c) Landing on the table.**

### 4. Washboard w2 and the fast kerbs (shapes PRs 1 and 2)
On the Goose car, w2 at its authored 80 km/h threw a hub 4.7 cm off its joint's line (3.7 at 60 km/h), past the 3 cm S5b holds, and 0.3 cm with continuous collision off; kerbs struck faster than the course authors (a 0.10 m kerb at 120 km/h, a 0.19 m at 100) threw it 6 to 11 cm and could launch and roll the car. The Goose owner accepted w2 for S5b, a later slice to fix it, and had the fast kerbs recorded, not required and not pinned by a test yet.
- **(a) The Goose owner's, recommended.** w2's failure at its authored speed stands as this slice's exception and R9 pins it; the fast kerbs are measured and recorded. Why: a fix is a superseding decision with unmeasured costs (continuous collision is what holds W11's walls), and the same owner ruled it so.
- **If w2 does not fail on this line: a departure from the Goose owner's ruling, needing the owner's approval apart from (a).** The criterion needs one failure in a test, and the Goose owner said not to pin the fast kerbs yet. This line's proposal is that R9 then pins the fastest kerb strike that fails (the Goose car's were a 0.10 m kerb at 33.3 m/s and a 0.19 m at 27.8), beyond the envelope and so not a gate on driving; the alternatives are a search past the envelope for another failure (a steeper washboard, a faster w2) or criterion 4 left unmet and put to the owner. PR 1 measures first, so the owner answers this only if w2 holds; taking (a) alone does not approve it.
- **(b) S5b fixes w2 before it closes.** A decision superseding D-NX224MMW3L42D7YP or the step, with its own measurement, beyond these eight PRs.
- **(c) As (a), and the fast kerbs pinned in R9 as well**, as the Goose design had them before its owner's answer.

The slow 0.19 m kerb is the second exception the Goose line wrote into its criterion 1 ("a 0.19 m kerb at 15 km/h hangs the rear axle and is recorded"); its owner did not rule on it. It is part of this question, and (a) to (c) take it as (a) has it unless the owner picks (d):
- under (a), (b) and (c), recommended: R2.3 gates its bounded outcome (finite, struck, the front axle over, no tunnelling, no launch, thrown back at most 0.3 of the approach) and records the hang. Why: it is inside the envelope, so it must be gated, but the outcome W11.3 bounds (rolled back and still within a second) is not what a car with its front axle over and its rear hung does;
- **(d) no exception for it**: R2.3 held to R2.2's walls' bounds whole, and a failure goes to the owner as a gate failure.

### 5. The recovery from overturned (shapes PR 4)
The criterion asks for "reset or self-righting, as decided". The Goose design chose the reset; S4's reset puts the car at its start at rest with the course put back (D-YSJDWFH3TAOY6YOA, S4's rulings).
- **(a) The reset is the recovery, recommended.** R7 gates it from the roof. Why: it exists, the owner already drives with it, and nothing in the milestone asks for a car that rights itself.
- **(b) A recovery in place**: a key that stands the car upright where it is, at rest, beside the reset to the start; a new command and its gate.
- **(c) Physical self-righting**, a torque that rolls an overturned car back; a mechanism no line has.

### 6. When the gear hold lands (shapes PR 5)
The Goose design held the gear through S5a's gearbox interface, after S5a merged. Here the gearbox is S4's, stateless; the milestone has S5a's lead review the hold.
- **(a) Now, on today's gearbox, recommended.** PR 5 holds `Car.gear` behind the contact predicate; S5a's gearbox carries the hold, and the PR that adds a shift state or a range extends R8 to freeze it. Why: B-DTCOKS3Q6YYFOX7M is the most visible fault in the air, the jumps can be gated before S5a, and the owner's drive notes after S4 will meet it otherwise.
- **(b) After S5a merges, on S5a's gearbox**, as the Goose order: PR 5 and the jumps wait with PRs 6 to 8.

### Already settled, no question
- **The rate of a new gate**: the game's step (D-2DG5BJ2GEKOAFV5T's consequence, D-WLIIH7NBQGAYV46D); 60 Hz figures are measurements.
- **Grip**: the tyre's 0.775 times the surface's factor (D-G56RCNKVLOCELJNC), no contact filters or pre-solve callbacks (D-PV3AU6XJN4FGTJT5).
- **What a reset clears**: the car at its start at rest, the gear first, the poses' history, the course put back (S4's PR 3 and its rulings).
- **The axle beams** (B-6HQ4DFTH67RYX6NT): deferred by the milestone PLAN unless R10 fails through the independent corners, then a scope change to the owner.
- **The W gates**: unchanged by anything here (milestone PLAN, "What parity fixes").

## Crosswalk from the Goose S5b's criteria
The Goose S5b's five criteria at d4e4fb3, each against the STATE.md criteria that carry it, numbered in their order there. Criteria 7 to 9 add what the C3 line needs besides: W kept green, the owner's drive the milestone's Verification asks of each wave C slice, and the review and the five-dimension learning (D-UJCKJY3HR4YHVRY7).

| Goose S5b criterion (d4e4fb3) | carried by |
|---|---|
| 1. Slopes, bumps and kerbs have gates on the 4x4 at the game's step: it climbs, holds and descends within stated bounds, and kerbs strike without tunnelling or launch | 1 (R1 to R3, and R10's crossed ground, which the course added and no Goose gate ran) |
| 2. Jumps and landings, level, tilted and on three wheels or one side, stay within sink, finiteness and settle bounds | 2 (R4, R5) |
| 3. Rollover happens where physics says it should, and a recovery (reset or self-righting, as decided) is gated | 3 (R6, R7; question 5) |
| 4. A wheel-joint failure mode is reproduced in a test, with its conditions recorded, before any superseding decision plans cast-based wheels | 4 (R9; question 4) |
| 5. The gearbox holds its gear while the driven wheels are off the ground (B-DTCOKS3Q6YYFOX7M) and J1's lip speed is reconciled (B-FT6UP4XCLR5DH2AK) | 5 (R8; question 6), 6 (J1; question 3) |
| The Goose branch's later sixth, low range at a crawl (c575a8c, past the authority) | none unless question 1 (b) |

The Goose branch's later revision of criterion 1 (w2 failing at its authored speed and the 0.19 m hang at 15 km/h as exceptions) is carried as question 4 and R2.3, not written into criterion 1 before the owner rules.
