---
phase: execute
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
Out: a profile that meets only a lone slab (hull to hull, 0.4 mm, as the shipped jumps); a profile joining two regions into one.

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
Draft PR open for review; the unit closes at finalize after the merge.

## Evidence
- Drop of a wheel at 14 m/s from the lanes fixture's dry lane onto the lane kicker's toe (a 2 m wide kicker on a 4 m lane): 5.49 mm before, 0.55 mm after (bound 3 mm).
- `mise run test`: 1442 ok, 0 failed (1435 ok and 1 failed before); `mise run check` passes.
- Mutations, each failing the named assertion: the walls under the joined face left in (the lanes' region is not closed, at vertex 28); the bottom check loosened to 1 m ("a profile's face is not as thick as the region"); the vertical check loosened to 1 m ("is not vertical"); the coverage check loosened to 10 m ("hangs over the region's edge"); the join not made (the roll drops 5.49 mm, and the lane kicker is not in the region); the profile's level faces left out of the area sums (bottoms 852 m2, not 840).

## Harvest
- [ ] learning: a profile joined to a region is a closed solid whose toe face is internal, so the slab's wall under the toe is dropped and the ring's edge vertices are cut at the toe's corners; a fan from the face's centre keeps cut edges free of degenerate triangles
- [ ] backlog: a profile that meets two regions, or a lone slab and a region, is refused or left a hull; joining it into one region would merge them

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 profiles flush against a region's edge are built into its mesh; refused where they meet it otherwise
