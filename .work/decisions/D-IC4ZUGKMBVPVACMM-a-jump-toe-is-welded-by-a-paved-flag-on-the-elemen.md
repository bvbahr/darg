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
- A marked shape that finds no slab to weld to is built apart without a word; a test names the four shipped ones.
- The jumps collide as mesh triangles, so their crests differ from the hulls' by a few mm in launch.
