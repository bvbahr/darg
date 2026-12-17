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
LOAD_BYTES, the generation arena (session::generation_bytes) and the reload path (session::reload, Built.build) are as the item describes. A generation's arena was about 307 MB, the course's share of its formula 4 MB.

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
Review round 4, then finalize.

## Evidence
owner: raise LOAD_MOST (sheet pomar-course-load, 2026-12-17). LOAD_MOST is 1 GiB, the estimate not tightened; the comment on LOAD_MOST says why.

Round 1 found that round 0's claim, no course the format allows can fill the arena, rested on one fixture. It is withdrawn: the load refuses at an estimate of its own (D-QCF22HR2Z5LSFFAQ). Round 2 found the estimate itself had a counterexample (a document is read into a buffer of the most a document may be whatever its length; the override's merged document was unbounded) and corrected the accounting. Round 3 found a legal surfaces document that loaded at start and failed `-print-tuning` (the encoder writes `\b` and `\f` as six bytes), and routes, copies, the material ids, the paths and the merge left out of the accounting.

What would disprove each claim, written before measuring:
- A start and `-print-tuning` read one document: a surfaces document of 130 starts whose notes are 80 `\b` escapes each (legal, under a document's limit as written) that loads at start and is refused by a print. Disproved for round 2: the print said "surfaces.json is longer than 65536 bytes" (the snapshot re-encoded the text); the test is test_a_surfaces_document_the_encoder_writes_longer_loads_at_start_and_in_a_print_alike, which passes now that the source keeps the text in effect.
- The checks of a route are within what the estimate charges for them: a colliding ping-pong target of 64 waypoints, a hull of 128 points or a box, whose checks, run alone in a fresh arena, take more than route_bytes says.
- The path a document is read under follows the folder's length: a read from a folder 127 bytes longer grows more than the estimate does.
- The estimate (course_files::bytes) bounds a load: a legal course whose load peak is above it (disproved for the round 1 estimate, 2382704 bytes against 1743574 for the 32 shortest parts).
- Each term of the estimate: the smallest case that takes it takes more than the term says (a read of a short document, the assembly of the shortest course, a box's corners).
- A document the override leaves may be longer than a document may be, read without a refusal.
- A start and a print account the course alike across spaces, at the part before the one that crosses and at it.
- The guard fires where the estimate says: a refusal naming another part than the first the summed parts cross at, or a prefix before it refused.
- The guard keeps a load within the arena (most_bytes): a course whose load, run in an arena of exactly most_bytes(folder.len()), panics for room.
- The part bound: a part the limits allow that is more than LOAD_MOST.

Derivations (no figure taken from a measurement): READ_BYTES is the buffer documents::read_document asks for, reader::DOCUMENT_MOST + 1 and an alignment, per document read; the paths are 4 times the course-relative and the full path of the document and an alignment each, by the folder's real length as content_files::bytes counts it. A document's text costs 4 reads and parses of reader::READ_PER_BYTE a byte plus a Vec3 a byte for hull points; the surfaces are charged as a document of the most bytes. Each record is 8 times its sizeof plus an id and a map key and origin, quadrupled for fmt's and the map's growth; waypoints 4 times their size; the corners of a body's shape 4 times eight points and an alignment; Placement.copies 4 times a Str and three f32 for each body; a material's place among the ids 4 Str; the assembly 4 times the capacities assemble.pmr gives its arrays, and 656 map slots. A route's checks, by target, with W waypoints: 2W legs and as many turns, two facings a leg with a path each (and eight corners each for a box), and for a target that collides, one set of corners (a box) and one path per point of its shape per turn; so a target takes 2W legs and turns, 2W(2 + points) paths, and 3 times 2W corners if a box; the targets a document of the most bytes holds are bounded by the least text of a target's waypoints and points (WAYPOINT_TEXT_LEAST, POINT_TEXT_LEAST), as is done in Held.of_most_part. The override's merge: the merged text written by fmt (24 bytes a value at most, doubled), over half as many values as bytes, 4 times for fmt's doubling, and the paths of values at most 80 bytes (the deepest legal surfaces path), twice for the base and the override, 4 times; this bound holds for legal surfaces documents only. Worst part: Held.of_most_part, from the document limit, MAX_ELEMENTS and WAYPOINTS_MOST. LOAD_MOST is the owner's budget of address space, not a measure. The part bound is not a chosen figure: a part is read whole before the guard sees it, so it must not alone be more than LOAD_MOST, and a course's share of a generation is at most twice that.

Tests: src/loader/course_files_test.pmr (the estimate against the load of 24 added parts of the most elements, of the most elements and markers, of 5 parts of documents filled with records, of 3 parts of dense colliding ping-pong routes, of 24 valid parts padded with spaces, and of the most parts each as short as one can be, each course counted from the parts as the content parses them in Held.in_folder; the checks of one dense route, a hull and a box, measured by themselves; the paths following the folder's length; each term of the estimate on its smallest case; the override leaving a document past the limit refused naming it, its peak within the estimate; a start and a print alike across spaces, at the part before the one that crosses and at it; the refusal naming the part that crosses, which crossing_part finds by summing the parts, and the prefix before it loading; the part bound) and src/assets/session_test.pmr (past LOAD_BYTES opens at start and on a reload; world refusal and load refusal, each at start and on a reload that follows driving, compared with the whole `same`). crossing_part shares Held.with, charged_text and bytes with the load, so it tests where the guard fires and is not independent evidence of the accounting; the independent evidence is each estimate test, which compares the arena's peak with the estimate. The peak assertion inside an arena of most_bytes is not independent evidence of the bound either: a load that took more than most_bytes would panic for room there, which is the same claim as the estimate's.

Measured, estimate against the peak (examples, not guarantees): 24 parts of the most elements, 47147656 of 298358746; 24 of elements and markers (48132 elements, 48225 markers), 97590432 of 437055514; 5 parts of records, 6685472 of 318382947; 3 parts of dense colliding ping-pong routes (42 targets), 17433952 of 374290125; 24 valid parts padded with spaces to the document limit, 2955232 of 975468382 (admitted: under LOAD_MOST); the 32 shortest parts, 2382704 of 126937688. The checks of one route alone: a hull of 128 points 545440 of 5737472 (the estimate charges a path for every point at every turn; about half lie in a turn's arc, so it is loose by design); a box 97888 of 699392. The crowded override refused in the merge, 1839548 of 148937452. The estimate is several times the peak everywhere, because it assumes the worst of each term; the route, copies, ids and merge terms are charged by derivation and are not shown tight by any course here.

One measured refusal: 24 added parts of documents filled with every kind of record, repeated elements and markers besides (oversize_fixture::Kind.Everything), refused at big21.json: "course: reading big21.json brings the course's parts to 1102718720 bytes of load at most, more than the 1073741824 a course may take (course_files::LOAD_MOST)", and the 21 parts before it load. That is one refusal measured, not the least or the most a course may have: valid parts padded with spaces to the limit, 24 of them, are admitted (975468382).

Sixteen was never the most admitted parts of elements and markers: at 1 GiB the course of 24 added parts is admitted, 437 MB estimated.

Arena: the part that can cross takes 281914790 at most (for a folder of 7 bytes, "content"), so the course's share of a generation (most_bytes) is 1355656614 (LOAD_MOST 1073741824 and that), against 4194304 before this task; a generation is about 1.66 GB of address space (from about 307 MB; 635 MB at 256 MiB), two of them about 3.3 GB, reserved lazily; a large admitted course can take more real memory and load time.

Mutations, each put in, the named assertion seen to fail, and taken out (this round; the round 2 term mutations of READ_BYTES, ASSEMBLED_BYTES, CORNERS_BYTES, charged_text and within were not rerun, their terms and tests are as they were):
- route_bytes returning zero: test_the_checks_of_one_dense_route_take_what_the_estimate_charges_for_them, "the checks of the route of a hull took 545440 bytes, more than the 0 the estimate says".
- path_bytes using a folder length of 8 instead of the real one: test_the_path_a_document_is_read_under_follows_the_length_of_its_folder, "reading grew by 396 for a folder 127 bytes longer, the estimate by 0".
- the guard at half LOAD_MOST: the refusal test (refused at big8.json, expected big21.json), the padded test (refused at big11.json), the prefix test ("21 parts of the course before big21.json" refused) and the alike test ("at start, with 21 added parts") failed.
- reader::DOCUMENT_MOST x8: test_the_part_that_can_take_the_load_past_its_limit_is_no_more_than_the_load_may_take, "the format's limits let a part take 2078054822 bytes, more than the 1073741824".
- the snapshot re-encoding the text (the round 2 state) is the disproof above, not a separate mutation.
Not shown by any mutation: the copies, material-id and merge terms (no fixture here takes within a factor of ten of them, so zeroing one fails nothing); and the narrower claim that MAX_ELEMENTS x2 and WAYPOINTS_MOST x10 do not fail the part-bound test, which shows only that the part the limits allow is no more than LOAD_MOST.

Run: mise run check clean; mise run test 977 passed, 0 failed; fmt run. The vehicle sources were fetched in this run: no "skipped" line was printed, so the integration tests ran. No smoke: nothing drawn or read at start changed.

## Harvest
- [ ] backlog: B-A6H54NXFT2Z7OUNJ, world_fits is quadratic in a course's pavable slabs (recorded).
- [ ] backlog: the override merge (content/override.pmr) formats a path eagerly for every node, so its cost is bounded (MERGE_BYTES) only for legal surfaces documents; a malformed document can make it quadratic in its depth before the parse refuses it.
- [ ] learning: pomar's encoder writes `\b` and `\f` as six-byte `\u` escapes, so a document that is within a document's limit as written can be longer re-encoded; the tuning source hands the text in effect over, never an encoding of it.
- [ ] learning: loaded in an arena of LOAD_BYTES, a course past it is refused as "json is not JSON: JSON does not fit in the allocator at byte 0", naming no limit, and a fixture arena smaller than the course panics "allocation of N bytes failed: course is full"; the load's own limit now keeps the game out of both (not asserted).

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 tests of a course past LOAD_BYTES at start and on a reload; decided a limit of its own (D-QCF22HR2Z5LSFFAQ); LOAD_MOST 1 GiB by the owner's call
