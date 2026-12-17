---
date: 2026-12-17
read_if:
  - you change how world_fits decides a course
  - you raise a course limit
refs:
  - src/sim/box_index.pmr#touching
  - src/content/course/course.pmr#MAX_EXTENT
  - src/sim/paving.pmr#paving_bytes
---

# L-LNGC2JZKVNHY4MSG A course the format allows has 64000 slabs a hand apart or heaped, so only an index and a budget of looks bound deciding it

## Observation
The course format's own limits (64000 elements, a 500 m extent, slabs as small as 0.2 m) allow 64000 slabs spaced a hand apart, and an estimate of 66 MB for them, so refusing a course by its bytes alone still costs the scan that finds the slabs beside each slab. Deciding at linear cost needs a spatial index. Slabs lying on top of each other (a heap) make the questions quadratic by themselves, whatever the index: each slab has all the others beside it. A budget of looks bounds that; a cap on a region's slabs does not, which round 2 of the unit tried and dropped with the pivot.

## Why it matters
A scan that is quadratic in a legal course stalls a start and a reload alike, before any refusal. A bound on the cost of deciding must hold for the layouts the format allows, not for the courses the repo ships, which ask 6 to 88 looks an element.
