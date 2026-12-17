---
status: accepted
date: 2026-12-17
read_if:
  - you size a reload generation's world or change WORLD_MOST
  - a course is refused as too big on a reload
refs:
  - src/drive/session.pmr#WORLD_MOST
  - src/drive/session.pmr#world_fits
---

# D-OUFCTJOUZQIQNL2Z A reload generation keeps a fixed world cap, shown enough for today's needs

## Context
Pomar arenas cannot be destroyed or grown, so each reload generation is a fixed arena, and its world takes at most WORLD_MOST; a course asking more is refused, on a reload and at start alike, so a restart does not take it either. Backlog item B-55B2NQVDXTQLYWYR asked whether a generation's world should take what its course needs instead.

## Decision
A generation keeps its fixed world cap. No course size is planned, so the cap is shown enough for today's needs only: the shipped course, and a synthetic stress course that asks a third of the cap at most.

## Why
A world arena sized per course would be made at each reload and kept for good, since an arena is never freed; a fixed cap costs only address space until it is touched. The stress test fails if the world's byte estimate grows past a third of the cap for its fixed course, so a change to what a world keeps per element is caught in the tests; a course that grows in content is not, and meets the refusal instead.

## Consequences
Revisit when S5c's props or milestone 2's ground change what a world holds; raising the cap is then the first move, not per-course arenas.
