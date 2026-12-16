---
status: accepted
date: 2026-12-16
read_if:
  - adding to or changing the course format
  - drawing course geometry
  - authoring surfaces or heights on the course
refs:
  - src/course.goose
  - src/course_load.goose
  - src/course_world.goose#build
  - src/mesh.goose
  - content/course/course.json
---

# D-LP6OOQFXMUU32H5P The proving ground is a multi-part JSON course drawn from its collision points

## Context
The course must be hand-authored, checked at load and drawn exactly where it collides.

## Decision
The course is JSON content in parts (static boxes, hulls, extruded profiles, materials, starts, scripted targets), validated at load in three stages with errors naming the record. What is drawn is built from the same points the bodies collide with. Ground sits at 0 and paving at +0.02, so no two surfaces are coplanar.

## Why
One source of geometry means the drawing cannot drift from the physics; parts keep each zone's edits apart; coplanar surfaces leave which material a wheel is on to the solver.

## Consequences
Heightfields and terrain meshes are not in the format (milestone 2), and neither are dynamic props (S5c).
