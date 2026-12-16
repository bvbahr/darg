---
phase: finalize
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - Such a ramp is joined into the region's mesh, or refused at load
---

# task/ramp-toe-seam

## Purpose
A kicker at a lane's end must not drop a wheel onto it: a hull against a paved region's mesh rests a slop lower.

## Scope
In: paving.goose joins a profile whose face stands flush against a region's edge into the region's mesh, and refuses one that meets the edge without standing flush.
Out: a profile that meets only a lone slab (hull to hull, 0.4 mm, as the shipped jumps) stays a hull; a profile bridging a region and a lone slab, or two regions, is refused rather than merged; two joined profiles that touch are refused.

## Context & constraints
The region's mesh stays closed with shared seam vertices (D-PZVM2FTP3H7WUILL); the course's JSON stays the one source.

### Origin
Promoted from backlog: B-5ZRT5ARQQCBEBPYC A ramp's toe at a paved region's edge drops a wheel 5 mm

### Why
A ramp whose toe meets a paved region's edge drops a wheel 5 mm onto it, mesh to hull (L-CRXBWJ2RTU4MWJEA). The shipped jumps have approach slabs of their own (hull to hull, 0.3 mm), but a course could put a kicker at a lane's end.

### Done-when
- Such a ramp is joined into the region's mesh, or refused at load

### Notes
Joined, not refused: the join is exact (a vertical face of the region's thickness against the slab edges), so nothing was found unsound.


## Next
Close the unit and log it on the milestone; PR #9 merges after.

## Evidence
- Drop of a wheel at 14 m/s from the lanes fixture's dry lane onto the lane kicker's toe (a 2 m wide kicker on a 4 m lane): 5.49 mm before, 0.55 mm after (bound 3 mm).
- `mise run test`: 1442 ok, 0 failed (1435 ok and 1 failed before); `mise run check` passes.
- Review (astra) fixes: contacts are classified per outline vertex, not per segment, so a descending ramp joins and a pointed one is refused; a ramp bridging a region and a lone slab is refused; two joined profiles that touch are refused (SAT test with a point of tolerance).
- Why refuse touching profiles and not run them through pinch separation: touching profiles have coincident side faces, which a mesh would have to cancel into one solid (a union of prisms); refusing costs the designer one wider profile and keeps paving a triangulation of slabs plus their own flush faces.
- `mise run test` after the review fixes: 1460 ok, 0 failed.
- Re-review fixes: a joined profile that shares a face with a slab of its region beside its toe is refused (a line or point of contact, as the rise has with the slab beside the one it stands against, is a closed seam and stays allowed); an accepted joint's four toe corners are snapped onto the slabs' vertices (top edge or corner, straight below at the slab's bottom), so the seam closes by construction and not by the weld distance; a profile with contacts in two regions at opposite ends is refused.
- Mutations: snapping off (the rise moved 0.08 mm out and 0.08 mm up leaves the mesh open, at vertex 11); the face-contact check off (the east slab alongside the rise is accepted); the face-contact test counting a line of contact (the valid ramps fixture is refused); the two-region guard removed (the bridge is accepted).
- Mutations, each failing the named assertion: the walls under the joined face left in (the lanes' region is not closed, at vertex 28); the bottom check loosened to 1 m ("a profile's face is not as thick as the region"); the vertical check loosened to 1 m (the slanted toe is accepted); the coverage check loosened to 10 m ("hangs over the region's edge"); the join not made (the roll drops 5.49 mm, and the lane kicker is not in the region); the profile's level faces left out of the area sums (bottoms 852 m2, not 840); the wall searched on one side of the vertex only (the descent is refused: the ramps fixture does not load); the lone-slab tolerance widened (the region-and-lone-slab toe is not refused); the touch check skipped (the twin kickers are accepted); a missing wall accepted (the slanted and the pointed toes are accepted); the profile's edges not cut at the region's vertices (the spanning profile's region is not closed, at vertex 2).
- Second re-review fixes: a joined profile whose volume overlaps any slab of its region is refused (the face test alone misses a narrow sloped rise passing through a slab it shares no face with); the toe's corners are seated on the region's own vertices after the slabs are triangulated (the top vertex a seam welded, and the bottom vertex under it that the first slab to need it placed), so a toe ending on the corner between two slabs a hair apart closes. Kept at snapping to a slab's edge plus seating at the ends; the interior vertices of a toe are still found by next_on_edge within the weld distance of the chord between the seated ends. Not proven closed by construction for a toe over many slabs whose corners zigzag a hair about the chord; no such course was found, and the three adversarial cases (a toe over a slab a hair long and a hair high, over three slabs each a hair off, ending on the corner between two) close.
- Mutations: the volume check off (the rise through "beyond" is accepted); seating off (the toe ending on the corner leaves the mesh open at vertex 12).
- `mise run test` after: 1478 ok, 0 failed.
- Third re-review fix: the toe's seam is closed by construction. `ridge` collects, per joint, the region's own top vertices on the toe's written edge in order between the seated ends, and the bottom vertex under each; the profile's faces take those as the vertices of the edge they share with the toe (`toe_run`, `toe_corner`), so no search by distance decides them. `next_on_edge` stays for the profile's other edges. The interior vertex of a slab a hair off (0.127 mm from the chord at the bottom) now closes.
- Mutation: the toe run not used (the three-slab case with a hair-long, hair-high middle slab leaves the mesh open at vertex 18). `mise run test`: all checks passed.
- Fourth re-review fixes, narrowing the accepted set instead of the tolerances: (a) `ridge` now chains the very slab walls the joint removes (their outline edges, recorded as they are dropped) end to end by vertex identity, and the join is refused, by name, unless they form one chain from the toe's one seated end to the other and use every such wall; (b) a joined profile may touch no slab of its region but the ones it stands against, in a face, along a line or at a point (a gap over 0.1 mm), which replaces the coplanar-face test. The ramps fixture's rise is 3.8 m wide so that it clears east. Tests: the rise as wide as its slab, east alongside it, a far-end slab meeting the rise along a vertical edge, and a toe ending on the corner between two slabs are refusals; east 0.08 mm out of line (corners 0.113 mm apart) is refused by the chain.
- Mutations: the chain check always true (the unwelded corners are accepted); the touch margin back to an overlap allowance (the four touch refusals are accepted).
- Fifth re-review fixes: the loader refuses a profile with any two outline points (every pair) closer than 1 mm, ten times paving's 0.1 mm weld, which would merge them and fold an edge; and `pave` checks every region it builds (`closed`: each triangle edge crossed once each way, which also rules out three triangles on an edge) and refuses the course by name, "paved region of ... does not close", instead of returning a broken mesh.
- Mutations: the loader's minimum off, so the net alone refuses astra's profile (got: paved region of "west" does not close); then the net off too (the profile is accepted and the mesh is open at vertex 23). `closed` itself is asserted on a region as built, with a triangle twice and with a triangle missing.
- Sixth re-review approved; its nit: `closed` rejects a triangle with a vertex twice (a self-edge is crossed once each way). Mutation: the guard removed (a one-triangle region (0, 0, 1) is accepted as closed). `mise run test`: 1494 ok, 0 failed.

## Harvest
- [x] decision (D-7RFQ2PGYNX7YMBXQ, noted on D-PZVM2FTP3H7WUILL): a joined profile's toe runs on the slabs' own wall edges, other contact is refused, and every built region is checked closed
- [x] learning (L-45DFOMYVEHET7H7S, noted on L-CRXBWJ2RTU4MWJEA): tolerance welding failed five review rounds, construction plus a closure check held
- [x] learning: a profile joined to a region is a closed solid whose toe face is internal, so the slab's wall under the toe is dropped and the ring's edge vertices are cut at the toe's corners; a fan from the face's centre keeps cut edges free of degenerate triangles; contacts are found from the outline's vertices, since a segment's height order misses a descent's wall and a pointed toe
- [x] backlog (B-RSUB5NUEFPE6MT23): a profile bridging a region and a lone slab, or two regions, or two touching profiles, or touching a slab of its region anywhere but its toe (face, line or point), or standing on slabs whose corners at the toe do not weld, is refused at load; joining them into one region or one solid would lift the refusals
- [x] backlog (B-PPGYUJYCLSZDUCAZ): snap course vertices to a fixed grid at load so region welding needs no tolerance

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 profiles flush against a region's edge are built into its mesh; refused where they meet it otherwise
- 2026-12-16 phase execute → finalize
