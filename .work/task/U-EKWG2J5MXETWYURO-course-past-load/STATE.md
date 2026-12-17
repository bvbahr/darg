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
Review round 3 (the owner's decision on admitting a legal course on its estimate is open), then finalize.

## Evidence
Round 1 found that round 0's claim, no course the format allows can fill the arena, rested on one fixture. It is withdrawn: the load refuses at an estimate of its own (D-QCF22HR2Z5LSFFAQ). Round 2 found the estimate itself had a counterexample (a document is read into a buffer of the most a document may be whatever its length; the override's merged document was unbounded) and corrected the accounting.

What would disprove each claim, written before measuring:
- The estimate (course_files::bytes) bounds a load: a legal course whose load peak is above it. Disproved for the round 1 estimate: 32 parts, the shortest the format allows (tiny fixture), took 2382704 bytes against 1743574 estimated (the 33 buffers alone, 2162721).
- Each term of the estimate: the smallest case that takes it takes more than the term says (a read of a short document against READ_BYTES; the assembly of the shortest course against ASSEMBLED_BYTES; a box's corners against CORNERS_BYTES).
- A document the override leaves may be longer than a document may be: an override of a document within the limit that leaves a document past it, read without a refusal.
- A start and `-print-tuning` are accounted alike: a course whose surfaces have spaces, refused by one and not the other at the part before and at the part that crosses.
- The guard fires where the estimate says: a refusal that names another part than the first the summed parts cross at, or a prefix before it refused.
- The guard keeps a load within the arena (most_bytes): a course whose load, run in an arena of exactly most_bytes(), panics for room.
- The part bound: a part the limits allow that is more than LOAD_MOST.

Derivations (no figure taken from a measurement): READ_BYTES is the path (4 x 256) and the buffer documents::read_document asks for, reader::DOCUMENT_MOST + 1 and an alignment, per document read (std/os_unix.pmr keeps the capacity). A document's text costs 4 reads and parses of reader::READ_PER_BYTE a byte (as content_files::bytes counts) plus a Vec3 a byte for hull points; the surfaces, which the override rewrites and the snapshot re-encodes, are charged as a document of the most bytes, as the base, its parse, the merge and the merged text, which tuning_source::within holds to the limit; so a start and a print charge them alike. Each record is 8 times its sizeof (a growing array keeps at most twice its end, which is at most twice its length; once in the part, once in the course) plus an id and a map key and origin, quadrupled for fmt's and the map's growth; waypoints 4 times their size; the corners of a body's shape 4 times eight points and an alignment; the assembly 4 times the capacities assemble.pmr gives its arrays, and 656 map slots (its maps' capacities). Worst part: Held.of_most_part, from the document limit and MAX_ELEMENTS, WAYPOINTS_MOST. LOAD_MOST 256 MB is a budget of address space, not a measure, and its admission policy is the owner's. The part bound is not a chosen figure: a part is read whole before the guard sees it, so it must not alone be more than LOAD_MOST, and a course's share of a generation is at most twice that.

Tests: src/loader/course_files_test.pmr (the estimate against the load of the most elements, the most elements and markers (16 parts, the most the estimate admits), documents filled with records and the most parts each as short as one can be, from format constants in src/loader/oversize_fixture.pmr; each term of the estimate measured on its smallest case; the override leaving a document past the limit refused naming it; a start and a print of the tuning alike across spaces, at the part before the one that crosses and at it; the refusal naming the part that crosses, which crossing_part finds by summing the parts as the content parses them, and the prefix before it loading; documents of spaces refused; the part bound) and src/assets/session_test.pmr (past LOAD_BYTES opens at start and on a reload; world refusal and load refusal, each at start and on a reload that follows driving, compared with the whole `same`, wheel poses included). Measured examples, not guarantees (peak of estimate): 48132 elements 47 MB of 205 MB; 32132 elements with 32225 markers 55 of 245; records-filled documents 7 of 227; the most short parts 2.4 of 39. The Records course crosses at big6.json; documents of spaces cross at big6.json too: 504924 bytes of text in 16 documents, which is the smallest text of legal documents measured to be refused.

Arena: the part that can cross takes 63913550 at most, so the course's share of a generation (most_bytes) is 332349006 (LOAD_MOST 268435456 and that), against 4194304 before; a generation is about 635 MB of address space, from about 307 MB, two of them about 1.27 GB, reserved lazily.

Mutations, each put in, the named assertion seen to fail (and only it), and taken out:
- READ_BYTES without the buffer: test_reading_a_short_document_takes_the_buffer_of_the_most_a_document_may_be, "a read of 169 bytes took 65665, more than the 1089 the estimate says".
- ASSEMBLED_BYTES at one times the arrays and no maps: test_the_assembly_of_the_shortest_course_takes_no_more_than_it_starts_as, "assembling took 127080, more than the 62528".
- CORNERS_BYTES at four points: test_the_check_of_a_box_takes_no_more_than_its_corners_say, "took 96, more than the 48".
- charged_text charging the surfaces by their text: test_a_start_and_a_print_of_the_tuning_account_for_the_course_alike_whatever_its_spaces, "at start, with 7 added parts" (refused at start, not in the print).
- tuning_source::within without its check: test_a_document_the_override_leaves_longer_than_a_document_may_be_is_refused, "a surfaces document longer than a document may be was read".
- the guard at half LOAD_MOST: the refusal test (named big2.json, not big6.json), the prefix test ("6 parts of the course before big6.json" refused), the three estimate tests and the alike test failed.
- reader::DOCUMENT_MOST x8: test_the_part_that_can_take_the_load_past_its_limit_is_no_more_than_the_load_may_take, "the format's limits let a part take 305217102 bytes, more than the 268435456".
Narrower claim, stated as what was run: MAX_ELEMENTS x2 and WAYPOINTS_MOST x10 do not fail that test, in round 1 or now. The test shows only that the part the limits allow is no more than LOAD_MOST and that a longer document would fail it; it does not show that the record limits matter to it.
Run: mise run check clean; mise run test 973 passed, 0 failed; fmt run. The vehicle sources were fetched in this run: no "skipped" line was printed, so the three integration tests ran. No smoke: nothing drawn or read at start changed.

## Harvest
- [ ] backlog: B-A6H54NXFT2Z7OUNJ, world_fits is quadratic in a course's pavable slabs (recorded).
- [ ] learning: loaded in an arena of LOAD_BYTES, a course past it is refused as "json is not JSON: JSON does not fit in the allocator at byte 0", naming no limit, and a fixture arena smaller than the course panics "allocation of N bytes failed: course is full"; the load's own limit now keeps the game out of both (not asserted).

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 tests of a course past LOAD_BYTES at start and on a reload; decided no limit of its own (D-QCF22HR2Z5LSFFAQ)
