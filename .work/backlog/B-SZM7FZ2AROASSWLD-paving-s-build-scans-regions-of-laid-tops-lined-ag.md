---
created: 2026-12-17
---

# B-SZM7FZ2AROASSWLD Paving's build scans (regions_of, laid_tops, lined, agree) are quadratic in a course's slabs

## Why
world_fits now decides a course in bounded work, but building the course it accepts is still quadratic: regions_of tries every pair of elements, with Plan.of in its inner loop. A course of 16000 spaced slabs is accepted and then stalls at build, at start and on a reload. regions_of can ask box_index, as world_fits does.

## Done-when
- regions_of, laid_tops, lined and agree in sim/paving take time linear (or near it) in a course's slabs, so a course that world_fits accepts at the most slabs the format allows is built without a stall, at start and on a reload
- a test over legal courses with many slabs holds the work of building to that bound and fails when it is quadratic again

## Notes
From world-fits-linear (U-KYRPHZH3RL4COOIR); see D-NZOV4UG4E3VEQAXK.
