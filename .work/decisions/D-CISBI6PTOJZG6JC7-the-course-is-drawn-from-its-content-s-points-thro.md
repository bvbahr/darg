---
status: accepted
date: 2026-12-16
read_if:
  - you change how the course is drawn
  - you add a shape or marker to the course
  - you consider drawing from a physics world
refs:
  - src/stage/course_look.pmr#material_vertices
  - src/stage/hull.pmr#hull_triangles
  - src/stage/course_look_test.pmr
  - src/sim/course_world.pmr#built_vertices
---

# D-CISBI6PTOJZG6JC7 The course is drawn from its content's points through stage/hull, one mesh per material, and a test holds the drawing to the hulls Box3D built

## Context
The drawing could read the course's Box3D hulls back, or be built from the points that built them. Markers and, before they were bodies, targets have no hull in a world at all.

## Decision
The course is drawn from its content's points through stage/hull, as one mesh per material and one per marker colour, uploaded once in world space; each target is one mesh in its own frame, placed at its pose each frame. Colours are the course's linear ones; the 10 m checker and its shade are scene content. A test holds each drawn mesh to the hulls Box3D built where their bodies stand.

## Why
The drawing then needs no world, and Box3D's faces are polygons that would be triangulated anyway. The test keeps the guarantee that what is drawn is what collides, which is the only reason to draw from the world.

## Consequences
- The drawn surface is a closed triangulation by construction (L-EIIDVW5PNADSUESF).
- A shape kind added to the course needs both its points and its hull to agree, and the test fails when they do not.
- The paved regions are drawn per slab though built as meshes (D-BI2B7SFTJORIACPV).
