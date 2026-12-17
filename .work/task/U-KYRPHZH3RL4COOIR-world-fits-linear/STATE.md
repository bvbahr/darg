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
The estimate stays an upper bound on what paving allocates (D-OUFCTJOUZQIQNL2Z, test_paving_a_course_takes_no_more_than_paving_bytes). It stays exact for what is beside a slab except past SLABS_MOST less one, where a region would be refused before its triangles are made.

### Origin
Promoted from backlog: B-A6H54NXFT2Z7OUNJ world_fits stalls on a course with many slabs: paving_bytes is quadratic in its pavable slabs

### Why
paving_bytes visits every element for each pavable slab (Beside.of), so world_fits takes time quadratic in a course's slabs before it can refuse, on a start and on a reload alike: 16000 spaced slabs took about 20 s, 48000 over 3 minutes, on a course the loader reads (found in U-EKWG2J5MXETWYURO).

### Done-when
- a course the loader reads, with as many pavable slabs as the format allows, is refused or accepted by world_fits at a cost bounded linearly (or near it) in its elements, by a refusal at bounded cost or a scalable estimate
- a test over legal courses with many slabs holds the time or the work to that bound, and fails when the scan is quadratic again

### Notes
Exact and scalable, not an estimate that loses fit: no neighbour-free bound is usable, since a slab with the SLABS_MOST less one it may have beside it alone takes about 12 MB, which refuses every course. So the slabs beside each slab are found with an index (sim/box_index, a Z-order packed tree), and the look for one slab stops at SLABS_MOST less one (a region of more is refused before its triangles are made, so no more can be paved with it); that cap bounds a heap of slabs on top of each other, where the pairs are quadratic by themselves. A refusal at a bounded cost alone would not do: spaced slabs take 650 to 1000 bytes each, so 16000 fit the cap and still cost the quadratic scan to be accepted.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Disproofs, written before the measure. (1) Claim: the look for what is beside each slab is linear in the slabs. It is disproved if, over the most slabs the format allows (64000: 32 parts of 2000), the nodes and slabs looked at exceed 4 * (1 + FAN * (levels - 1) + LEAF) = 196 for each slab on a lattice: the root, FAN nodes under each node of a level the slab touches, 4 such nodes a level (two across, two down, as the runs of the Z-order curve through a lattice share one row or column with the next), and one leaf of LEAF slabs; a scan is 64000 for each. In a line the bound is 49 with 1 node a level (runs are apart). (2) Claim: a heap of slabs on top of each other is bounded by the cap: SLABS_MOST + 1 slabs, 2 * (SLABS_MOST / LEAF + 1) leaves and their parents, FAN * levels on the way down = 371 for each. Measured after: lattices 73 to 98 looks a slab (square, row, column, touching), a heap 295, the line 49 or less.
- Mutations, each failing its assertion and not the build. (a) box_index::touching with the prune of a node whose box does not touch taken out (a scan again): test_a_question_over_boxes_in_a_line_looks_at_one_path_of_the_tree failed with 'looked at 4681216000 for 64000 boxes, at most 3136000'; test_the_slabs_beside_each_of_the_most_slabs... failed (run with 8000 slabs to keep it short) with '256 columns: looked 73152000, at most 1312000'. (b) Beside.of with the stop at SLABS_MOST less one taken out: test_the_slabs_beside_each... failed with 'stacked, paved false: looked 73152000, at most 2904000', and test_the_slabs_counted_beside_a_slab_stop_at_what_a_region_holds_less_its_own with slabs = 511 against 255. Both taken out again: all pass. The tests count looks, a counter the estimate returns (paving::Estimate.looked), so they hold under any load and assert no time.
- Criterion 1: paving::paving_estimate counts the slabs beside each with box_index, so world_fits over 64000 slabs (spaced in a square, in a row, in columns, touching, or on top of each other) takes at most about 100 to 300 looks a slab: test_the_slabs_beside_each_of_the_most_slabs_a_course_has_are_found_in_a_bounded_look_for_each, test_a_course_of_the_most_slabs_is_refused_and_one_of_a_few_thousand_fits (world_fits refuses the square and the heap for their bytes, 66 MB and 3.3 GB against 16 MB, and accepts 4000 spaced slabs). Exactness against a scan: test_what_is_beside_each_slab_is_what_a_scan_of_the_slabs_finds, test_the_index_finds_the_boxes_a_scan_finds_whatever_their_number. The bytes stay an upper bound: test_paving_a_course_takes_no_more_than_paving_bytes and test_a_region_of_more_slabs_than_a_mesh_holds_is_refused_within_paving_bytes pass, an index is made in the bytes box_index::bytes says (test_an_index_is_made_in_the_bytes_asked_for).
- Criterion 2: the tests above, which fail when the scan is quadratic again (mutation a). mise run check passes, mise run test 1017 passed 0 failed (1009 before), mise run fmt clean. The tests add about 25 s to the suite (64000-slab courses in a debug build); no timing test, no smoke (nothing drawn).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: the course format's own limits (64000 elements, MAX_EXTENT 500 m, MIN_ELEMENT_SIZE 0.2 m) allow 64000 slabs spaced a hand apart, 66 MB of estimate, so refusing by bytes alone costs the scan; deciding at linear cost needs an index, and a stack of slabs on top of each other needs the region cap (SLABS_MOST) to be linear at all
- [ ] backlog: regions_of, laid_tops, lined and agree in sim/paving are quadratic in a course's slabs too (regions_of tries every pair of elements, Plan.of in the inside loop), so a course that world_fits accepts, 16000 spaced slabs, still stalls at build; regions_of can ask box_index the same way
- [ ] decision: a generation's arena also reserves paving::paving_scratch of the most elements a course may have (about 6 MB), because deciding whether the world fits takes memory an arena never gives back; world_fits, world_need and world_bytes take that scratch allocator. Refs: src/drive/session.pmr#SCRATCH_MOST
- [ ] learning (performance): a debug pomar build runs about 5 ns for a counted look, so a 4.7e9-look mutation takes 24 s: a work-counting test needs no timing and can still be mutation-tested at full size
- [ ] process: pomar's check warns on a loop that only pushes, on a mut settled in one expression and on a too short block parameter name, which shaped box_index; none is friction

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 sim/box_index and Beside.of through it; world_fits takes a scratch; tests and mutations in Evidence
