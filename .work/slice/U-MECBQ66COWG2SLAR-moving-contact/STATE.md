---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - The 4x4 hits and pushes each prop class (cones, crates, blocks) with gated momentum exchange, finiteness and no tunnelling, at the game's step
  - A second 4x4 runs on scripted input through the same command boundary as the player's, and both are reset together
  - Car-to-car impacts (head-on, side, rear, glancing) are gated for finiteness, momentum, penetration and recovery
  - The player can drive among the props and the second car in the windowed build
---

# slice/moving-contact

## Purpose
Prove contact with moving things: the loose dynamic props under the 4x4, and a second 4x4 on scripted input to hit and be hit by.

## Scope
In: gates on the 4x4 meeting each prop class; several vehicles in sim, with one world reset; a rival on a looped script driven from the input side; car-to-car contact through a contact hull, with its gates; drawing, tinting and the overlay line for the rival; a yard override to drive it in.
Out: changes to car dynamics (S5a); rollover recovery (S5b); a rival with a blueprint of its own (B-XEEGLPHZWN2XK66L); per-vehicle reset and a camera on the rival; less side-impact rollover.

## Context & constraints
The props exist (D-YSJDWFH3TAOY6YOA). The simulation takes only commands (D-F3G7J4PTL2L7V7IN). Scripts count whole frames (D-ZAA42NSQAI672DDV). S5a is changing car internals, tuning and sim's controls in parallel, so car.goose stays untouched here and the code steps start after S5a has merged; S5b's range and gearbox state share the `Vehicle` seam. Box3D collides once per step and sweeps no bullet against another bullet, and the chassis has boxes 4 mm thin.

## Next
The design is revised after the fifth review (DESIGN.md, PLAN.md), and the upstream Box3D defect report at `/opt/coding/share/darg/upstream/box3d-cached-face-manifold.md` is approved and ready to file. The owner answers DESIGN's questions 1, 2 and 4 before implementation; question 3 follows the windowed drive. PLAN step 0, the face-only Box3D fix and its pin bump, can start at once; step 1 waits for S5a's merge and step 0.

## Evidence
- Design measurements at the game's step (240 Hz × 8 sub-steps) in the shipped configuration (filters, both chassis as bullets, the 40-vertex hull × 1.03, wheels meeting only the world, `sim::create`'s world), from throwaway scratch probes in `/scratch/agent2/darg/U-MECBQ66COWG2SLAR/`:
  - Hull: worst box corner outside 0.95 mm (24.9 mm unscaled); hull-vertex reach `max_v |v − com| = 2.770 m`; the chassis's mass, centre and inertia unchanged.
  - Box3D face-only two-guard patch (`convex_manifold.c:1893,1932`, no edge-pair changes), standalone C `b3CollideHulls` fixtures: A/B (`b3_faceAxisA`) and B/A (`b3_faceAxisB`) chamfered-slab repro both hit cache on stock with −2.0 mm vs fresh −123.7 mm, and invalidate on face-only to match fresh −123.7 mm; resting (100 steps) and sliding (100 steps) keep 99/99 cache hits with 0 losses/mismatches; clipped overhang (100 steps, deepest support vertex outside reference face) misses once on tilt transition to switch to `faceAxisB` and keeps 98/99 hits with 0 losses and 0 sep/normal mismatches (stock stayed stuck with 99/99 normal mismatches).
  - Props, 18 runs (`run30`, face-only patch, 43.90 s including 4 mutations + 24 fixtures): all engaged and finite. P2a (contacted-skin detector): 0 tunnels in all 18 runs; detector passed all **24** fixture cases (including +6/+1/−6 mm two-step tunnel, +6/−1 mm first-overlap past mid-plane, diagonal crossing, diagonal miss, shallow traverse + reversal, one-step and multi-step diagonal corner grazes, offset shallow traverse + reversal, and offset shallow entry with vertical through-crossing + reversal). P2b: no chassis corner inside a prop with the bullet; without it, 10 of 18 runs failed. P3 (strongest-impulse manifold, max point closing speed) within (1 + e) × closing + 3 m/s; worst 1.015 of (1 + e) × closing alone. Rise ≤ 0.483 m. P5 worst 0.681 of its bound, μ 0.6975, fixture counts 0. Every prop moved ahead, at least 14.66 m. Energy never rose.
  - Car pairs, 19 scenarios (`run30`, face-only patch, full 2,160-step windows for C1/C4/C5-peak/C8 including steps before first contact, uninterrupted C4 manifold pulses across step 1,440, 1,440-step coasting for C2/C3): all engaged, finite and separated, with 0 hull–world manifolds. C4 (pre-step / preceding-step velocity sampling, hull-vertex reach 2.770 m, **exhaustive zero-dedup `f64` local-frame full-SAT MTD** directly with local-AABB `f64` reject and no `f32` GJK precheck — taking 6.63 s total across all 19 shipped scenarios on top of 60.64 s sim; also cross-checked in `f64` against deduplicated SAT on all 12,025 local-AABB candidates including 4,135 zeros with 0 zero-mismatches, `≤ 1.33e-12 mm` max diff and identical pulse boundaries/margins): **0 of 19** fail either manifold C4 (smallest margin **2.57 mm**, side 7 left) or exact geometric MTD C4 (smallest margin **3.60 mm**, side 7 left; unshipped `hull friction 0` variant also passes both, margins 0.23 / 0.37 mm). Same-pose diagnostics (aligned at pre-step pose `T(i)`, separating missing-contact vs shallow-contact hidden steps and restricting `arrival_lag_steps` to true arrivals): 0 missing-contact and 0 shallow-contact steps in 18 of 19 shipped scenarios (9 consecutive missing-contact steps, 0 shallow-contact, peaking at 6.06 mm in side 7 left); `arrival_lag_steps` ≤ 1 everywhere. Stock Box3D (`run30`, exhaustive `f64` SAT directly) fails manifold C4 in **5** scenarios and exact geometric MTD C4 in **6** (front axle 71.94 vs 38.31 mm MTD / 71.94 vs 36.60 mm manifold, 13 consecutive hidden steps: 7 missing-contact peaking at 67.56 mm at step 358, 6 shallow-contact peaking at 44.69 mm at step 353; side 8 right confirmed directly by exhaustive `f64` SAT at step 778: 8.462 vs 8.439 mm, 0.0236 mm excess). C2 worst 0.945 of its bound. Energy always fell. Hub peak ≤ 18.03 mm across all 2,160 steps, settled ≤ 1.49 mm; with wheels meeting hulls, 41.5 mm. Rollover: centred side hits stay upright at 5–6 m/s (both sides) and 7 m/s (right), roll onto side (93.7°) at 7 m/s (left) and 8–10 m/s (both sides), onto roof (179.3°) at 15 m/s; 10 m/s front axle rolls onto side (93.6°). With tyre friction 0.4, 10 m/s centred stays upright (peak lean 21.52°, settled 0.028°).
  - Without the hull, filters and bullet, rear 30 into 5 locked the cars together.
  - Cost, rival apply + step, three runs each (`run26-timing.txt`, host load 2.6 to 3.7 on 16 cores): whole-run worst 1 s mean ≤ 3.01 ms, p99 ≤ 3.24 ms, 0 four-step simulation-budget overruns over 16.67 ms (face-only `run28`: worst 1 s mean ≤ 2.64 ms, 0 overruns). Under load 12 to 19, up to 6 simulation-budget overruns.
  - Rival loop (`run15-rest.txt`, earlier stock-Box3D run, timed around `sim::step` only) measured against loop 2 over 60 loops: move within 1.03 mm, turn within 0.024°, path within 1.13 mm; inside x −204.1 to −189.7, z −25.1 to −10.7; nearest prop 28.67 m; finite every step. Paved crossing (`run15-rest.txt`): 29.486 m/s identical with and without contact setup, 0 hull–world contacts.

## Harvest
- [ ] decision: Vehicles meet each other only through a massless convex contact hull of the chassis boxes, grown to enclose them. The detail boxes meet only the world, every course shape carries the WORLD category explicitly, and sim sets the categories, so car.goose stays as it is.
- [ ] decision: The chassis is a Box3D bullet, so it stops at a prop instead of advancing a step into it.
- [ ] decision: A vehicle's wheels meet only the world; two vehicles meet hull against hull only, so a wheel never catches on another car.
- [ ] decision: Sim holds a fixed-capacity list of vehicles, player first, stepped with one command each. The reverse latch is on the vehicle; the gearbox and range stay in each car. A reset is the whole world's.
- [ ] decision: Box3D's cached hull manifold is fixed in goose_physics, and darg's pin moved as a change of its own, before S5c's code.
- [ ] decision: A rival's commands come from a looped script on the input side, on one step counter counted from the last reset, mapped to frames by `stepper::paced`'s rule. Rivals are listed in tuning, empty in the shipped file.
- [ ] decision: The owner's answer on side-impact rollover (DESIGN, "For the owner" 3).
- [ ] learning: Box3D refuses a hull of more than 128 faces. The full chassis hull has 133; reduced to 40 vertices, it leaves box corners up to 24.9 mm outside, and growing it by 1.03 encloses them to 1 mm.
- [ ] learning: Box3D's `b3CollideHulls` reuses a cached face while its clipped points hold still, without checking the deepest vertex it has already found; a corner can sink 70 mm unseen. Its manifold also holds at most 4 points from one reference face, so its speculative margin protects only those: bound hull overlap by a step's full travel plus slop.
- [ ] learning: Tunnelling is a change of side, not a depth: a prop has tunnelled a box when the face it would leave by least flips to the opposite one. A depth test calls a deep, harmless overlap of a big box a tunnel, and misses an edge crossing a thin one.
- [ ] learning: Thin chassis boxes interlock between two dynamic cars at 25 m/s closing, and the cars then move as one. Box3D collides once per step and sweeps no bullet against another bullet.
- [ ] learning: Centred side hits roll the struck 4x4 onto its side from 7 m/s (left) and 8–10 m/s (both sides), and onto its roof at 15 m/s; a 10 m/s front-axle hit also rolls it onto its side. Lowering tyre friction to 0.4 kept the 10 m/s centred hit upright (21.52° peak lean, 0.028° settled lean), consistent with lateral tyre grip resisting sliding while the striker's hull pushes high.
- [ ] learning: Empirically, a looped script that ends at rest repeated one rigid planar motion within 1.2 mm and 0.03° over 60 loops, staying on a bounded orbit rather than drifting.
- [ ] learning: Within one contact pulse, the bodies' horizontal momentum change stays within μ (M g Δt + ΔP_y). A bound on M g Δt alone is too small, because an impact loads the tyres beyond the cars' weight.
- [ ] backlog: less side-impact rollover, through less tyre grip while sliding sideways, if the owner asks for it.
- [ ] backlog: a camera key to watch a rival.
- [ ] backlog: per-vehicle reset, for multiplayer.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 design: props, multi-vehicle sim, contact hull, rival script, gates and plan
- 2026-12-16 design revised after review: shipped configuration measured, enclosing hull, solver-derived and engagement-guarded gates, per-vehicle state, rollover diagnosis, mutations and budget
- 2026-12-16 design revised after the second review: Box3D hull-manifold fix as step 0, per-pulse C4 from independent velocities, wheels meeting only the world, face-flip and corner prop gates, idle-host cost acceptance, Y1 against loop 2
- 2026-12-16 design revised after the third review: face-only Box3D patch validated (C fixtures + full matrix) and upstream draft written, C4 pre-step velocity sampling + hull-vertex reach + independent geometric MTD + full 2,160-step windows, P2a 6-bit face-mask detector (16 fixtures), P3 strongest-impulse manifold, rollover/C7 corrections, reset/range/frame_hz alignment
- 2026-12-16 design revised after the fourth review: exact f64 local-frame full-SAT MTD verified to 0.0 mm against exhaustive reference (confirming stock side 8 right and fixing pruned-SAT overestimates), true all-2,160 C5 peak, uninterrupted C4 manifold pulses across settling, same-pose diagnostics distinguishing no-touching and 1-step lag from persistent stale manifolds, P2a effective entry/separation face detector (20 fixtures), C8 hull-world manifold definition, 240/240 and held-high reset cases, upstream draft cleaned up
- 2026-12-16 design revised after the fifth review: exhaustive zero-dedup f64 local-frame SAT used directly for C4 (no f32 GJK precheck, cross-checked in f64 on all 12,025 local-AABB candidates including zeros, confirming pulse boundaries/margins and stock side 8 right at step 778; wall time measured directly at 6.63 s SAT + 60.64 s sim), P2a switched to contacted-skin tracking during overlap (24 fixtures including offset shallow traverse and vertical through-crossing + reversals, 0 tunnels on all 18 prop runs), same-pose hidden-step predicate defined with separate missing-contact and shallow-contact runs and arrival_lag_steps restricted to true arrivals, DESIGN.md:24 hull-world count aligned with C8
