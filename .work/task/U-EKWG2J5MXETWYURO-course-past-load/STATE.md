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
Review round 2, then finalize.

## Evidence
Round 1 found that round 0's claim, no course the format allows can fill the arena, rested on one fixture. It is withdrawn: the load now refuses at an estimate of its own (D-QCF22HR2Z5LSFFAQ).

What would disprove each claim, written before measuring:
- The estimate (course_files::bytes) bounds a load: a legal course whose load peak is above it.
- The guard keeps a load within the arena (most_bytes): a course whose load, run in an arena of exactly most_bytes(), panics for room, or is not refused at the part that passes LOAD_MOST.
- The part budget: a rise of a format limit that leaves most_part's estimate under the budget.

Derivations (no figure taken from a measurement): parse and read text through the source with an override, 4 reads of reader::READ_PER_BYTE a byte (as content_files::bytes counts), plus a Vec3 a byte for hull points; each record 8 times its sizeof (a growing array keeps at most twice its end, which is at most twice its length; once in the part, once in the course) plus an id and a map key and origin, quadrupled for fmt's and the map's growth; waypoints 4 times their size. Worst part: Held.of_most_part, from the document limit and MAX_ELEMENTS, WAYPOINTS_MOST. LOAD_MOST 256 MB and the part budget 96 MB are agreed budgets of address space, not measures; the owner's to judge.

Tests: src/loader/course_files_test.pmr (estimate against the load of the most elements, the most elements and markers, and documents filled with records, from format constants in src/loader/oversize_fixture.pmr; a refusal in an arena of exactly most_bytes(); the part budget) and src/assets/session_test.pmr (past LOAD_BYTES opens at start and on a reload; world refusal and load refusal, each at start and on a reload that follows driving, compared with the whole `same`, wheel poses included). Measured examples, not guarantees: 48132 elements took 47 MB of 138 MB estimated; with 48225 markers 98 of 240; records-filled documents 7 of 191.

Mutations, each put in, the named assertion seen to fail, and taken out:
- bytes() leaving the records out: test_the_estimate_holds_for_a_course_of_the_most_elements_and_markers_the_format_allows failed, "loading took 97590432 bytes, more than the 72122579 the estimate says".
- the guard raised tenfold: test_a_course_that_takes_the_load_past_what_a_course_may_is_refused_naming_the_limit_within_its_arena failed, "a course of parts of the most text was loaded", and the session test of the load refusal failed on the refusal text it expected.
- reader::DOCUMENT_MOST x4: test_the_part_that_can_take_the_load_past_its_limit_is_within_its_budget failed, "the format's limits let a part take 162683149 bytes" over 100663296. (MAX_ELEMENTS x2 and WAYPOINTS_MOST x10 do not: the text's parse dominates the part's bound, which is why the budget is held on the document limit.)
Run: mise run check clean; mise run test 965 passed, 0 failed; fmt run. The vehicle sources were fetched in this run: no "skipped" line was printed, so the three integration tests ran. No smoke: nothing drawn or read at start changed.

## Harvest
- [ ] backlog: B-A6H54NXFT2Z7OUNJ, world_fits is quadratic in a course's pavable slabs (recorded).
- [ ] learning: loaded in an arena of LOAD_BYTES, a course past it is refused as "json is not JSON: JSON does not fit in the allocator at byte 0", naming no limit, and a fixture arena smaller than the course panics "allocation of N bytes failed: course is full"; the load's own limit now keeps the game out of both (not asserted).

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 tests of a course past LOAD_BYTES at start and on a reload; decided no limit of its own (D-QCF22HR2Z5LSFFAQ)
