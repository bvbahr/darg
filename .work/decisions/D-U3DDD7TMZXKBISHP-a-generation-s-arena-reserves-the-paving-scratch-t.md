---
status: accepted
date: 2026-12-17
read_if:
  - you change the size of a generation's arena
  - you change what the paving index keeps for an element
refs:
  - src/drive/session.pmr#SCRATCH_MOST
  - src/sim/paving.pmr#paving_scratch
  - src/drive/session.pmr#world_fits
---

# D-U3DDD7TMZXKBISHP A generation's arena reserves the paving scratch that deciding whether a course fits takes

## Context
A generation's arena is fixed and never gives memory back, and deciding whether a course's world fits (world_fits, world_need, world_bytes) builds an index over its slabs, which takes memory of its own.

## Decision
A generation's arena also reserves the paving scratch of the most elements a course may have (about 6 MB), and world_fits, world_need and world_bytes take that scratch allocator.

## Why
The scratch has to come from somewhere that outlives no question and costs nothing at the next one; reserving it once in the generation keeps the decision off the world's own cap (WORLD_MOST) and makes the peak a figure the tests hold to paving_scratch.

## Consequences
A change to what the index keeps for each element changes paving_scratch, and the generation's size follows it.
