---
date: 2026-12-17
read_if:
  - you write or bound a spatial query
  - you change the looks budget of paving
refs:
  - src/sim/box_index.pmr#touching
  - src/sim/paving.pmr#LOOKS_PER_ELEMENT
---

# L-VHAQ3S47CXUGHRGW A filter after a spatial query bounds nothing, and a bound on an index must count the looks that find nothing

## Observation
A filter applied after a spatial query is no bound on the query: slabs on the same ground at heights a hair apart passed every slab to the filter, so the height is an axis of the index and the tree prunes by it. A cap that counts what a filter lets through does not advance on what the filter throws away. A bound on what an index looks at also has to count the looks that find nothing: two groups of slabs, one whose leaf boxes cover the other's slabs, ask every leaf and find none, and a count of what is found alone sees none of that work.

## Why it matters
Each of these gave a legal course that was quadratic or took about 1e9 looks while every counter the first design kept stayed small. Count at the point of the visit, found or not, and stop the query there.
