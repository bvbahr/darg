---
status: accepted
date: 2026-12-17
read_if:
  - you change the stage's arenas or what Stage.build allocates
  - an arena near cap in the exit report
refs:
  - src/stage/stage.pmr#room_for
---

# D-E6FINCXVTIV2VRQN The stage's arenas get a quarter over their byte formulas, and the tests hold them to the formulas

## Context
The stage's kept and meshes arenas are sized by byte formulas (kept_bytes, build_bytes) that scale with the vehicle and the course. Used to 84 and 88 percent of them, they sat near the exit report's flag, and backlog item B-B5HVADBJDAYJSOUK asked for a measure or a stated margin.

## Decision
The program caps each at room_for(formula), a quarter over the formula. The tests build the stage in arenas capped at the formula itself.

## Why
An arena's cap only reserves address space, so room costs nothing until touched. With the tests at the formula and the program a quarter over, a formula that undercounts fails a test while the program still runs, and a use right at the formula stands at the report's 80 percent flag rather than over it. A quarter over the formula, not over a dry-run measure, because a hull's exact triangle count needs the hull built; pomar's runtime recommends the same quarter over reach.

## Consequences
A change to what Stage.build allocates that the formulas do not count fails the formula-capped tests once it takes a tested load past its formula; one small enough to fit the formulas' slack passes unseen, and the program's quarter of room is what then holds it.
