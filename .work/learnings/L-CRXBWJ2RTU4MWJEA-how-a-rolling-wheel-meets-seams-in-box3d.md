---
date: 2026-12-16
read_if:
  - joining surfaces a wheel rolls across
  - a wheel jumps or drops at an edge between bodies
refs:
  - src/tests/course_world_tests.goose#seams_are_level
  - src/paving.goose
---

# L-CRXBWJ2RTU4MWJEA How a rolling wheel meets seams in Box3D

## Observation
- A 0.375 m sphere at 14 m/s rests a linear slop (5.7 mm) deep, meets the next body's top edge as a step and is thrown 9.5 cm onto a lane, 28 cm across four lanes and 8 to 14 cm over two bare boxes; a 24-sided cylinder hull likewise.
- Two boxes, a baked compound of two hulls, two meshes and one mesh whose seam vertices are not shared all bump; only one mesh whose triangles share the seam's vertices rolls flat (0.15 mm).
- A profile's toe meeting a slab does not bump (0.4 mm).
- Box3D rests a contact on a mesh one linear slop (B3_MESH_REST_OFFSET, 5 mm) shallower than on a hull, so a wheel crossing from a mesh onto a hull at the same height drops 5.3 mm.
- A kicker at a lane's end, joined into the lane's mesh (D-7RFQ2PGYNX7YMBXQ), drops 0.55 mm at 14 m/s instead of 5.49 mm.

## Why it matters
Where two bodies meet under a wheel is a driving-feel decision, not a modelling detail. Measured on the lanes fixture and the shipped course.
