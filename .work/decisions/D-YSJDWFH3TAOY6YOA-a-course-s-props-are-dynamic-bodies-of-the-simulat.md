---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - adding bodies the player or a vehicle can move to the course
  - adding a reset, a respawn or a replay of the course
  - changing the order of the course's bodies in the simulation
refs:
  - src/sim.goose#reset_props
  - src/course_world.goose#build
  - src/course_load.goose#parse_prop
---

# D-YSJDWFH3TAOY6YOA A course's props are dynamic bodies of the simulation, reset by restoring their authored pose

## Context
S5c's moving contact needs loose bodies authored with the course; S3's format has static elements and scripted targets (D-7AZD5LKLIELXLCGC) only (D-LP6OOQFXMUU32H5P).

## Decision
A part's optional `props` array authors dynamic bodies with an element's shape, material, placement and repeat and exactly one of a mass or a density. The simulation builds them after the targets, so the order of its bodies is elements, targets, props. It records each prop's pose every step for drawing, and `sim::reset_props` puts every prop back at its authored pose, at rest and awake. A mass is turned into the density that gives it over the shape's volume.

## Why
A prop is simulation state, so a reset and a replay restore it and the renderer only reads it, as D-F3G7J4PTL2L7V7IN asks. Sharing the element's record keeps one drawing and friction path (friction multiplies, D-D6H3QNYNRVQ63EBN). Both a mass and a density would let one silently win, and neither leaves a prop no one weighed. Structural, as S5c's contact scenarios, S4's reset command and any later movable scenery rest on the body order and on the reset.

## Consequences
A course holds at most 256 props. The reset is not a command yet: S4's input has to call it.
