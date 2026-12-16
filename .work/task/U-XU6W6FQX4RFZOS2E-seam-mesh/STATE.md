---
phase: execute
parent: U-4I7722ARMW3ULA7G
owner:
  - agent (Opus coder)
  - lead review
created: 2026-12-16
success_criteria:
  - Each paved region of the shipped course is built as one conforming Box3D mesh (shared vertices, T-junctions cut) with a surface per triangle, and a decision superseding D-DD5YX23AM4W3IDTS records it (the owner approved the supersede on drive-calls/pomar-s3-ground)
  - Every one of the course's 23 seams is crossed by the rolling wheel-sized sphere within 3 mm; the three narrow-lane seams take their baseline from a flat seamless slab of the same material
  - Start checks, census, friction probes and the drawing still pass on the shipped course (tests, tools/smoke and a captured frame compared with the one before)
  - The pull request into pomar is merged after an astra review
---

# task/seam-mesh

## Purpose
Butted boxes throw a wheel at 20 of the course's seams; one conforming mesh per paved region removes the internal
edges, so the seam criterion of DESIGN section 4 can pass without relaxing it.

## Scope
In: the build of the paved regions as meshes, the binding's reads of a built mesh, the census, start checks, queries
and probes on the mesh, the seam test on all 23 seams (the lane seams baselined on a seamless slab), the decision
superseding D-DD5YX23AM4W3IDTS.
Out: the drawing (stays drawn from the content's points), content changes, hull or ground-layer meshing beyond what
the seams join.

## Context & constraints
The spike (sim/mesh_slabs, sim/probes_test) showed a welded mesh carries the ball within 0.04 mm where two boxes
throw it 261 mm, and that an uncut T-junction throws it as boxes do. Box3D mesh triangles are one-sided, reordered by
the tree, and collide with static bodies only. The world arena is sized ahead by course_build::world_bytes.

## Next
- the paving module (regions joined by seams, a fan per slab cut at every region corner on its edges, outline walls)
- the region meshes in course_build and course_world; the census, start checks and probes on them
- the seam test on all 23 seams; the decision; the before/after frames

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 the binding mirrors b3MeshData whole and reads a built mesh's vertices, triangles and material indices (physics/box3d.sh test: 83 passed)
