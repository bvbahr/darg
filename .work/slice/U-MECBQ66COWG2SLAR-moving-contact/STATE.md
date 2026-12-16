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
Out: changes to car dynamics (S5a); rollover recovery (S5b); a rival with a blueprint of its own (B-XEEGLPHZWN2XK66L); per-vehicle reset and a camera on the rival; crush compliance.

## Context & constraints
The props exist (D-YSJDWFH3TAOY6YOA). The simulation takes only commands (D-F3G7J4PTL2L7V7IN). Scripts count whole frames (D-ZAA42NSQAI672DDV). S5a is changing car internals and tuning in parallel, so car.goose stays untouched here and the steps land after S5a. Box3D has no continuous collision between two dynamic bodies, and the chassis has boxes 4 mm thin.

## Next
The design is done (DESIGN.md, PLAN.md). The owner answers DESIGN's "For the owner". Then PLAN step 1, after S5a has merged.

## Evidence
- Design measurements at the game's step (240 Hz × 8 sub-steps), from throwaway code no longer in the tree:
  - Props, 18 runs: all finite. Peak prop speed ≤ 1.081 × the car's. Rise ≤ 0.41 m. Exchange ratio 0.16 to 0.94. The deepest vertex in the chassis was 24 mm without the bullet chassis and 0 mm with it.
  - Car pairs, box against box: rear 30 into 5 locked the cars together, and side 9 wedged them.
  - Car pairs, full contact hull: every pair separates. Momentum stays within the Coulomb bound (worst ratio 0.63). Energy never rises. Side hits of 8 m/s and up roll the struck car.
  - Rival loop (arc 5 s, then handbrake 3 s): 139.1° and 13.45 m per loop. It stays within 14.4 m of its start over 12 loops.

## Harvest
- [ ] decision: Vehicles meet each other only through a massless convex contact hull of the chassis boxes. The detail boxes meet only the world, and sim sets the collision categories, so car.goose stays as it is.
- [ ] decision: The chassis is a Box3D bullet, so props cannot tunnel its thin boxes.
- [ ] decision: Sim holds a fixed-capacity list of vehicles, player first, stepped with one command each. A reset is the whole world's.
- [ ] decision: A rival's commands come from a looped script on the input side, counted in steps from the last reset. Rivals are listed in tuning, empty in the shipped file.
- [ ] decision: The owner's answer on side-impact rollover (DESIGN, "For the owner" 3).
- [ ] learning: Box3D refuses a hull of more than 128 faces. The full chassis hull has 133, so it is built with a 40-vertex limit.
- [ ] learning: Thin chassis boxes interlock between two dynamic cars at 25 m/s closing (no continuous collision between dynamic bodies), and the cars then move as one.
- [ ] learning: A looped script that ends at rest repeats one rigid motion. Unless it turns a whole number of turns, that motion is a rotation about a fixed point, so the path stays bounded.
- [ ] learning: Within one contact pulse, the car pair's horizontal momentum change stays within μ (M g Δt + ΔP_y). A bound on M g Δt alone is too small, because an impact loads the tyres beyond the cars' weight.
- [ ] backlog: crush compliance for car-to-car contact, so side hits at 8 m/s and up need not roll the struck car.
- [ ] backlog: a camera key to watch a rival.
- [ ] backlog: per-vehicle reset, for multiplayer.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 design: props, multi-vehicle sim, contact hull, rival script, gates and plan
