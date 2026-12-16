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
The design is revised after the second review (DESIGN.md, PLAN.md). The owner answers DESIGN's questions 1, 2 and 4 before implementation; question 3 follows the windowed drive. PLAN step 0, the Box3D fix and its pin bump, can start at once; step 1 waits for S5a's merge and step 0.

## Evidence
- Design measurements at the game's step (240 Hz × 8 sub-steps) in the shipped configuration (filters, both chassis as bullets, the 40-vertex hull × 1.03, wheels meeting only the world, `sim::create`'s world), with the Box3D fix in a scratch build unless stock is named, from throwaway code no longer in the tree:
  - Hull: worst box corner outside 0.95 mm (24.9 mm unscaled); the chassis's mass, centre and inertia unchanged.
  - Props, 18 runs: all engaged and finite. P2a: nothing tunnelled, with or without the bullet; its detector passed all 12 fixture cases. P2b: no chassis corner inside a prop with the bullet; without it, 10 of 18 runs failed. P3 within (1 + e) × closing + 3 m/s; worst 1.015 of (1 + e) × closing alone. Rise ≤ 0.483 m. P5 worst 0.681 of its bound, μ 0.6975, fixture counts 0. Every prop moved ahead, at least 14.66 m. Energy never rose.
  - Box3D's cached hull manifold missed a sinking vertex: stock, the front-axle hit sank 72 mm unseen. With the fix, every pulse of 19 pair scenarios and the variants met V · Δt + slop; smallest margin 3.4 mm in a shipped scenario. Stock failed it in 4 scenarios.
  - Car pairs, 19 scenarios: all engaged, finite and separated, with no hull contact with the course. C2 worst 0.945 of its bound. Energy always fell. Hub peak ≤ 18.0 mm, settled ≤ 1.49 mm; with wheels meeting hulls, 41.5 mm. Centred side hits rolled the struck car at 7 m/s struck on its left, and at 8 and 10 m/s from both sides; not at 5 or 6.
  - Without the hull, filters and bullet, rear 30 into 5 locked the cars together.
  - Cost, rival apply + step, three runs each at host load about 3 on 16 cores: whole-run worst 1 s mean ≤ 3.01 ms, p99 ≤ 3.24 ms, no 60 Hz frame over 16.67 ms. Under load 12 to 19, up to 6 such frames.
  - Rival loop, measured against loop 2 over 60 loops: move within 1.03 mm, turn within 0.024°, path within 1.13 mm; inside x −204.1 to −189.7, z −25.1 to −10.7; nearest prop 28.67 m; finite every step.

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
- [ ] learning: Centred side hits roll the struck 4x4 from 7 m/s. The measured peak roll energy of the impact stays below the tipping energy up to 10 m/s; the hull keeps pressing as it leans, and with tyre friction 0.4 it stays upright.
- [ ] learning: A looped script that ends at rest repeats one rigid motion. Unless it turns a whole number of turns, that motion is a rotation about a fixed point, so the path stays bounded.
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
