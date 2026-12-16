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
The design is revised after review (DESIGN.md, PLAN.md). The owner answers DESIGN's "For the owner"; question 3 after driving it. Then PLAN step 1, once S5a has merged.

## Evidence
- Design measurements at the game's step (240 Hz × 8 sub-steps) in the shipped configuration (filters, both chassis as bullets, the 40-vertex hull × 1.03, `sim::create`'s world), from throwaway code no longer in the tree:
  - Hull: worst box corner outside 0.95 mm (24.9 mm unscaled); the chassis's mass, centre and inertia unchanged.
  - Props, 18 runs: all engaged and finite. P2: no crossing and no corner inside with the bullet; without it the cone crossed at 20 and 30 m/s and the crate left a corner inside. P3 ≤ 0.985 of its bound. Rise ≤ 0.483 m. P5 worst 0.681 of its bound. Every prop moved ahead, at least 14.66 m. Energy never rose.
  - Car pairs, 15 scenarios: all engaged, finite and separated, with no hull contact with the course. C2 worst 0.945 of its bound; head-on 10 + 10 ΔP 893 N s. Energy always fell. First overlap within one step's travel less the speculative distance on first pulses; persistent overlap ≤ 28.9 mm. Hub settled ≤ 1.53 mm, impact peak up to 41.5 mm. Centred side hits from 8 m/s roll the struck car (8 m/s only when struck on its left).
  - Without the hull, filters and bullet, rear 30 into 5 locked the cars together.
  - Paved crossing at 30 m/s: same end speed and contact with and without the configuration, at 1.19 ms against 0.60 ms per step.
  - Rival loop, 60 loops undisturbed: 139.1° and 13.454 m per loop; inside x −204.1 to −189.7, z −25.1 to −10.7; nearest prop 28.7 m; 1.05 ms mean, 1.83 ms p99 per step.

## Harvest
- [ ] decision: Vehicles meet each other only through a massless convex contact hull of the chassis boxes, grown to enclose them. The detail boxes meet only the world, every course shape carries the WORLD category explicitly, and sim sets the categories, so car.goose stays as it is.
- [ ] decision: The chassis is a Box3D bullet, so props cannot tunnel its thin boxes.
- [ ] decision: Sim holds a fixed-capacity list of vehicles, player first, stepped with one command each, with the reverse latch and gearbox state per vehicle. A reset is the whole world's.
- [ ] decision: A rival's commands come from a looped script on the input side, on one step counter counted from the last reset, mapped to frames by `stepper::paced`'s rule. Rivals are listed in tuning, empty in the shipped file.
- [ ] decision: The owner's answer on side-impact rollover (DESIGN, "For the owner" 3).
- [ ] learning: Box3D refuses a hull of more than 128 faces. The full chassis hull has 133; reduced to 40 vertices, it leaves box corners up to 24.9 mm outside, and growing it by 1.03 encloses them to 1 mm.
- [ ] learning: A Box3D hull's reduction changes its contact quality: the 48-vertex chassis hull gave persistent overlaps of 116 to 379 mm in side hits, the 40-vertex one under 30 mm.
- [ ] learning: Thin chassis boxes interlock between two dynamic cars at 25 m/s closing, and the cars then move as one. Box3D collides once per step and sweeps no bullet against another bullet.
- [ ] learning: Box3D drives an overlap out at massScale × biasRate (0.664 × 9.38 s⁻¹ at 30 Hz, ζ 10, 8 sub-steps at 240 Hz), so 12 steps keep 73 % of it.
- [ ] learning: A rigid side hit at 8 to 10 m/s gives the struck car only half the roll energy it needs to tip; its far-side tyres trip it while it slides sideways.
- [ ] learning: A looped script that ends at rest repeats one rigid motion. Unless it turns a whole number of turns, that motion is a rotation about a fixed point, so the path stays bounded.
- [ ] learning: Within one contact pulse, the bodies' horizontal momentum change stays within μ (M g Δt + ΔP_y). A bound on M g Δt alone is too small, because an impact loads the tyres beyond the cars' weight.
- [ ] backlog: less side-impact rollover: crush compliance in car contact, or less tyre grip while sliding sideways, if the owner asks for it.
- [ ] backlog: a camera key to watch a rival.
- [ ] backlog: per-vehicle reset, for multiplayer.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 design: props, multi-vehicle sim, contact hull, rival script, gates and plan
- 2026-12-16 design revised after review: shipped configuration measured, enclosing hull, solver-derived and engagement-guarded gates, per-vehicle state, rollover diagnosis, mutations and budget
