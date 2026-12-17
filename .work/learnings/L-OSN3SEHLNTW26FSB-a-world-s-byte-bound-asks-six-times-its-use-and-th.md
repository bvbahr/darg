---
date: 2026-12-17
read_if:
  - you size a world arena or raise a course limit
refs:
  - src/drive/session.pmr#world_need
---

# L-OSN3SEHLNTW26FSB A world's byte bound asked six times its use on the stress course, and the course format does not bound it

## Observation
A generation's world arena holds only pomar's side of the world (bodies, target paths, paved meshes); Box3D keeps its own memory. On the synthetic stress course the bound world_bytes asked about six times what the build used; that ratio is the fixture's, not a property of the bound, and another course's may differ. The course format's element limits do not bound it: a part's targets and waypoints alone can ask more than the cap, and the paving bound grows with a slab's neighbours.

## Why it matters
The cap is held by the TooBig guard, not by the format, and the guard's test runs on an assembled course that bypasses the loader's document size limit; that loadable content reaches the guard, at start and on a reload, assets/course_load_test shows (D-QCF22HR2Z5LSFFAQ). The bound's slack is where to look first if the cap ever binds.
