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
---

# slice/rough-ground-and-air

## Purpose
Prove the 4x4 on rough ground and in the air: slopes, bumps and kerbs, jumps and landings, rollover and recovery; reproduce a wheel-joint failure in a test.

## Scope
In: gates R1 to R9 in DESIGN.md (slopes, kerbs, bumps, posed landings, jumps, rollover, reset from overturned, the gearbox's hold in the air, the wheel-joint finding); the gear hold in car::apply; J1's start or note per the owner, after S5a.
Out: car tuning (S5a); props and a second car (S5c); cast-based wheels or a finer step (a later superseding decision); physical self-righting; hanging the wheels on axle beams (B-6HQ4DFTH67RYX6NT stays in the backlog).

## Context & constraints
S4's 4x4 drives at 240 Hz × 8 on Box3D wheel joints with sphere tyres, and W gates its parts on level ground. Gates run in test-owned worlds that copy the course's features, because content/ is the designers'. S5a retunes the tyre and drivetrain in parallel and touches car.goose, so S5b merges after it and measures its tuning-dependent gates again.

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
Design done; waiting on the owner's answers to DESIGN.md's "For the owner" questions, and on S5a merging, before the build. The build starts at PLAN step 1, and steps 1 to 8 do not need S5a.

## Evidence
Measured with a throwaway probe at 240 Hz × 8 on the 4x4, since removed. Scratch outputs are in /scratch/agent2/darg/U-UDMA444MQHUP43DM/ (probe1.txt, probe2.txt).
- Baseline: the suite passes on 17ab93a in 38.8 s.
- Slopes, dirt (μ 0.504):
  - Climbs from rest up to 0.45 grade (0.89 μ), and slides back at 0.5 and over.
  - The handbrake holds to between 0.25 and 0.30 nose up (theory 0.286), and between 0.20 and 0.25 nose down (theory 0.221).
  - Pedal stop from 8 m/s down 0.3 takes 17.0 m (theory 16.45).
  - Cross slope 0.3 holds its line (3°, 2.5 m over 96 m); 0.5 turns 31° downhill.
- Kerbs, coasting:
  - 0.05 and 0.10 are crossed at every speed to 33.3 m/s.
  - 0.19 is crossed to 22.2 m/s, and launched and rolled at 27.8 and 33.3.
  - 0.30 to 0.50 act as walls. The tyre is never more than 0.065 m into a kerb.
- Bumps: humps to 0.15 at 25 m/s and washboard w1 at 22.2 m/s keep lean ≤ 5.3° and hub separation ≤ 0.024. Washboard w2 at 30 m/s has separation 0.096.
- Posed drops: 0.5, 2.0, 4.0 and 6.6 m in ten poses, all finite. Wheel-first poses sink ≤ 0.028, separation ≤ 0.028, and end upright within 0.04°.
- Jumps:
  - Airtime runs 1.04 to 1.07 × projectile theory.
  - In the air the gear goes up to 5th, and the wheels land at 72.9 m/s rim speed.
  - J2 at full throttle: sink 0.046, axle 17.8° off line.
  - From s5b_jump_j1_standing the lip speed is 29.7 m/s (107 km/h), in 3rd.
- Rollover:
  - Full-lock circle on grip ground lifts the inner wheels at 1.03 g (0.90 × SSF). Asphalt and dirt slide at 0.65 g and 0.53 g.
  - Ice trip into a 0.15 kerb rolls between 9.0 and 9.5 m/s (CSV 9.46).
  - Ice trip into the 0.27 rail tips between 10 and 11 m/s (CSV 13.74).
  - car::place from the roof leaves the car upright and still.
- Joint failure against the step: DESIGN.md's R9 table (hub 0.110 m off line at 240 Hz against 0.006 at 480 Hz; launch 1.89 m against 0.42 m).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: The automatic gearbox holds its gear while no driven wheel is grounded, and picks it from the wheels' spin otherwise (refines D-FPHPJDPBSYO2GXX2).
- [ ] decision: Recovering an overturned 4x4 is the reset; there is no physical self-righting (pending the owner's answer).
- [ ] learning: At 1/240 s a sphere wheel that strikes a kerb's edge at ≥ 28 m/s is thrown 8–11 cm off its joint's line, and on a 0.19 m kerb the car is launched 1.9 m and rolled; sub-steps do not help (240 × 32 = 240 × 8), a 1/480 s step converges.
- [ ] learning: An overspun wheel landing (rim 72.9 m/s on a 23 m/s road) tilts its axis 9–18° off the axle at every step rate down to 1/960 s: the wheel joint's angular hold gives under gyroscopic load.
- [ ] learning: The handbrake's hold and a tripped rollover on a kerb match rigid-body theory read off the rig (rear-axle friction with load transfer; critical sliding velocity within 3 %), while the 1 m wide rail tips at 0.77 of it.
- [ ] backlog: A "right in place" recovery command, if the owner wants more than the reset.
- [ ] backlog: Explain why the rollover course's rail tips the 4x4 at 0.77 of the critical sliding velocity when a kerb matches it.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 designed: measured slopes, kerbs, bumps, posed drops, jumps, rollover and the joint against the step; wrote DESIGN.md and PLAN.md
