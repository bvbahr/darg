---
created: 2026-12-17
---

# B-SZM7FZ2AROASSWLD Paving's build scans (regions_of, laid_tops, lined, agree) are quadratic in a course's slabs

## Why
TODO: the need or problem, and who has it.

## Done-when
- regions_of, laid_tops, lined and agree in sim/paving take time linear (or near it) in a course's slabs, so a course that world_fits accepts at the most slabs the format allows is built without a stall, at start and on a reload
- a test over legal courses with many slabs holds the work of building to that bound and fails when it is quadratic again

## Notes
TODO
