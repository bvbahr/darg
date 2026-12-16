---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - 'Slopes, bumps and kerbs on the proving ground have gates on the 4x4 at the game''s step: it climbs, holds and descends within stated bounds, and kerbs strike without tunnelling or launch'
  - Jumps and landings, level, tilted and on three wheels or one side, stay within sink, finiteness and settle bounds
  - Rollover happens where physics says it should, and a recovery (reset or self-righting, as decided) is gated
  - A wheel-joint failure mode is reproduced in a test, with its conditions recorded, before any superseding decision plans cast-based wheels
  - The automatic gearbox holds its gear while the driven wheels are off the ground (B-DTCOKS3Q6YYFOX7M) and J1's lip speed is reconciled (B-FT6UP4XCLR5DH2AK)
  - The transfer case's low range can be selected at a crawl and lets the 4x4 climb and descend what high range cannot
---

# slice/rough-ground-and-air

## Purpose
Prove the 4x4 on rough ground and in the air: slopes, bumps and kerbs, jumps and landings, rollover and recovery; reproduce a wheel-joint failure in a test.

## Scope
In:
- gates R1 to R10 in DESIGN.md: slopes, kerbs, bumps, posed landings, jumps, rollover, the reset from overturned, the gearbox's in-air inhibit, the wheel-joint finding, low range;
- the in-air inhibit and the low-range selector, both on S5a's gearbox;
- the reset clearing gear, shift and range state;
- J1's start or note per the owner, after S5a.

Out:
- car tuning, and the gearbox mechanism and its state transitions (S5a);
- props and a second car (S5c);
- cast-based wheels or a finer step (a later superseding decision);
- physical self-righting;
- hanging the wheels on axle beams (B-6HQ4DFTH67RYX6NT stays in the backlog).

## Context & constraints
S4's 4x4 drives at 240 Hz × 8 on Box3D wheel joints with sphere tyres, and W gates its parts on level ground. Gates run in test-owned worlds that copy the course's features, because content/ is the designers'.

S5a retunes the tyre and drivetrain in parallel and owns the gearbox mechanism. S5b's gearbox work (the inhibit, low range and the reset's gear state) and every gate whose prediction needs S5a's drive terms are coded only after S5a merges. PLAN.md splits the steps accordingly.

### Origin
Promoted from backlog: B-EA6ZAZUCLD7INNAF Tilted and three-wheel landings, and rollover

### Why
The proving ground has hills, kerbs, jumps and rails that the 4x4 has never been held to, and nobody knows which of its limits are physics and which are the solver's. The milestone keeps the wheel joint only until a test shows it failing, so the failure has to be found and pinned before anyone decides on cast wheels.

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
For S5b. W's landings were all level, four wheels at once. Drop the 4x4 rolled and pitched, onto three wheels and onto one side, and roll it over, with the same sink and finiteness bounds.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Design revised after review, and up for review again. Once it is accepted:
- PLAN steps 1 to 5 (helpers, R9, kerbs and bumps, landings, trips) can be built now, without S5a.
- Steps 6 to 13 wait for S5a to merge.
- Questions 2 and 3 in "For the owner" must be answered before step 6.

## Evidence
Measured with throwaway probes at 240 Hz × 8 on the 4x4, since removed. Scratch outputs are in /scratch/agent2/darg/U-UDMA444MQHUP43DM/ (probe1.txt, probe2.txt; probe3.txt for the review round).
- Baseline: the suite passes on 17ab93a in 38.8 s.
- Slopes, dirt (μ 0.504):
  - Climbs from rest up to 0.45 grade (0.89 μ), and slides back at 0.5 and over. Mean acceleration over 0–2 s at 0.2, 0.3 and 0.4 is 2.54, 1.61 and 0.72 m/s². The lower bound from launch torque and per-wheel friction is 2.29, 1.26 and 0.29.
  - The handbrake holds to between 0.25 and 0.30 nose up (theory 0.286), and between 0.20 and 0.25 nose down (theory 0.221).
  - Pedal stop from 8 m/s down 0.3 takes 17.0 m (theory 16.45).
  - Cross slope 0.3 holds its line (3°, 2.5 m over 96 m); 0.5 turns 31° downhill.
- Kerbs, coasting:
  - At the authored 4.2 and 11.1 m/s, 0.05 to 0.19 are crossed, except 0.19 at 4.2, where the rear axle stays down. Rise ≤ 0.28 m, tyre ≤ 0.012 m into the kerb, hub separation ≤ 0.010.
  - 0.30 to 0.50 act as walls: separation up to 0.044, tyre ≤ 0.031.
  - Faster: 0.19 at 27.8 and 33.3 m/s launches and rolls the car.
- Bumps: humps to 0.15 at 25 m/s and washboard w1 at 22.2 m/s keep lean ≤ 5.3° and separation ≤ 0.024. Washboard w2 has separation 0.047 at its authored 22.2 m/s and 0.096 at 30.
- Posed drops: 0.5, 2.0, 4.0 and 6.6 m in ten poses, all finite.
  - Wheel-first poses sink ≤ 0.027 and separation ≤ 0.028, end upright within 0.04°, and grow their lean by ≤ 2.5°.
  - A genuine three-wheel landing (2.0 m onto a 0.10 m platform under three wheels) touches three at 0.642 s and the fourth 16 ms later.
- Jumps:
  - Airtime matches the ballistic time from the whole car's take-off state to within 0.002 s, and the flight to within 5 mm.
  - In the air the gear goes up to 5th, and the wheels land at 72.9 m/s rim speed.
  - J2 at full throttle: sink 0.046, axle 17.8° off line. With the gear held (emulated): no shift, rim 30.7 m/s, sink 0.023, axle 8.9°.
  - From s5b_jump_j1_standing the lip speed is 29.7 m/s (107 km/h); the gear ends in 2nd.
- Rollover:
  - Full-lock circle on grip ground, sustained lift (both inner wheels off ≥ 0.25 s): 1.033 g turning left and 1.097 g right. The compliant per-side prediction is 1.037 and 1.103; the rigid per-side stability factor is 1.111 and 1.182.
  - Asphalt and dirt peak at 0.65 g and 0.49 g, with 16° sideslip, and never lift.
  - Ice trip into a 0.15 kerb, by impact speed:
    - right side, CSV 9.19: upright at 8.91, over at 9.16;
    - left side, CSV 9.75: upright at 9.41, over at 9.66.
    - At 8.91 the car passed its balance angle (65.5° against 64.0°) and came back.
  - Ice trip into the 0.27 rail (CSV 13.36): upright at 9.92, on its side at 10.43.
  - car::place from the roof leaves the car upright and still.
- Joint failure (DESIGN.md's R9 table):
  - At the game's settings the hub is 0.058–0.115 m off line across four approach phases.
  - With continuous collision off at 240 Hz it is 0.010–0.020, and at 480 Hz 0.006–0.014.
  - Onset is between 19.5 and 21 m/s on a 0.10 kerb; 32 sub-steps do not change it.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: While no driven wheel touches, the gearbox starts no shift or range change. A shift already underway completes. Refines D-FPHPJDPBSYO2GXX2 on S5a's gearbox.
- [ ] decision: Low range is chosen by hand through a command, and taken only at a crawl, below the speed where low range's first gear would turn the engine under idle (skelly's rule).
- [ ] decision: Recovering an overturned 4x4 is the reset; there is no physical self-righting.
- [ ] learning: At the game's 240 Hz × 8 with continuous collision on, a sphere wheel striking a kerb's edge faster than about 20 m/s is thrown 6–11 cm off its joint's line. With continuous collision off, or at 480 Hz, it stays under 2 cm. Sub-steps do not change it. The cause is not established.
- [ ] learning: Tripped rollover on a kerb matches the rigid-body critical sliding velocity per side, taken at impact speed, within 3 %. Passing the balance angle does not prove a rollover on a sprung car.
- [ ] learning: The stability factor that lifts a sprung car's inner wheels is the per-side rigid one less the sprung mass's roll shift. On this car that is about 7 % lower.
- [ ] backlog: Explain why the rollover course's 0.27 m rail tips the 4x4 at 0.74–0.78 of its critical sliding velocity, when a 0.15 m kerb matches it.
- [ ] backlog: Washboard w2 at its authored 80 km/h breaks the wheel joint (R9). Fix or re-author it once the owner rules on the envelope.

Note: a "right in place" recovery is not needed; the reset is the recovery.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 designed: measured slopes, kerbs, bumps, posed drops, jumps, rollover and the joint against the step; wrote DESIGN.md and PLAN.md
- 2026-12-16 revised after review: R9 controls (continuous collision, approach phase), per-side rollover bounds, real flight prediction, genuine three-wheel landing, the inhibit on S5a's gearbox, low range in scope; PLAN split around S5a's merge
