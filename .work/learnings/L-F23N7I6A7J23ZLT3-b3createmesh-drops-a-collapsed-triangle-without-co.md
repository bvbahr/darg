---
date: 2026-12-16
read_if:
  - building a Box3D mesh
  - checking a mesh Box3D built
refs:
  - src/sim/course_build.pmr#pave
---

# L-F23N7I6A7J23ZLT3 b3CreateMesh drops a collapsed triangle without counting it

## Observation
When welding collapses a triangle, b3CreateMesh drops it without counting it in degenerateCount.

## Why it matters
degenerateCount cannot show the loss, so a built mesh is checked by comparing its triangle_count against the triangles it was given.
