---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a test shows what a course loading past LOAD_BYTES does, at start and on a reload
  - it is decided, and recorded why, whether the course load gets a limit of its own that refuses with the limit named, leaving a reload's drive untouched
---

# task/course-past-load

## Purpose
A course that loads past its allowance fails in a known, tested way

## Scope
In: tests of a course past LOAD_BYTES at start and on a reload, built from parts the format allows; the decision on a limit of its own.
Out: raising or reshaping WORLD_MOST (D-OUFCTJOUZQIQNL2Z); a bounded arena's refusal text.

## Context & constraints
LOAD_BYTES, the generation arena (session::generation_bytes) and the reload path (session::reload, Built.build) are as the item describes. A generation's arena is about 307 MB, the course's share of its formula 4 MB.

### Origin
Promoted from backlog: B-OL3AAF6HXNKQNZLY Test what a course that loads past course_files::LOAD_BYTES does

### Why
LOAD_BYTES is an allowance in the generation arena's size, measured and not bounded, not a cap anything enforces: the course loads into the shared generation arena, so a modder's course past it takes room meant for the rest of the generation, and what then fails, and where, at start or on a reload, no test shows.

### Done-when
- a test shows what a course loading past LOAD_BYTES does, at start and on a reload
- it is decided, and recorded why, whether the course load gets a limit of its own that refuses with the limit named, leaving a reload's drive untouched

### Notes
Found in world-arenas (U-YMEUR454W3L6Z5UU); D-OUFCTJOUZQIQNL2Z is the world's side.


## Next
Review of the three tests and D-QCF22HR2Z5LSFFAQ, then finalize.

## Evidence
- A test shows what a course past LOAD_BYTES does, at start and on a reload: src/assets/course_load_test.pmr. A course of two more parts (4132 elements) needs more than LOAD_BYTES to load and opens at start and on a reload; the most parts the format allows (24 more, 48132 elements) loads in about 50 MB, held to a quarter of generation_bytes (about 307 MB), and its world asks 22 MB of the 16 MB kept, so start and reload alike are refused "the course's world and the rig need N bytes, more than the 16777216 the program keeps for a generation's world, a limit of the program (session::WORLD_MOST) ...", the reload leaving world, ticks and the car's pose as they were.
- Decided and recorded: D-QCF22HR2Z5LSFFAQ, no limit of its own.
- mise run check clean; mise run test 960 passed, 0 failed; mise run fmt run. No smoke: nothing drawn or read at start changed.

## Harvest
- [ ] learning: loaded in an arena of LOAD_BYTES, a course past it is refused as "course: big4.json: json is not JSON: JSON does not fit in the allocator at byte 0", naming no limit; a fixture arena smaller than the course panics "allocation of N bytes failed: course is full". Only tests load in a bounded arena.
- [ ] learning: paving_bytes is quadratic in the course's pavable slabs: 16000 spaced slabs take about 20 s to ask world_fits, 48000 over 3 minutes, before the course is refused; tall boxes (not pavable) keep it fast.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 tests of a course past LOAD_BYTES at start and on a reload; decided no limit of its own (D-QCF22HR2Z5LSFFAQ)
