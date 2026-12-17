---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - a course the loader reads, with as many pavable slabs as the format allows, is refused or accepted by world_fits at a cost bounded linearly (or near it) in its elements, by a refusal at bounded cost or a scalable estimate
  - a test over legal courses with many slabs holds the time or the work to that bound, and fails when the scan is quadratic again
---

# task/world-fits-linear

## Purpose
A course the loader reads may have 64000 elements, and world_fits must refuse or accept it in time linear in them, not quadratic, on a start and on a reload alike.

## Scope
In: how paving_bytes finds the slabs beside each slab; the signature that follows (world_bytes, world_need, world_fits take a scratch allocator); the generation's arena reserving that scratch.
Out: regions_of and the other scans of paving, which a course that is accepted still goes through at build (backlog, below); the W tests and src/sim/*_fixture.pmr.

## Context & constraints
The estimate stays an upper bound on what paving allocates (D-OUFCTJOUZQIQNL2Z, test_paving_a_course_takes_no_more_than_paving_bytes). It counts what is beside each slab and the corners on its sides exactly, as the scan did, for every course it decides; a course that takes more looks than its budget is refused as too tangled to check, not given a number.

### Origin
Promoted from backlog: B-A6H54NXFT2Z7OUNJ world_fits stalls on a course with many slabs: paving_bytes is quadratic in its pavable slabs

### Why
paving_bytes visits every element for each pavable slab (Beside.of), so world_fits takes time quadratic in a course's slabs before it can refuse, on a start and on a reload alike: 16000 spaced slabs took about 20 s, 48000 over 3 minutes, on a course the loader reads (found in U-EKWG2J5MXETWYURO).

### Done-when
- a course the loader reads, with as many pavable slabs as the format allows, is refused or accepted by world_fits at a cost bounded linearly (or near it) in its elements, by a refusal at bounded cost or a scalable estimate
- a test over legal courses with many slabs holds the time or the work to that bound, and fails when the scan is quadratic again

### Notes
An index makes ordinary courses cheap and a budget bounds the rest. The slabs beside each slab are found with an index (sim/box_index, a Z-order packed tree over the ground and the height), and every node and box a question looks at, the ones that do not touch too, is counted over all the questions of a course against LOOKS_PER_ELEMENT times its elements; the question stops inside the index at the first look past the budget (so the work is the budget and a look), and the course is refused as too tangled to check (paving::Tangled), which world_bytes, world_need and world_fits carry to the caller: a count never stands for an estimate that was not made. The whole cost is O(n log n): the index is built by a heapsort, and the questions are linear in n under the budget.

Round 2 tried an exact bound with no refusal (a cap at SLABS_MOST less one and a charge of CORNERS_MOST corners), which review round 2 disproved twice: two groups (unmarked slabs whose leaf boxes cover marked ones) cost about 1e9 looks, and the charge refused a 512-element course of two hubs that fits. The cap and the charge are gone; within the budget every count is exact.

Height is an axis of the index, so that slabs at other heights are pruned in the tree. The slabs marked paved, which are beside a slab whatever its height, are a group of their own with an index of their own; an unmarked slab asks the marked group at every height and its own group at its own.

The loss of fit: a course that needs more looks than the budget is refused though its bytes might fit. The criterion permits it; it is not a claim of none. Every course the repo has asks 6 to 88 looks an element, and the budget is 512.

### Policy (round 3, fixed before the measure; astra's pivot review)
The approach changed to refusal at a bounded cost: the index makes ordinary courses cheap, but the bound on the work comes from a budget, LOOKS_PER_ELEMENT times the course's elements, counted over every node and box visit of every query (the unsuccessful ones too) and stopped inside the query, so a course that needs more is refused as too tangled to check (paving::Tangled), and the refusal reaches world_fits.
- Work cost: the largest course, 64000 elements, is decided within 2^27 counted visits in all (about 0.7 s in debug at 5 ns a visit), so LOOKS_PER_ELEMENT is 2048 at most.
- Acceptance set, which fit before and must be accepted under the budget: two hubs each with 255 spaced slabs inside them (512 elements); stacked decks (levels of long overlapping deck footprints); a dense area of ramps and marked slabs; a mix of long thin footprints crossing at one height; every course the repo ships.
- The budget: the smallest power of two LOOKS_PER_ELEMENT that has 4x headroom over the shipped baseline (the worst average look an element takes over the courses the repo ships), accepts the whole acceptance set and stays within the work cost. If none exists: stop and report, never raise the multiplier.
- The tower (unmarked, heights apart, about 43 looks an element) finishes and is refused on bytes; the budget refusals are the two-group layout and the coincident heaps.

Result (measured after the policy above was fixed): the shipped course asks 6.1 looks an element (800 looks for 132 elements), the stress course of drive/world_cap_test 88 (168936 for 1920), the worst of the baseline; 4x is 352, so LOOKS_PER_ELEMENT = 512 (the smallest power of two over it). The acceptance set asks at most 267 (8 levels of 100 stacked decks), under 512; the work cost allows up to 2048. A value exists, so no stop.

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Disproofs, written before each mutation (round 3). (1) The work of deciding a course is at most its budget and a look: disproved if a tangled course's counted work (Tangled.looked) is not budget + 1, for heaps of 2000 slabs (a scan takes 4 million looks against a budget of 1.02 million), two groups of 1600 and 1600 (the marked heap alone is 2.56 million against 1.64 million) and, at the most the format allows, 32000 and 32000 (astra's layout). (2) Unsuccessful looks count: disproved if two groups whose marked slabs touch nothing (3200 unmarked slabs of 100 m, a lattice of 57 by 57 marked) are decided: counting nodes alone is about 1.5 million, under the budget of 3.3 million, and all the looks are 12.4 million. (3) Two hubs of 255 spaced slabs on 512 elements fit: disproved if world_fits refuses them; a charge of 1024 corners a slab with 255 beside it makes it 27.2 MB of 16.8. (4) The scratch is at most paving_scratch: disproved if the peak, measured in an arena of twice that, is past it, for the tower of 64000 and for the two groups of 64000, and for an index pair past bytes(count, 2). (5) The limit stops a question at the first look past it: disproved if the looks are not min(whole, limit + 1) or the boxes found are not short of all when it stops short. (6) The tower is not tangled: disproved if it is refused as tangled, or not for its bytes. The bounds are the budget (512 for each element, from the policy), the spec of the limit (one past it), and the geometry of the layouts above, none from what a run gave.
- Mutations, each failing the intended assertion and not the build, then put back (every test passes after). (a) the budget dropped (the stop in touching taken to UNLIMITED, the check in paving_estimate_within too): test_a_course_that_lies_on_top_of_itself... failed 'the course was decided, not refused as too tangled to check' at the 2000-slab heap (1.8 s), test_the_looks_that_find_nothing_count_towards_the_budget the same, test_a_course_that_takes_the_budget_... 'a course that took a look more than the budget was decided', test_two_groups_of_the_most_slabs... the same message at 64000 (29 s, where bounded it takes about 7), test_a_course_too_tangled_to_check_is_refused_at_start_and_on_a_reload with the TooBig text (the heap's bytes are 5.8e12) at line 445. (b) the looks that find nothing not counted (the box visit counted only when the box touches): test_the_looks_that_find_nothing_count_towards_the_budget failed 'the course was decided'; the heaps, where every look finds, and the limit test, where every box touches, still pass, which is why that layout is there. (c) the corner charge restored (corners = 1024 for a slab with 255 or more beside it): test_two_hubs_of_255_spaced_slabs_each_fit_what_a_generation_keeps failed 'need 27218592 bytes, more than the 16777216', test_a_slab_with_slabs_on_top_of_it... and test_the_slabs_beside_a_slab_are_all_counted_past_what_a_region_holds failed on the corners against the scan. (d) paving_scratch without the boxes: test_a_tower_of_the_most_slabs... failed 'the scratch took 6918144 of 5383008', and test_two_groups_of_the_most_slabs... the same. With bytes(count, 1) in it the tower failed 'took 6918144 of 6915584'. (e) box_index::bytes with one index's constants whatever the count: test_an_index_is_made_in_the_bytes_asked_for failed '0 and 0 boxes took 6144 of 3328' at the pair, not the single. (f) corners counted as 0 in gather: 'the hub has 0 corners on its sides counted, its region has 508'. The byte assertion of that hub test survives outline = SIDES (no corner in the estimate): paving takes 107 KB there of an estimate of 13.9 MB, so the corners are held on their own by (c) and (f) and the scan comparisons, not by the bytes.
- Criterion 1: world_fits decides a course of 64000 elements (a tower of them, a lattice of them: test_the_layouts_a_course_may_have_are_decided_within_the_budget, test_a_tower_of_the_most_slabs_is_decided_in_the_scratch_asked_for_and_refused_for_its_bytes) or refuses it (the two groups of 32000 and 32000 of the review: test_two_groups_of_the_most_slabs_are_refused_as_too_tangled_in_the_scratch_asked_for, work exactly the budget 32768000 and a look) in O(n log n); a refusal reaches the caller through paving_bytes, world_bytes, world_need and world_fits (assert_tangled, each step says so, the tangled text and none of the TooBig), and at start and on a reload before anything is built, the drive as it was (test_a_course_too_tangled_to_check_is_refused_at_start_and_on_a_reload). A debug build counts a look that finds a slab at about 190 to 360 ns (it takes the slab's corners), where policy assumed 5 ns for any look: the largest course refused takes about 7 s in a debug build and is bounded by the budget; the deciding of an accepted course takes under a second.
- Criterion 2: the tests above fail when the scan is quadratic again (mutation a), over courses the loader makes (layout_fixture::course_of: parts split by elements and by bytes under reader::DOCUMENT_MOST, asserted for each part, ids, extent, MIN_ELEMENT_SIZE). The budget: LOOKS_PER_ELEMENT = 512, 4 times the 88 looks an element of the stress course (the shipped one asks 6.1; both held to a quarter of the budget: test_the_shipped_course_asks_a_quarter_of_the_looks_budget_at_most, test_the_stress_course_asks_a_third_of_a_generations_world_at_most), over the acceptance set. Measured looks an element (debug, no limit): hubs of 2 (512 elements) 39.8, hubs of 20 113, decks 8 levels of 10 76 and of 100 267 (8 x 100 is the largest), crossing 200 66.8, ramps 10 x 10 56 and 20 x 100 74, a column of 3000 30.8, lattices of 8000 at 0.25 m 72.9 and touching 113, of 64000 touching 125.5, the tower of 64000 42.8; a heap of 8000 would ask 9144. mise run check, fmt pass, mise run test 1026 passed 0 failed, mise run test-timing 1 passed. The suite takes 2 m 10 s with the compile (1 m 53 s before the task, 1 m 58 s after round 2): the maximum-size two-group refusal takes about 7 s and the rest under 8 s together.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: the course format's own limits (64000 elements, MAX_EXTENT 500 m, MIN_ELEMENT_SIZE 0.2 m) allow 64000 slabs spaced a hand apart, 66 MB of estimate, so refusing by bytes alone costs the scan; deciding at linear cost needs an index, and a stack of slabs on top of each other needs the region cap (SLABS_MOST) to be linear at all
- [ ] learning: a filter applied after a spatial query is no bound on the query: slabs on the same ground at heights a hair apart passed every slab to the filter, so the height is an axis of the index; and a cap that counts what a filter lets through does not advance on what it throws away
- [ ] learning: a bound on what an index looks at has to count the looks that find nothing: two groups of slabs, one whose leaf boxes cover the other's slabs, ask every leaf and find none, and a count of what is found alone sees none of it
- [ ] backlog: regions_of, laid_tops, lined and agree in sim/paving are quadratic in a course's slabs too (regions_of tries every pair of elements, Plan.of in the inside loop), so a course that world_fits accepts, 16000 spaced slabs, still stalls at build; regions_of can ask box_index the same way
- [ ] decision: a generation's arena also reserves paving::paving_scratch of the most elements a course may have (about 6 MB), because deciding whether the world fits takes memory an arena never gives back; world_fits, world_need and world_bytes take that scratch allocator. Refs: src/drive/session.pmr#SCRATCH_MOST
- [ ] learning (performance): a debug pomar build runs about 5 ns for a look that finds nothing and 190 to 360 ns for one that finds a slab (paving counts its corners), so a refusal at a budget of looks is a few seconds at the most for the largest course, not 0.7 s; a work-counting test needs no timing
- [ ] decision: a course whose slabs take more than LOOKS_PER_ELEMENT (512) looks an element to find what is beside each is refused as too tangled to check (paving::Tangled, carried by paving_bytes, world_bytes, world_need and world_fits), in place of an exact general bound. The work is counted over every node and box visit of every query, the unsuccessful ones too, and stopped inside the index at the first look past the budget; the whole cost is O(n log n) (a heapsort to build, linear queries). Why: no layout-free count bounds the index (a run of the Z-order curve that crosses a large boundary has a box that is a strip), and the exact general bounds tried (a cap at SLABS_MOST less one with a charge of CORNERS_MOST corners, round 2) either left a legal course quadratic (two groups) or lost fit (two hubs). The loss of fit is real and the success criterion permits it: a course that needs more looks than the budget is refused though its bytes might fit; the repo's courses ask 6 to 88 an element and the acceptance set 267 at most, against 512. The alternative, offline orthogonal range counting, would give exact polylogarithmic bounds at a large cost in code and in scratch accounting; bounded refusal is the engineering trade, not the only bounded option. Refs: src/sim/paving.pmr#LOOKS_PER_ELEMENT, src/sim/box_index.pmr#touching
- [ ] process: pomar's check warns on a loop that only pushes, on a mut settled in one expression and on a too short block parameter name, which shaped box_index; none is friction

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 sim/box_index and Beside.of through it; world_fits takes a scratch; tests and mutations in Evidence
- 2026-12-17 review round 1: height as an axis of the index, the cap charged its corners, legal fixtures through the loader, per-slab bounds
- 2026-12-17 review round 2, change of approach: refusal at a bounded cost (a budget of looks, paving::Tangled to the caller), policy fixed before the measure, LOOKS_PER_ELEMENT 512, layouts of the acceptance set and the refusals through sim/layout_fixture
