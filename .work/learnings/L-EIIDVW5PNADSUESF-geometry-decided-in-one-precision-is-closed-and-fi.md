---
date: 2026-12-16
read_if:
  - you triangulate a hull or shade a surface
  - you normalise a vector from points
refs:
  - src/stage/hull.pmr#hull_triangles
  - src/stage/hull_test.pmr
---

# L-EIIDVW5PNADSUESF Geometry decided in one precision is closed and finite, and a surface built a point at a time cannot overlap

## Observation
- Faces found plane by plane, each with its own tolerance, can overlap: a plane may take in a point within the slack that its neighbour's plane leaves out (a pyramid with a sliver of a face gave seven triangles where a closed hull has 2V - 4 = 6). A surface built a point at a time is closed whatever the rounding, and a tolerance then only decides which neighbouring triangles shade as one face.
- A sliver the orientation test sees in f64 can have no area in f32, so a normal or plane worked in f32 from the same points is a zero vector. A sliver 1e-8 m off a diagonal did this.

## Why it matters
Work every quantity of one geometric decision in the same precision, and never normalise a vector that can be zero: the failure is a hole or a NaN in a drawn surface, not a refusal. The drawing is tested closed (each edge once each way) and finite for this reason.
