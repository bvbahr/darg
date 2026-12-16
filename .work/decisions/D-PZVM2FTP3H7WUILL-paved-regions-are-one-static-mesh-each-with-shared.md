---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - placing level boxes edge to edge on a course
  - a wheel bumps or is thrown at a seam
  - changing how the course is built into bodies
refs:
  - src/paving.goose#pave
  - src/course_world.goose#region_body
  - src/tests/course_world_tests.goose#seams_are_level
  - src/tests/paving_tests.goose
---

# D-PZVM2FTP3H7WUILL Paved regions are one static mesh each with shared seam vertices

## Context
A course is authored as boxes. Box3D makes one contact per body pair and smooths an edge only between triangles of one mesh that share it, so two bodies butted at one height meet a rolling wheel as a step.

## Decision
The level boxes that meet edge to edge at one height form a paved region, built at load as one static triangle mesh whose seams share their vertices, with per-triangle materials. The boxes stay the authored source. Boxes at one height that overlap, or meet with different bottoms, are refused, as neither is one closed slab.

## Why
A 0.375 m wheel at 14 m/s is thrown 8 to 38 cm by a butt seam between bodies. A compound of hulls (143 / 96 mm), separate meshes (141 / 79 mm) and one mesh with unshared seam vertices (141 / 77 mm) all bump; one mesh with shared vertices rolls flat (0.15 mm).

## Consequences
A seam between a paved region and a hull still drops a wheel a mesh's rest offset (5 mm); a profile whose toe stands flush against a region is therefore built into its mesh, D-7RFQ2PGYNX7YMBXQ. A mesh shape takes at most 255 materials, which bounds a course's materials. Drawing and collision both come from the paving, so they cannot disagree.
