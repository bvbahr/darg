---
date: 2026-12-16
read_if:
  - you bind or destroy a Box3D mesh or hull
  - you raise or read a hull limit
  - you create a world and read its standard output
refs:
  - physics/box3d.pmr#MeshDef
  - physics/box3d.pmr#HullData
  - src/sim/physics_world.pmr#PhysicsWorld.create
  - src/sim/course_build.pmr#unaccepted
---

# L-YA2VGQBOUNMWO54Z Box3D's mesh data outlives its world, its edge count counts half-edges, and it logs to printf

## Observation
- A mesh shape keeps referring to its b3MeshData, so the data is destroyed after the world, never before. b3MeshDef mirrors in order, and the binding's layout test checks every offset.
- b3HullData.edgeCount counts half-edges, so the limit of 128 edges is an edgeCount of 256; the build compares with twice the limit and reports half. A 24-sided prism (48 vertices, 26 faces, 72 edges) builds.
- Box3D logs through printf by default, from hull building (a hull past a limit) and from the ray cast (a sphere's fraction overshoot). The log function has to be installed before the first world, and it routes to the diagnostic sink so nothing reaches standard output.

## Why it matters
Each is a trap with no error at the call: a mesh destroyed early leaves a dangling reference, an edge limit read as edges refuses valid hulls or admits ones past it, and a stray printf reaches a stream a program may be reading. The routed log is the printing exception in toolchain/sim-std.txt.
