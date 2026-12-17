---
status: accepted
importance: structural
date: 2026-12-17
read_if:
  - you change how paving finds the slabs beside a slab
  - you change LOOKS_PER_ELEMENT or what a refusal of a course says
  - a course is refused as too tangled
refs:
  - src/sim/paving.pmr#LOOKS_PER_ELEMENT
  - src/sim/paving.pmr#Tangled
  - src/sim/box_index.pmr#touching
---

# D-NZOV4UG4E3VEQAXK A course that needs more than 512 looks an element to find what is beside each slab is refused as too tangled to check

## Context
world_fits had to decide a course of up to 64000 elements at a cost linear (or near it) in them, and the cost of finding the slabs beside each slab depends on how the course is laid out.

## Decision
A course whose slabs take more than LOOKS_PER_ELEMENT (512) looks an element to find what is beside each is refused as too tangled to check (paving::Tangled, carried to the caller by paving_bytes, world_bytes, world_need and world_fits), in place of an exact general bound. The looks are counted over every visit of every query, those that find nothing too, and the query stops at the first look past the budget, so the whole cost is O(n log n).

## Why
No layout-free count bounds the index: a run of the Z-order curve that crosses a large boundary has a box that is a strip, so what a query looks at is not a function of the number of slabs. The exact general bounds tried (a cap at the most slabs less one with a charge of the most corners) either left a legal course quadratic (two groups whose leaf boxes cover each other's slabs) or lost fit (two hubs of 255 spaced slabs, which fit). A count that was not made is never given as an estimate.

## Consequences
The loss of fit is real, and the success criterion permits it: a course that needs more looks than the budget is refused though its bytes might fit. The repo's courses ask 6 to 88 an element and the accepted layouts 166 at most, against 512, which is 4 times the worst the repo ships. The stacked decks of 8 by 100 (267 an element) are a stress case that world_fits refuses for its bytes, so the budget does not rest on them. Raise the multiplier only after the work cost of the largest course (2^27 visits, so 2048 an element at most) is checked again. Offline orthogonal range counting would give exact polylogarithmic bounds at a large cost in code and scratch accounting; bounded refusal is the engineering trade, not the only bounded option. Several units rest on the budget (the later scans of paving, the generation's scratch).
