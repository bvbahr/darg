---
phase: initialize
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-17
awaiting: owner
success_criteria:
  - Box3D's cached hull manifold no longer hides a deep corner, carried as the owner's question 1 rules, in a change of its own merged before any other S5c PR starts, with tests through the binding that fail on the stock pin and pass on the fixed one, and that match a fresh search's contacts, normals and separations while the cache holds
  - The simulation holds a list of vehicles, the player's first, each stepped by its own command with its own per-car state, and a reset puts every vehicle at rest at its start together with the clock, targets and props; a one-vehicle world steps exactly as before
  - Every shape, the W scenarios' own grounds and obstacles included, carries an explicit category and mask, the chassis is a bullet, and two vehicles meet only through a massless contact hull that encloses every chassis box to 1 mm, its tuning refused by key when out of range or when the hull fails to build or enclose, read back from a two-vehicle world on the shipped course, with the W gates unchanged
  - The 4x4 hits and pushes each prop class (cones, crates, blocks) at 10, 20 and 30 m/s, centred and on the wheel line, at the game's step (240 Hz × 8), and P1 to P7 hold on every step of every engaged run, the crossing gate as the owner's question 2 rules
  - Car-to-car impacts, head-on, side, rear and glancing over the nineteen scenarios, engage and hold C1 to C8 (finiteness, Coulomb momentum, energy, overlap within V·Δt plus slop by manifold and by exact geometry, hubs on their joints, separation, upright except the scenarios the owner accepts, the hull meeting no course shape)
  - A second 4x4 runs on a looped script through the same command boundary as the player's, configured by the tuning's `rivals` (empty in the shipped file, one rival under content/yard.tuning.json), moves after a mid-loop reset as an equivalent fresh start does, compared by pose, and from loop 2 on repeats loop 2 step by step within 5 mm and 0.1 degree in each loop's own start frame, again once S5a's differential has merged
  - The player drives among the props and the rival in the windowed build, the rival tinted and listed in the overlay and the camera on the player, shown by a render check and the owner's drive on a dert sheet
  - Each mutation in DESIGN.md's table is killed by the gate it names, and the gate is added where one survives
  - The step's cost on each workload (car pairs, the paved crossing, props in contact, Y1) is measured and reported against 4.17 ms and 16.67 ms, and each workload's frozen baseline, taken under the stated low-load protocol by the PR that adds it, holds the new tests' wall time to that baseline plus 50 % and G5c's ceilings at every later S5c PR and at finalize
  - Each PR's independent review is done, and the five-dimension learning is recorded at finalize
---

# slice/moving-contact

## Purpose
Prove contact with things that move back: the course's loose props under the 4x4, and a second 4x4 on scripted input to hit and be hit by, on the same Box3D and gates as the Goose line's S5c (D-UJCKJY3HR4YHVRY7).

## Scope
In: the prop classes S3 put in the yard, hit and gated; a second 4x4 on scripted input through the command boundary, reset with the world; car-to-car impacts gated; the Box3D fix those gates rest on; drawing, tint and overlay for the rival; the milestone's backlog scope for S5c, "the prop classes and the second 4x4" (milestone PLAN, Wave C). No backlog item holds it whole. Targets that hit and are hit (D-7AZD5LKLIELXLCGC gives them to S5c; the Goose S5c leaves them out) are in or out as the owner's question 5 rules.
Out: car dynamics and the differential (S5a, U-VZCXZTHN4IJ3PDPF's Wave C); rollover recovery and the gear hold (S5b); a rival of its own blueprint (B-XEEGLPHZWN2XK66L); a per-vehicle reset, which matters only with several players; the camera on the rival; less rollover (question 4's option (b)); thin obstacles at speed (B-UHYEHYLCTT2H4VWV).

## Context & constraints
- Authority: the Goose slice U-MECBQ66COWG2SLAR at d4e4fb3, four criteria and no design; its design was written later on bvbahr/darg's `slice/moving-contact`, last at 164b5f1c, and is this slice's design input (DESIGN.md, The authority). The pomar line has no S5c.
- S3 built the props (dynamic, reset by authored pose, D-YSJDWFH3TAOY6YOA) and the yard (content/course/arena.json, surfaces.json's `prop_yard`); S4 built the 4x4 (`car::Car`, the rig, the drivetrain), the whole-course reset, scripts (D-ZAA42NSQAI672DDV), overrides, reload and the overlay.
- The step is 240 Hz × 8 (D-WLIIH7NBQGAYV46D); the simulation sees only commands (D-F3G7J4PTL2L7V7IN); Box3D is pinned at the Goose revision (D-X6QECLN7S6XDHDR5) and every call is on the audited list (D-YFPQ5EF6GBBXZDT3); the contact filter and pre-solve callbacks stay unbound (D-PV3AU6XJN4FGTJT5); tyre friction is 0.775 times the surface factor (D-G56RCNKVLOCELJNC).
- Gates and thresholds are parity's and never loosen (milestone PLAN, What parity fixes); the W suite keeps its gates.
- Wave C: S5a's differential measurement waits on this design's answers; S5c owns the second vehicle and its reset; S5a, S5b and PR 2 all change src/sim/sim.c3, and whichever lands second rebases.

## Next
Held for the owner, on the sheet c3-s5c-design/c3-s5c-design.ask.json on the darg dert shelf: questions 1, 2, 3 and 5 in DESIGN.md (how the line carries Box3D's hull-manifold fix, what the prop crossing gate rejects, how the slice is split into pull requests, whether targets that hit and are hit stay in S5c) need answers before execute; question 4 (side hits that roll) is asked after the windowed drive.
The design passed its independent review (Astra round 4, ready). Then the answers recorded, S5a's designer told, and the unit moved to execute (PLAN.md).

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
- [ ] decision: how the C3 line carries a fix to Box3D's own code (question 1's answer), revising D-X6QECLN7S6XDHDR5
- [ ] decision: vehicles meet only through a massless contact hull, the chassis a bullet, wheels and detail boxes meeting only the course
- [ ] decision: the simulation holds a list of vehicles stepped by one command each, per-car state in `car::Car`, reset by the world
- [ ] decision: a rival is input content, driven from the input side by a looped script whose counter restarts with the world
- [ ] decision: the prop crossing gate's scope (question 2's answer)
- [ ] learning: Box3D's cached face-axis manifold hides a deep corner, and what found it (an exact geometric gauge beside the manifold)
- [ ] learning: why side hits roll the struck car at this line's grip, with the figures
- [ ] learning: S5c on five dimensions, set beside the Goose probe's figures
- [ ] backlog: file the Box3D cached-face manifold report upstream (the owner files it; /opt/coding/share/darg/upstream/box3d-cached-face-manifold.md, as B-XDHRCXRIXJMAFT3W does for the wheel joint)
- [ ] backlog: targets that hit and are hit, if question 5 is answered (a), with D-7AZD5LKLIELXLCGC's consequence revised to name it
- [ ] backlog: a per-vehicle reset, for several players
- [ ] backlog: the camera on the rival
- [ ] backlog: less rollover in side hits, if question 4 is answered (b)
- [ ] process: a Goose authority commit can predate the slice's design, which then lives on an unmerged branch; a C3 brief should name the design's commit beside the criteria's

## Log
- 2026-12-17 initialized
- 2026-12-17 designed from the Goose S5c's later design (bvbahr/darg slice/moving-contact at 164b5f1c); held for the owner's questions 1 to 3
- 2026-12-17 review round 1 (Astra) answered: Box3D fix before both lanes and Y1's rerun before PR 8; the C8 mutation clears category and mask; C4's hidden-overlap regression, touching and pulse boundaries restored; the probe's P2a fixtures kept in goose-probe/ with the subdivision and witness rules; reset compared by pose; hull tuning refusals; frozen cost baselines; targets made question 5
- 2026-12-17 review round 2 (Astra) answered: question 5 states the bullet's sweep against kinematic targets; the fix's matching tolerances given with their reasons and its C fixtures kept in goose-probe/; competing load measured apart from the benchmark's; the category-only mutation's reason corrected; no exception to PR 1 going first
- 2026-12-17 review round 3 (Astra) answered: question 5 names the colliding targets and states the sweep's real reach (the chassis's own motion only) and that a hit's motion may change; every fixture step needs a nonempty cached manifold; the linear slop described as a tolerance, not a deadband; the normal bound's reason limited to the -2 degree regression; the load counters' interval and guest time stated
- 2026-12-17 review round 4 (Astra): ready; its one low applied: a target striking the stopped car is unswept only on its way in, so unchanged motion after the hit is what PR 3's report tests, not a guarantee
