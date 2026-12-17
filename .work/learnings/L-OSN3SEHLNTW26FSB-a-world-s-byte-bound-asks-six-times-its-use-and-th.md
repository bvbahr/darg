---
date: 2026-12-17
read_if:
  - you size a world arena or raise a course limit
refs:
  - src/drive/session.pmr#world_need
---

# L-OSN3SEHLNTW26FSB A world's byte bound asks six times its use, and the course format does not bound it

## Observation
A generation's world arena holds only pomar's side of the world (bodies, target paths, paved meshes); Box3D keeps its own memory. The bound world_bytes asks about six times what a build uses. The course format's element limits do not bound it: a part's targets and waypoints alone can ask more than the cap, and the paving bound grows with a slab's neighbours.

## Why it matters
The cap is held by the TooBig guard, not by the format, and the guard's test runs on an assembled course that bypasses the loader's document size limit; whether loadable content reaches the guard on a reload is untested. The sixfold slack is where to look first if the cap ever binds.
