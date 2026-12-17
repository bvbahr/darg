---
status: accepted
date: 2026-12-17
read_if:
  - you add a ramp that meets a paved slab
  - you change which shapes are paved
refs:
  - src/sim/paving.pmr#Plan
---

# D-IC4ZUGKMBVPVACMM A jump toe is welded by a paved flag on the element, not by paving every ramp that meets a flat slab

## Context
Paving builds a flat slab into one welded mesh; a ramp that rises from one stayed a hull, so its toe was a seam that strays 27 to 54 mm.

## Decision
The policy: an element marked "paved": true in the content is paved at any height, a box not turned or a profile ramp not turned, with the slabs it meets. The jumps' kickers, table and downramp are marked, so each toe lies inside a mesh.

## Why
Paving every ramp whose toe meets a flat slab would pull about 40 other crossings (hills, humps, ledges) into the mesh, which is out of the jumps' scope. The table is marked too: the table-to-downramp boundary is 5.5 m from the landing's toe, under the 9.233 m lead, and would be a new mesh-to-box boundary.

## Consequences
- A marked shape that cannot be paved (turned, not a box or a ramp, or meeting no slab of its height along a wheel's width) is refused when the course is built, naming the element and the key; a test checks each refusal. A test checks that the shipped course marks four elements and paves each, not which four.
- Ramps that meet each other along an edge or at a corner must rise alike: the build refuses a pair whose laid heights differ there, naming both.
- The jumps collide as mesh triangles, so a ball's crest differs from the hulls' by 8 to 29 mm, its apex by 10 to 29 mm; a regression test pins the launch and landing of each kicker.
- The mesh's perimeter is a wall or a 20 mm step down to the dirt base, the step the approaches and landings had as boxes, 8 m from the toes' centreline, under the 9.233 m lead. 15 curb stretches (the low first part of each ramp side included). A wheel rolled off one rides 5.0 mm higher on the mesh than on the box until it leaves it, as anywhere on a mesh (L-SJEBDN3QFM4VTTGN); the trajectories over the mesh and over the box (launch, flight, landing, both rates) differ by that ride and no more at the shipped rate except at the landing step, which the mesh reaches two steps later, about 126 mm further on; at the control rate the paved wheel's landing step is held about 122 mm short (continuous collision), within the step's own travel, not the ride.
