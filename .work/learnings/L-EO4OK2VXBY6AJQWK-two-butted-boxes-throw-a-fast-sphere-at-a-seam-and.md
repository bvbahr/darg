---
date: 2026-12-16
read_if:
  - you pave ground a wheel rolls on
  - you read a seam measurement or change the seam test
refs:
  - src/sim/probes_test.pmr#test_a_fast_wheel_is_thrown_by_the_seam_of_two_butted_boxes
  - src/sim/probes_test.pmr#test_a_fast_wheel_is_carried_over_the_seam_of_two_slabs_the_course_paves
  - src/sim/paving.pmr#Triangles.of
---

# L-EO4OK2VXBY6AJQWK Two butted boxes throw a fast sphere at a seam, and a mesh stops it only when its triangles share vertices

## Observation
- A wheel-sized sphere rolling at 14 m/s over two butted box tops at one height strays 45 to 260 mm from its settled height, by where the 233 mm step falls about the seam (57.5 mm at the first phase, 261 mm worst over 48 phases). The next slab's near edge is outside the sphere but inside Box3D's 20 mm speculative distance, so a contact with a tilted normal is made and its bias lifts and slows the sphere. This was also the strays of 20 of the 23 shipped seams while the course was boxes.
- Not cures: contact recycling, continuous collision, more substeps, a lower, bevelled or overlapped next slab. A smaller step only reduces it. One shape for both slabs strays 0.06 mm.
- One static mesh of both slabs strays 0.04 mm only when the triangles on both sides of the seam share vertices (welded corners), or when the longer slab's edge is cut at the other slab's corners so there is no T-junction. The same mesh with the corners not welded strays 233 mm, as two boxes do; the edge flags and speculative contact change nothing for a sphere. Box3D's ghost handling suppresses an edge or vertex contact that a neighbouring triangle's face contact has claimed, which needs the shared vertex to see the neighbour.
- Merging boxes of one surface into one shape (the first fallback) cured none of the 20 shipped failures, since most seams are between two surfaces.

## Why it matters
It is why the course's paved regions are built as one conforming welded mesh (D-BI2B7SFTJORIACPV) and why the seam test holds all 23 seams, not a sample. A change to the paving that leaves a T-junction, or a Box3D bump that changes mesh contact, shows first in that test.
