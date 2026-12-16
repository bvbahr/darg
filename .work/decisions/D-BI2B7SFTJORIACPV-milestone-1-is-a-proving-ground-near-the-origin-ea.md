---
status: accepted
date: 2026-12-16
read_if:
  - you build the ground, terrain or world the vehicles drive on
  - you place anything far from the origin
  - you add a slab or change how slabs meet
refs:
  - src/sim/paving.pmr
  - src/sim/course_build.pmr#pave
  - src/loader/world_files_test.pmr#test_a_wheel_rolls_over_every_shipped_seam_within_three_millimetres
  - src/sim/probes_test.pmr#test_the_phase_sweep_of_a_ball_over_a_mesh_of_unlike_widths
supersedes:
  - D-DD5YX23AM4W3IDTS
---

# D-BI2B7SFTJORIACPV Milestone 1 is a proving ground near the origin, each paved region one Box3D mesh; world scale waits

## Context
Box3D, built single precision on both lines, keeps positions in 32-bit floats, which lose precision far from the origin. Boxes butted at one height are each a shape with an edge of its own where they meet, and a wheel-sized sphere at 14 m/s is thrown by up to 261 mm there, where the seam criterion allows 3 mm. One mesh whose triangles share the seam's vertices carries it across within 0.1 mm; the same mesh with a slab's side left uncut where a narrower slab's corners meet it throws it by 233 mm again.

## Decision
Milestone 1 drives on a bounded, hand-built proving ground near the origin. Each paved region, the slabs that meet edge to edge at one drivable height, is built as one static Box3D mesh from its slabs, sharing their vertices and cut at every corner of a slab on another's side, each triangle with its slab's surface. Every other element is a static box or hull. World scale and precision, heightfields, editable terrain and voxels wait for milestone 2.

## Why
A wheel must not feel where two slabs meet, and Box3D smooths an edge only between triangles of one mesh that share it. The mesh is made from the authored boxes, which the drawing, the census and the tests still read, so the course keeps one source and only what collides at a seam changes. Staying near the origin keeps precision out of milestone 1 without closing a door.

## Consequences
- A wheel settles about 5 mm lower on a box than on a mesh, so a seam's baseline is taken on paved ground, never on a box.
- Slabs of one region may not overlap, and a region holds at most 256 slabs, as a triangle names its surface in a byte.
- Nothing in milestone 1 may depend on positions far from the origin; the larger world is B-342RHRDAD6QRFWHJ.
