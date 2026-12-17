---
phase: initialize
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-17
awaiting: owner
success_criteria:
  - 'Slopes, bumps and kerbs have gates on the 4x4 at the game''s step, in test-owned worlds that copy the proving ground''s features (DESIGN.md R1 to R3 and R10): it climbs, refuses, holds and descends the grades and crosses the side slopes within bounds worked from the rig; at the course''s authored speeds the kerbs, humps, washboard w1, rubble, causeway and ledges are struck and crossed, or met as walls, without tunnelling or launch; the exceptions are only those question 4 of DESIGN.md lets stand (washboard w2, and the slow 0.19 m kerb gated on its bounded outcome), each recorded with its run'
  - 'Jumps and landings stay within sink, finiteness and settle bounds (R4, R5; B-EA6ZAZUCLD7INNAF): posed drops level, pitched, rolled onto one side, onto one wheel and onto three (a platform under three wheels), on its side and on its roof, from 2.0 m and from 6.6 m, each wheel-first pose asserting its contact order; J1 and J2 from their shipped starts, J1 at two fixed lip speeds, and J1 at its reconciled lip speed, each run''s lip speed asserted, fly within 0.02 m of the parabola from their take-off state and land with a sink of at most 0.05 m'
  - 'Rollover happens where physics says it should (R6): on the course''s surfaces the car slides before it tips, on grip ground its inner wheels lift within 5 % of the compliant per-side prediction, and slid sideways into a kerb it stays upright when struck at 0.85 to 0.90 and goes over when struck at 1.10 to 1.15 of its per-side critical sliding velocity, each impact speed asserted inside its window; the recovery question 5 of DESIGN.md settles is gated from a car settled on its roof (R7)'
  - 'A wheel-joint failure is reproduced in a test at the game''s settings with its controls (continuous collision off, 480 Hz) and its conditions in the test''s header, and recorded as a learning, before any decision superseding D-NX224MMW3L42D7YP plans cast-based wheels (R9)'
  - 'The automatic gearbox holds its gear while no driven wheel is grounded, once one has been since the car was built or placed, and a matched run without the hold shifts in the air, so the hold is shown to prevent a real shift; a car built or placed and not yet grounded still takes reverse at once, and W2.4''s drivetrain tests pass unchanged (R8; B-DTCOKS3Q6YYFOX7M); the change is reviewed by S5a''s lead'
  - 'J1''s lip speed is reconciled (B-FT6UP4XCLR5DH2AK): measured on the shipped course from s5b_jump_j1_standing after S5a''s drive has merged, the start and its note are set so that the car lands where question 3 of DESIGN.md says'
  - 'W0 to W12 and W2.4 still pass on the 4x4 at their unchanged thresholds and rates after every pull request of this slice (milestone PLAN, "What parity fixes")'
  - 'The owner drives the grades, the rough ground, the jumps and the rollover rig with keyboard and gamepad and returns notes on a dert sheet that records the build and tuning identity'
  - 'Every pull request merges into c3 with the C3 CI job green after an independent review, and a learning records the slice''s evidence on the five dimensions, saying for each finding whether C3 or a library causes it (D-UJCKJY3HR4YHVRY7)'
---

# slice/rough-ground-and-air

## Purpose
Prove the 4x4 on rough ground and in the air on the C3 line, as the Goose line's S5b set out to: slopes, bumps and kerbs, jumps and landings, rollover and recovery, the gear held in the air and J1's lip speed reconciled, and a wheel-joint failure reproduced in a test.

## Scope
In:
- the gates R1 to R10 of DESIGN.md: slopes, kerbs, bumps, posed landings, jumps, rollover, the recovery from overturned, the gear held in the air, the wheel-joint finding, crossed ground;
- B-DTCOKS3Q6YYFOX7M (the gear held in the air), B-FT6UP4XCLR5DH2AK (J1's lip speed), and the Goose item B-EA6ZAZUCLD7INNAF (tilted and three-wheel landings, and rollover), read in the Goose S5b's Notes at d4e4fb3;
- the reproduced wheel-joint failure D-NX224MMW3L42D7YP asks for before any switch;
- the test helpers and theory these need, in src/scenario;
- J1's start and note in content/course/jumps.json, the only content this slice changes;
- the owner's drive of rough ground and air, and the S4 first-drive notes that touch it (DESIGN.md, "The owner's notes").

Out:
- the drivetrain, the tyre and the pedals' mechanism and tuning (S5a), the hill hold among them, which S5a makes as question 2 of DESIGN.md has it;
- low range, unless the owner takes question 1 (b); PR 6 measures whether high range climbs dirt to its grip (R1.8), and a shortfall goes back to the owner and S5a;
- props and the second vehicle and its reset (S5c);
- cast-based wheels, a finer step, or any fix of the joint failure R9 pins (a later decision superseding D-NX224MMW3L42D7YP);
- physical self-righting, unless the owner takes question 5 (c);
- the wheels on the axle beams (B-6HQ4DFTH67RYX6NT), which stays backlog unless R10's crossed ground fails through the independent corners and the owner widens the scope;
- contact filters and pre-solve callbacks (D-PV3AU6XJN4FGTJT5).

## Context & constraints
- The authority is the Goose slice U-UDMA444MQHUP43DM at d4e4fb3, whose five criteria are the whole of it there (`git show d4e4fb3:.work/slice/U-UDMA444MQHUP43DM-rough-ground-and-air/STATE.md`). Its design was written after that commit, on the Goose branch slice/rough-ground-and-air (c575a8c for the reviewed design, afe1778 for the owner's answers on sheet s5-decisions); it is an input here, measured on the Goose car under Goose's friction mixing, never a constraint. Pomar has no S5b.
- Parity fixes the gates: no ruling here changes a W gate's threshold or rate, and a recomputed figure is a prediction (milestone PLAN, "What parity fixes"). A new S5b gate names its rate and holds at the game's step (D-2DG5BJ2GEKOAFV5T's consequence).
- The tyre's grip is 0.775 times the surface's factor (D-G56RCNKVLOCELJNC): dirt is 0.650 here against Goose's 0.504, ice 0.120 against 0.093, so every Goose figure that reads friction (the climb limit, the handbrake's hold, the critical sliding velocities) is worked again from the rig, not carried.
- Builds on S4 (every PR merged; its first drive pending on sheet c3-s4-first-drive): the rig, the car, the stateless gearbox (`drivetrain::best_gear`), the reset as a command carried to one step (`loop::carry`), the scenario harness in src/scenario and the W tests in src/sources_tests.
- Wave C runs S5a, S5b and S5c in parallel. S5a owns the drivetrain and tyre tuning and the gearbox; S5b's gear hold is a change S5a's lead reviews; S5c owns the second vehicle and its reset. The gates whose predictions need S5a's drive terms are written after S5a merges (PLAN.md).
- Each divergence between the lines goes to the owner (D-5JO7DWGY6YPT64RZ); a ruling the Goose owner gave after d4e4fb3 is a change to the Goose acceptance and so a question for this line (D-UJCKJY3HR4YHVRY7), put in DESIGN.md's Owner questions.
- No cornerstone decisions before the milestone closes (B-5CH27PXD6MLYRGBK).

## Next
Awaiting the owner's answers to DESIGN.md's six questions: 1. low range and the slice's size; 2. the hill hold; 3. J1's landing; 4. washboard w2 and the fast kerbs; 5. the recovery; 6. when the gear hold lands. The design passed its independent review (Astra round 6, ready); the questions are on the sheet c3-s5b-design/c3-s5b-design.ask.json on the darg dert shelf. The unit moves to execute once every question is answered.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] process: the Goose authority at d4e4fb3 holds only five criteria and a template; its design, its owner's answers and a sixth criterion (low range) came after, on a branch the milestone's Sources do not name; a slice adapted from a retired unit should be briefed with where its later design lives, or the authority's commit chosen after it
- [ ] backlog: the course's rubble, causeway and ledges carry starts for S5b and were in no Goose gate; R10 runs them, and what it finds may want a course or criterion change
- [ ] backlog: B-EA6ZAZUCLD7INNAF is a Goose item promoted into the Goose S5b and has no copy on this line; R4 carries its note here, and nothing on this line needs closing for it
- [ ] process: the Goose design's "Today" figures were measured under Goose's old friction mixing (dirt 0.504) and differ from this line's (0.650), so a C3 slice adapted from a Goose design reads its bounds' derivations and never its figures
- [ ] process: a reviewer without git could not read the Goose branch's commits the design leans on; a design adapted from another line's unmerged branch should come with that branch's documents exported for its reviewer

## Log
- 2026-12-17 initialized
- 2026-12-17 design, plan and six owner questions drafted from the Goose S5b (U-UDMA444MQHUP43DM at d4e4fb3, its design at c575a8c and its owner's answers at afe1778) and the C3 line as of c3 281166a
- 2026-12-17 revised on review round 1: the gear hold armed only once grounded since placement (W2.4's reverse from a fresh car), the side slope measured per axle on a longer face, the tipping factor as a / g, two-sided impact windows, the rail's exposed 0.25 m, crossed ground's contact, launch and tunnelling bounds and its failure rule, the jumps from their shipped starts and the reconciled lip speed, low range's claim made conditional on a C3 climb measurement (R1.8), and the slow 0.19 m kerb put into question 4
- 2026-12-17 revised on review round 2: the fly-by starts frozen into the tests as snapshots and the shipped starts checked as a measurement, the gearbox's later shift and range state carried into R7 and R8 (R8.6, a timed shift's start in R8.3), tunnelling judged against the features' solid volume and by a swept cast, and pinning a fast kerb if w2 holds marked as a departure for the owner
- 2026-12-17 revised on review round 3: depth into a feature tested as S4's spawn check does, by drawn-in proxies on the bound overlap query with its 49.5 to 50 mm band, swept by interpolated poses spaced from speed, step and the thinnest feature, with no new binding; R8.1 and R8.2 run in both interruption modes once it is selectable
- 2026-12-17 revised on review round 4: depth worked in plain geometry instead (SAT between polytopes, the sphere's closed form, the half-space), interpolated poses counted from the endpoint translation and rotation angle at 0.01 m spacing, that tolerance stated in the gates, no Box3D query for depth
- 2026-12-17 revised on review round 5: SAT's per-axis depth is the separating translation, with a containment case; the between-sample bound rests on support distances, with the shortest rotation angle and at least one check a step; the 0.01 m tolerance stated beside every depth bound
- 2026-12-17 review round 6 (Astra): ready; the chassis bounds in R2.2 and R2.3 kept; its one low applied: skipping near-parallel edge axes described as a numerical tolerance
