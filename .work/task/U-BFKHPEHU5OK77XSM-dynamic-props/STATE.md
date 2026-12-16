---
phase: finalize
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A course's props array authors loose dynamic bodies (shape, pose, mass or density, material) and loads them typed, refusing malformed props by name
  - Props are created as dynamic bodies in the course world and drawn at their simulated pose
  - A headless test shows a prop at rest, a prop knocked by a moving body, and props reset to their authored pose
  - The shipped course carries a few props where S5c will need them
---

# task/dynamic-props

## Purpose
S5c's contact with moving props needs bodies that the course authors and the simulation moves; S3's format has only static elements and scripted targets.

## Scope
In: a `props` array in a course part, loaded typed and built as dynamic bodies, drawn at their simulated pose, reset to their authored pose, and a few props on the shipped course's prop yard.
Out: a reset command or key (S4's input owns when a reset happens; `sim::reset_props` is what it calls), joints, breakable or stacked props, and the second 4x4.

## Context & constraints
A prop shares a record's shape, material, placement and `repeat` with elements, so the drawing path and the friction rule (D-D6H3QNYNRVQ63EBN) are the course's own. Weight is exactly one of `mass` or `density`, as a mass given with a density would let one silently win. A part may leave `props` out, so the existing parts and the paving and lanes fixtures stay as they are.

### Origin
Promoted from backlog: B-EQGV36I4QUHZ25ED Dynamic props in the course format

### Why
S5c's contact with moving props needs them authored with the course: a `props` array and a dynamic body kind, which S3's static format leaves out.

### Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

### Notes
A mass is turned into the density that gives it (mass over the hull's volume at density 1), so the body's inertia comes from its shape as for any density.


## Next
Review and merge the draft PR; S5c drives into the prop yard (start `s5c_yard`, props 18 to 36 m ahead).

## Evidence
`mise run check` passes; `mise run test` 1505 ok, 0 FAIL; `mise run render-smoke` (lavapipe) passes.
- Typed props, refused by name: `course_tests::reads_props` and `refuses_props` (14 refusals): both or neither of mass and density, out-of-range mass or density, wrong type, unknown key, undefined material, thin or flat shape, off the course, duplicate id against an element, target or prop, more than 256 props.
- Dynamic bodies, drawn at their pose: `course_world_tests` has a body per element, target and prop on every course, named by id; the crate weighs 20.0 kg as authored and the cone 31.2 kg from 400 kg/m3 over its 0.078 m3; `render_check` draws a thrown prop at its half-step pose, not its authored one.
- Headless test (`prop_tests`): the cone drifts 7.4e-5 m and has speed 0.0 after 3 s at rest; the crate drifts 6.9e-5 m in the first second; the moving target pushes the crate 13.43 m north by 4.5 s while the cone does not move; `sim::reset_props` returns a thrown, spinning cone and the pushed crate to their authored pose at zero velocity, drawn there at alpha 0 and 1, and they rest there when stepped on.
- Shipped course: the prop yard (`arena.json`) has 12 cones (3 kg) at z 18, 5 crates (25 kg) at z 28 and 3 blocks (150 kg) at z 36, 12 m to 36 m north of `s5c_yard`, clear of the lanes S5a uses. Screenshot (lavapipe 1280x720): `/scratch/agent2/darg/U-BFKHPEHU5OK77XSM/props.png`.
- Mutations, each failing the named check: both-or-neither guard turned to either (`a prop with both a mass and a density`); mass ignored for density (`the crate's mass`, `the target pushed the crate`); props not advanced in `sim::step` (`while it moves, the step before is behind it`); reset leaving velocity (`and stands still: cone`); reset leaving the pose (`after the reset the cone is at its authored pose`); props built kinematic (`the crate's mass`, `the target pushed the crate`); props missing from the id check (`a prop takes another prop's id`); the props limit raised (`more props than a course holds`); the view drawing a prop at its authored pose (render-check `a prop is drawn at its simulated pose`). The reset's angular-velocity line is covered by the same `stands still` check but its removal was not run alone.
- After review: a sleeping cone moved and put back to sleep is awake after the reset (`resets_while_asleep`, `after the reset the wedge is awake`), failing with `set_awake` removed; the drawn pose is compared at alpha 0, 0.5 and 1 against the body's transform read around the last step, with rotation, on a thrown spinning cone, failing when the drawn rotation is the current one; the `wedge` (a profile, 40 kg) weighs 40.0 kg, failing when the mass is spread over the bounding box instead of the hull.

## Harvest
- [x] decision: a course's props are dynamic bodies of the simulation, appended after the targets, with a pose recorded each step for drawing and a reset that restores the authored pose; weight is exactly one of mass or density (D-YSJDWFH3TAOY6YOA, structural: S5c, S4's reset and later movable scenery rest on the body order and the reset)
- [x] learning: a Goose struct holds one resizable field and it must be last, and a `root struct` cannot be returned by value; `json::member` is an optional node (noted on L-52LCID3GD45M2PME)
- [x] backlog: a command that calls `sim::reset_props` (S4's input) (B-F2RKJIFYFZ6SWFH7)
- [x] process: none

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 props loaded, built, drawn, reset, tested and placed on the prop yard
- 2026-12-16 phase execute → finalize
