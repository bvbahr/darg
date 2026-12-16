---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
awaiting: owner
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - 'Slopes, bumps and kerbs on the proving ground have gates on the 4x4 at the game''s step: it climbs, holds and descends within stated bounds, and at the authored speeds kerbs strike without tunnelling or launch. Two exceptions: washboard w2 fails at its authored speed and R9 pins it; a 0.19 m kerb at 15 km/h hangs the rear axle and is recorded'
  - Jumps and landings, level, tilted and on three wheels or one side, stay within sink, finiteness and settle bounds
  - Rollover happens where physics says it should, and a recovery (reset or self-righting, as decided) is gated
  - A wheel-joint failure mode is reproduced in a test, with its conditions recorded, before any superseding decision plans cast-based wheels
  - The automatic gearbox holds its gear while the driven wheels are off the ground (B-DTCOKS3Q6YYFOX7M) and J1's lip speed is reconciled (B-FT6UP4XCLR5DH2AK)
  - The transfer case's low range can be selected at a crawl, climbs a high-grip grade that high range's torque cannot, and holds a descent that high range runs away on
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
Awaiting the owner's answers to DESIGN.md's "For the owner" questions:
1. the hill hold;
2. J1's landing;
3. w2's acceptance.

The design is approved. Implementation waits for these answers and for S5a's merge. Then:
- PLAN steps 1 to 5 (helpers, R9, kerbs and bumps, landings, trips) need no S5a code.
- Steps 6 to 13 follow S5a's merge.

## Evidence
Measured with throwaway probes at 240 Hz × 8 on the 4x4, since removed. Scratch outputs are in /scratch/agent2/darg/U-UDMA444MQHUP43DM/ (probe1.txt, probe2.txt; probe3.txt to probe5.txt for the review rounds).
- Baseline: the suite passes on 17ab93a in 38.8 s.
- Slopes, dirt (μ 0.504):
  - Climbs from rest up to 0.45 grade (0.89 μ), and slides back at 0.5 and over. Mean acceleration over 0–2 s at 0.2, 0.3 and 0.4 is 2.54, 1.61 and 0.72 m/s². The lower bound from the curve's least torque and per-wheel friction is 2.29, 1.26 and 0.29.
  - The handbrake holds to between 0.25 and 0.30 nose up (theory 0.286), and between 0.20 and 0.25 nose down (theory 0.221).
  - Pedal stop from 8 m/s down 0.3 takes 17.0 m. The axle-limited model gives 17.09 m: front torque-limited, rear grip-limited, rolling drag, effective mass.
- Low range, emulated by gearing the final drive down by 2.7213:
  - On dirt both ranges stop at 0.5.
  - On ground friction 10 at grade 1.0, high range slides back 15.6 m in 4 s.
  - Low range at full throttle climbs 27.8 m, lifts its front axle, and misses the full-torque lower bound (3.95 against 5.0 m/s²).
  - Low range at throttle 0.65 reaches 1.27, 0.91 and 0.60 m/s² on grades 0.9, 1.0 and 1.1, but a front wheel still lifts to 0 N, so no acceleration bound holds. At 0.5 it stalls on all three. R10.2 therefore asks for progress (≥ 5.1 m in 4 s at full throttle) rather than an acceleration bound.
  - Cross slope 0.3 holds its line (3°, 2.5 m over 96 m); 0.5 turns 31° downhill.
- Kerbs, coasting:
  - At the authored 4.2 and 11.1 m/s, 0.05 and 0.10 are crossed, and 0.19 at 11.1 m/s, keeping 0.62–0.95 of the flat control's speed. 0.19 at 4.2 m/s is not crossed (below). Rise ≤ 0.28 m, tyre ≤ 0.012 m into the kerb, hub separation ≤ 0.010.
  - 0.19 at 4.2 m/s: the front climbs and the rear does not. The car comes back at 0.22 of its approach, rolls back 1.04 m and is still moving at 0.72 m/s at 6 s.
  - 0.30 to 0.50 act as walls: rebound ≤ 0.077 of approach, rolled back ≤ 2.72 m, tyre ≤ 0.031. The tyre touches first on 0.30 and 0.375; only the chassis touches 0.50. Separation reaches 0.044 (0.375 at 11.1 m/s).
  - Faster: 0.19 at 27.8 and 33.3 m/s launches and rolls the car.
- Bumps: humps to 0.15 at 25 m/s and washboard w1 at 22.2 m/s keep lean ≤ 5.3° and separation ≤ 0.024.
- Washboard w2:
  - separation 0.044–0.047 across four phases at its authored 22.2 m/s, 0.037 at 16.7 m/s and 0.0025 at 14 m/s;
  - 0.003 with continuous collision off;
  - 10 of 12 humps struck, the rear past the last.
- Posed drops: 0.5, 2.0, 4.0 and 6.6 m in ten poses, all finite.
  - Wheel-first poses sink ≤ 0.027 and separation ≤ 0.028, end upright within 0.04°, and grow their lean by ≤ 2.5°.
  - A genuine three-wheel landing (2.0 m onto a 0.10 m platform under three wheels) touches three at 0.642 s and the fourth 16 ms later.
- Jumps:
  - On the authored and J1 runs the whole car's centre of mass flies within 5 mm of the parabola from its take-off state, and the airtime matches the ballistic time to the measured touchdown height within 0.002 s. J2 at 33.3 m/s struck the ramp on the way up and missed by 0.85 s.
  - In the air the gear goes up to 5th, and the wheels land at 72.9 m/s rim speed.
  - J2 at full throttle: sink 0.046, axle 17.8° off line. With the gear held (emulated): no shift, rim 30.7 m/s, sink 0.023, axle 8.9°.
  - From s5b_jump_j1_standing the lip speed is 29.7 m/s (107 km/h); the gear ends in 2nd.
- Rollover:
  - Full-lock circle on grip ground, sustained lift (both inner wheels off ≥ 0.25 s): 1.033 g turning left and 1.097 g right. The compliant per-side prediction is 1.037 and 1.103; the rigid per-side stability factor is 1.111 and 1.182.
  - Asphalt and dirt peak at 0.65 g and 0.49 g, with 16° sideslip, and never lift.
  - Ice trip into a 0.15 kerb, by impact speed:
    - right side, CSV 9.19: last upright at 9.110, first over at 9.160, a transition 0.3–0.9 % under;
    - left side, CSV 9.75: last upright at 9.564, first over at 9.614, 1.4–1.9 % under.
    - At 8.91 the car passed its 64.0° balance angle (65.5°) and came back.
  - Ice trip into the 0.27 rail (CSV 13.36): upright at 9.92, on its side at 10.43.
  - car::place from the roof leaves the car upright and still.
- Joint failure (DESIGN.md's R9 table):
  - On the 0.10 kerb at 33.3 m/s and the 0.19 at 27.8 m/s, at the game's settings, the hub is 0.058–0.115 m off line across four approach phases.
  - With continuous collision off at 240 Hz it is 0.010–0.0205, and at 480 Hz 0.006–0.014.
  - On the 0.10 kerb the onset is between 19.5 and 21 m/s. 32 sub-steps did not cure the peak errors.
  - The walls are a separate case: 0.375 at 11.1 m/s reaches 0.044; 0.30 at 22.2 m/s reaches 0.082 with continuous collision on, 0.045 off and 0.036 at 480 Hz.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: While no driven wheel touches, the car inhibits S5a's gearbox, holding the gear, the shift state with its countdown, and the range. The air is a reason of its own, OR'd with S5a's flag; the first driven contact clears only the air's reason. Refines D-FPHPJDPBSYO2GXX2.
- [ ] decision: The frame loop carries a command edge (reset, range) until a sim step consumes it, then clears it for the frame's later steps, so one press is one request whatever the frame's step count.
- [ ] decision: Low range is chosen by hand through a request-edge command. It is taken only at a crawl, below the speed where low range's 1st would turn the engine under idle by both wheel and road speed, and not during a shift or in the air. A refused request is dropped and shown.
- [ ] decision: Recovering an overturned 4x4 is the reset; there is no physical self-righting.
- [ ] learning: At the game's 240 Hz × 8 with continuous collision on, the hub is thrown off its joint's line:
  - 6–11 cm on a 0.10 m kerb struck at 33.3 m/s, from about 20 m/s up;
  - 6–8 cm on a 0.19 m kerb at 27.8 m/s;
  - 3.7–4.7 cm on washboard w2 from 16.7 m/s.

  With continuous collision off, the kerbs stay at 2.05 cm or under and w2 at 0.3 cm. At 480 Hz, measured for the kerbs only, they stay at 1.4 cm or under.

  Walls are different: the 0.30 m wall at 22.2 m/s reaches 8.2 cm with continuous collision on, 4.5 off and 3.6 at 480 Hz.

  Sub-steps did not cure the kerbs' peaks. The cause is not established.
- [ ] learning: Tripped rollover on a kerb happens just under the rigid-body critical sliding velocity per side, taken at impact speed: 0.3–0.9 % under on one side and 1.4–1.9 % under on the other. Passing the balance angle does not prove a rollover on a sprung car.
- [ ] learning: The stability factor that lifts a sprung car's inner wheels is the per-side rigid one less the sprung mass's roll shift. On this car that is about 7 % lower.
- [ ] backlog: Explain why the rollover course's 0.27 m rail tips the 4x4 at 0.74–0.78 of its critical sliding velocity, when a 0.15 m kerb matches it.
- [ ] backlog: Washboard w2 at its authored 80 km/h throws the hub 4.7 cm off its joint's line, past the 3 cm S5b holds (R9). Fix or re-author it, per the owner's answer to question 3.
- [ ] learning: Low range adds no climbing on dirt, where grip limits both ranges. On high-grip ground the front axle lifts a wheel at every low-range throttle that climbs, so its climb is held to progress, not to a torque bound.

Note: a "right in place" recovery is not needed; the reset is the recovery.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 designed: measured slopes, kerbs, bumps, posed drops, jumps, rollover and the joint against the step; wrote DESIGN.md and PLAN.md
- 2026-12-16 revised after review: R9 controls (continuous collision, approach phase), per-side rollover bounds, real flight prediction, genuine three-wheel landing, the inhibit on S5a's gearbox, low range in scope; PLAN split around S5a's merge
- 2026-12-16 revised after the second review: R8 on S5a's inhibit contract with matched runs; R10's feasibility measured and its request semantics set; R2's hang and wall contact; w2 pinned in R9; R1's bounds valid for S5a's drive; trip brackets; executable mutations
- 2026-12-16 revised after the third review: R10.2's low range held to progress, R10.3's interval, R10.4 and the frame-loop edge carry; the air's inhibit kept apart from S5a's; R8.4's demand from the held state; mutations that kill their gates; learnings corrected
- 2026-12-16 design approved; awaiting the owner's three answers and S5a's merge
