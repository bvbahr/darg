---
phase: finalize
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
Review round 6, then finalize.

## Evidence
owner: raise LOAD_MOST (sheet pomar-course-load, 2026-12-17). LOAD_MOST is 1 GiB, the estimate not tightened; the comment on LOAD_MOST says why.

Round 1 found that round 0's claim, no course the format allows can fill the arena, rested on one fixture. It is withdrawn: the load refuses at an estimate of its own (D-QCF22HR2Z5LSFFAQ). Round 2 found the estimate itself had a counterexample (a document is read into a buffer of the most a document may be whatever its length; the override's merged document was unbounded) and corrected the accounting. Round 3 found a legal surfaces document that loaded at start and failed `-print-tuning` (the encoder writes `\b` and `\f` as six bytes), and routes, copies, the material ids, the paths and the merge left out of the accounting. Round 4 found a malformed override that exhausts the arena before anything refuses it, the legs of a part not bounded by text alone, and a merge charge derived from a false 24-bytes-a-value.

Round 4, disproofs written before the fixes:
- The merge allocates only what the input bytes allow: one start whose key is 16000 `\b` escapes and whose value is 16000 zeros fits in a document (64 KB) and, laid on the shipped surfaces, takes more than an arena holds. Disproved for the round 3 merge: test_an_override_with_a_key_and_an_array_as_long_as_a_document_may_be_is_refused_at_start_and_on_a_reload panicked in read_in on the old override.pmr (the arena was full). Written once more as the same defect: with an eager path again, the loader test measured 9849954502 bytes (9.8 GB, the writer's growth included) against 102007348 estimated, over the reviewer's 3 GB.
- A part's legs are bounded by waypoint text alone: 28 dense box targets of 64 waypoints fit a document and make 3584 legs, over the 2688 the round 3 bound said (the reviewer's 30 targets, 3840, with a looser text). Disproved: test_the_routes_of_documents_of_the_most_bytes_are_within_what_a_part_may_add failed "28 targets make 3584 legs, more than the 2688 a part may".
- The encoder writes a byte as at most 6 bytes, and the parser nests at most 512: a test over every ASCII byte and json::MAX_DEPTH (test_the_merge_is_charged_for_the_depth_the_parser_allows_and_the_longest_escape).

Round 5 found that the trail fix left the merge walking an override entry once for each repeat of its id in the base: 3600 copies of `{"id":"x","a":[]}` in the base's starts (under 64 KB) and one override entry of 32000 zeros make check_unique allocate 3600 x 32000 x 16 = 1.84 GB. Disproved before the fix: test_a_base_that_repeats_an_id_under_an_override_is_refused_at_start_and_on_a_reload panicked "allocation of 512000 bytes failed: generation 1 is full" (override.pmr:154, check_unique), and test_a_merge_over_a_base_that_repeats_an_id_takes_what_the_estimate_says, with the arena at 16 GB so that room is not what fails, failed its assertion that the refusal is the repeat ("surfaces.json is longer than 65536 bytes" instead, the merge having made a document of 3600 copies of the override's array). Fixed: merge_array refuses a repeated id of the base before it lays anything (Why.IdTwice, as for the override's), so an override entry is laid on at most one entry of the base, and what it replaces whole is walked once; the derivation of MERGE_SEEN says so. Mutation: the same as the disproof, the check taken out; the two tests failed as above, and with it in they pass (the merge over the repeating base took 1372712 of 102007348 estimated). oversize_fixture's Routes and boxes_text are called dense samples, not the most legs a document can make (28 boxes make 3584 of a feasible 3840).

Round 4 changes: override.pmr walks with a trail of steps (a step a level of nesting) and writes a path only on a refusal, once, each step after the last and not onto a copy; so the merge allocates no path per value. MERGE_BYTES is derived from the input bytes: the text at 6 bytes a string byte of both documents, 4 times for fmt; the rebuilt tree at twice a parse of each; the arrays that check keys and ids; the trail at the parser's depth; one path on a refusal. Held.of_most_part bounds the route counters from the waypoint text alone: W = DOCUMENT_MOST / WAYPOINT_TEXT_LEAST waypoints, 2W legs, 2 paths a leg for facing, 3 corner sets a leg, and the swept paths at 2 w p over the targets bounded by w p / (31 w + 8 p) at its greatest, rounded up, which holds for partly filled targets and mixed shapes without a target count.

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

Derivations (no figure taken from a measurement): READ_BYTES is the buffer documents::read_document asks for, reader::DOCUMENT_MOST + 1 and an alignment, per document read; the paths are 4 times the course-relative and the full path of the document and an alignment each, by the folder's real length as content_files::bytes counts it. A document's text costs 4 reads and parses of reader::READ_PER_BYTE a byte plus a Vec3 a byte for hull points; the surfaces are charged as a document of the most bytes. Each record is 8 times its sizeof plus an id and a map key and origin, quadrupled for fmt's and the map's growth; waypoints 4 times their size; the corners of a body's shape 4 times eight points and an alignment; Placement.copies 4 times a Str and three f32 for each body; a material's place among the ids 4 Str; the assembly 4 times the capacities assemble.pmr gives its arrays, and 656 map slots. A route's checks, by target, with W waypoints: 2W legs and as many turns, two facings a leg with a path each (and eight corners each for a box), and for a target that collides, one set of corners (a box) and one path per point of its shape per turn; so a target takes 2W legs and turns, 2W(2 + points) paths, and 3 times 2W corners if a box; a part's totals are bounded by the text alone, as the round 4 changes above say (Held.of_most_part). The override's merge (MERGE_BYTES, from the input bytes of the base and the override, each at most a document): the merged text at most 6 bytes for each byte of the two (a string byte is written as at most `\u00XX`, any other byte, a number's token of whatever length included, as itself or not at all), 4 times for fmt's doubling; the tree it rebuilds, 2 times 2 parses by the byte; the arrays that check a key or an id once (2 entries a value, at most one value to 2 bytes of the two documents); the trail at 512 steps (json::MAX_DEPTH) doubled; one path on a refusal at 8 times its keys and ids as the encoder writes them. This holds for any document that parses, legal or not. Worst part: Held.of_most_part, from the document limit, MAX_ELEMENTS and WAYPOINTS_MOST. LOAD_MOST is the owner's budget of address space, not a measure. The part bound is not a chosen figure: a part is read whole before the guard sees it, so it must not alone be more than LOAD_MOST, and a course's share of a generation is at most twice that.

Tests: src/loader/course_files_test.pmr (the estimate against the load of samples: 24 added parts of 2000 elements, of 2000 elements and 2000 markers, 5 parts filled with records, 3 parts of dense colliding ping-pong routes, 24 valid parts padded with spaces, and 32 parts of little text, none of them the largest course the format allows; each course counted from the parts as the content parses them in Held.in_folder; the checks of one dense route, a hull and a box, measured by themselves; the paths following the folder's length; each term of the estimate on its smallest case; the override leaving a document past the limit refused naming it, its peak within the estimate; a start and a print alike across spaces, at the part before the one that crosses and at it; the refusal naming the part that crosses, which crossing_part finds by summing the parts, and the prefix before it loading; the part bound; the routes of documents of the most bytes, dense boxes and mixed, within what a part may add; the merge of the hostile override within the estimate; the merge's depth and escape constants against the parser and the encoder) and src/assets/session_test.pmr (past LOAD_BYTES opens at start and on a reload; the hostile override refused at start and on a reload, the drive left as it was; world refusal and load refusal, each at start and on a reload that follows driving, compared with the whole `same`). crossing_part shares Held.with, charged_text and bytes with the load, so it tests where the guard fires and is not independent evidence of the accounting; the independent evidence is each estimate test, which compares the arena's peak with the estimate. The peak assertion inside an arena of most_bytes is not independent evidence of the bound either: a load that took more than most_bytes would panic for room there, which is the same claim as the estimate's.

Measured, estimate against the peak (samples, not guarantees): 24 parts of 2000 elements, 47147656 of 252418010; 24 of elements and markers (48132 elements, 48225 markers), 97590432 of 391114778; 5 parts of records, 6685472 of 272442211; 3 parts of dense colliding ping-pong routes (57 targets), 22508368 of 377958529; 24 valid parts padded with spaces to the document limit, 2955232 of 929527646 (admitted: under LOAD_MOST); 32 parts of little text, 2382704 of 80996952. The checks of one route alone: a hull of 128 points 545440 of 5737472 (the estimate charges a path for every point at every turn; about half lie in a turn's arc, so it is loose by design); a box 97888 of 699392. The crowded override refused in the merge, 1299260 of 102996716 (MERGE_BYTES 42139648 of it); the hostile override, 562374 of 102007348. Route counters of the densest documents against what a part may add: 28 boxes, 3584 legs of 4228, 35840 paths of 365419, 10752 corners of 12684; hulls and boxes in turn (18 targets), 2304 legs, 161280 paths of 365419, 3456 corners. The estimate is several times the peak everywhere, because it assumes the worst of each term; the route, copies, ids and merge terms are charged by derivation and are not shown tight by any course here.

One measured refusal: 24 added parts of documents filled with every kind of record, repeated elements and markers besides (oversize_fixture::Kind.Everything), refused at big22.json: "course: reading big22.json brings the course's parts to 1100227756 bytes of load at most, more than the 1073741824 a course may take (course_files::LOAD_MOST)", and the 22 parts before it load. That is one refusal measured, not a least or a most a course may have: valid parts padded with spaces to the limit, 24 of them, are admitted (929527646).

Sixteen was never the most admitted parts of elements and markers: at 1 GiB the course of 24 added parts is admitted, 391 MB estimated.

Arena: the part that can cross takes 241638670 at most (for a folder of 7 bytes, "content"), so the course's share of a generation (most_bytes) is 1315380494 (LOAD_MOST 1073741824 and that), against 4194304 before this task; a generation is 1618946366 bytes (the reviewer's 1659222486 of round 3 less the 40276120 the tighter part bound and merge charge took off), two of them 3237892732, reserved lazily; a large admitted course can take more real memory and load time.

Mutations, each put in, the named assertion seen to fail, and taken out. Round 4:
- check_unique writing the path of every element again: test_a_merge_of_a_key_and_an_array_as_long_as_a_document_may_be_takes_what_the_estimate_says, "refusing the override took 9849954502 bytes, more than the 102007348 the estimate says" (the arena of that test is 16 GB so that the estimate fails, not the room; the session test, in a generation's arena, failed "allocation of 192026 bytes failed: generation 1 is full").
- route_legs at half the waypoint-text bound: test_the_routes_of_documents_of_the_most_bytes_are_within_what_a_part_may_add, "28 targets make 3584 legs, more than the 2114 a part may".
- route_corners at 2 sets a leg and not 3: same test, "28 targets make 10752 corners, more than the 8456 a part may".
- the swept paths counted at 8 points a shape (a box's) and not a hull's 128: same test, "28 targets make 35840 paths, more than the 30767 a part may". The hulls and boxes in turn (161280 paths) sit within 2.3 times the bound, so a mutation of the ratio smaller than this one is not seen by it.
- MERGE_ESCAPE_MOST at 5: test_the_merge_is_charged_for_the_depth_the_parser_allows_and_the_longest_escape, "the encoder writes a byte as 6 bytes, more than the 5 charged".
Not mutated: the merge's tree, seen-array, trail and path terms (the hostile and the crowded override take 1/70 of the estimate, so zeroing a term fails nothing; each is charged by its derivation above), and the guard and part-bound mutations, which were not rerun after the round 4 bounds (their figures are round 3's, below).
Round 3 (the round 2 term mutations of READ_BYTES, ASSEMBLED_BYTES, CORNERS_BYTES, charged_text and within were not rerun, their terms and tests are as they were; the figures of the guard mutation are round 3's, the first crossing is now big22.json):
- route_bytes returning zero: test_the_checks_of_one_dense_route_take_what_the_estimate_charges_for_them, "the checks of the route of a hull took 545440 bytes, more than the 0 the estimate says".
- path_bytes using a folder length of 8 instead of the real one: test_the_path_a_document_is_read_under_follows_the_length_of_its_folder, "reading grew by 396 for a folder 127 bytes longer, the estimate by 0".
- the guard at half LOAD_MOST: the refusal test (refused at big8.json, expected big21.json), the padded test (refused at big11.json), the prefix test ("21 parts of the course before big21.json" refused) and the alike test ("at start, with 21 added parts") failed.
- reader::DOCUMENT_MOST x8: test_the_part_that_can_take_the_load_past_its_limit_is_no_more_than_the_load_may_take, "the format's limits let a part take 2078054822 bytes, more than the 1073741824".
- the snapshot re-encoding the text (the round 2 state) is the disproof above, not a separate mutation.
Not shown by any mutation: the copies, material-id and merge terms (no fixture here takes within a factor of ten of them, so zeroing one fails nothing); and the narrower claim that MAX_ELEMENTS x2 and WAYPOINTS_MOST x10 do not fail the part-bound test, which shows only that the part the limits allow is no more than LOAD_MOST.

Run: mise run check clean; mise run test 983 passed, 0 failed; fmt run. The vehicle sources were fetched in this run: no "skipped" line was printed, so the integration tests ran. No smoke: nothing drawn or read at start changed.
- astra review: rounds 1 to 5 ready after fixes (round 4 found the eager merge paths, round 5 the repeated base ids, both now refused with regressions); round 6 ready to merge, its one cosmetic finding (two comments naming oversize_fixture::repeated) fixed by the lead
- merged as #101 (CI run 49980127132 green, 13m58s)

## Harvest
- [x] backlog: B-A6H54NXFT2Z7OUNJ, world_fits is quadratic in a course's pavable slabs (recorded).
- [x] learning (L-VN2HIFG5YSKWFQOF): a path written for every value of a document costs the length of a long key a value over (a key of 16000 `\b` is 96 KB quoted, 16000 values 9.8 GB with the writer's growth); the merge keeps a trail of steps and writes the path once, on a refusal. Hold any per-node text to a bound by the input's bytes, not by what a legal document does.
- [x] learning (L-6DPLDPNDEX3A5GVO): pomar's encoder writes `\b` and `\f` as six-byte `\u` escapes, so a document that is within a document's limit as written can be longer re-encoded; the tuning source hands the text in effect over, never an encoding of it.
- [x] learning (L-SKMNBQXES3Y27IF2): loaded in an arena of LOAD_BYTES, a course past it is refused as "json is not JSON: JSON does not fit in the allocator at byte 0", naming no limit, and a fixture arena smaller than the course panics "allocation of N bytes failed: course is full"; the load's own limit now keeps the game out of both (not asserted).

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 tests of a course past LOAD_BYTES at start and on a reload; decided a limit of its own (D-QCF22HR2Z5LSFFAQ); LOAD_MOST 1 GiB by the owner's call
- 2026-12-17 phase execute → finalize
