---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - joining a ramp, kicker or other profile to a paved region
  - changing how paving welds or triangulates a region
refs:
  - src/paving.goose#join
  - src/paving.goose#ridge
  - src/paving.goose#closed
  - src/course_load.goose#check_apart
  - src/tests/paving_tests.goose
---

# D-7RFQ2PGYNX7YMBXQ A joined profile's toe runs on the slabs' own wall edges, and a region that does not close is refused

## Context
A ramp's toe meeting a paved region's edge dropped a wheel 5.5 mm, because Box3D rests a contact on a mesh one linear slop shallower than on a hull (L-CRXBWJ2RTU4MWJEA). Joining the profile into the region's mesh removes the drop (0.55 mm), but a joined toe has to close against slabs whose corners may sit a hair apart.

## Decision
A profile whose vertical face stands flush against a region's edge, as thick as the region and covering its whole span, is built into the region's mesh: its toe face is internal and the slab walls under it are dropped. The toe's seam is the very chain of those walls' outline edges, laid end to end by vertex identity; a toe whose walls are not one chain from end to end is refused by name. A joined profile touches no other slab of its region, in a face, along a line or at a point; two joined profiles of one region do not touch; a profile may not meet two regions, or a region and a lone slab. A profile's outline points are at least 1 mm apart, every pair. Every region built is checked closed (each edge crossed once each way, no triangle with a vertex twice) and the course is refused by name where one is not. Anything not accepted by construction is refused, rather than closed by a tolerance.

## Why
Searching for vertices within the weld distance of the toe kept failing review: five rounds each found a case (slabs a hair apart, a bottom vertex 0.127 mm off the chord, a line contact, merged outline points) that left an edge open or four triangles on one. Chaining the walls the join removes is closed because it is literally the slabs' own edges, and the closure check turns any case not yet found into a refusal and not a mesh that throws wheels.

## Consequences
A course cannot put a ramp across two regions or against a slab beside its toe, nor write slabs a hair out of line under a toe; the designer writes one wider profile or aligns the slabs. Lifting these refusals is backlog. Region welding still uses a tolerance between slabs; snapping vertices to a grid at load would remove it.
