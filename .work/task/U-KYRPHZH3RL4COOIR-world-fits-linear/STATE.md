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
The estimate stays an upper bound on what paving allocates (D-OUFCTJOUZQIQNL2Z, test_paving_a_course_takes_no_more_than_paving_bytes). It stays exact for what is beside a slab except past SLABS_MOST less one, where a region would be refused before its triangles are made, and a slab with that many beside it is charged the most corners a slab of a region has (CORNERS_MOST), whatever the look found.

### Origin
Promoted from backlog: B-A6H54NXFT2Z7OUNJ world_fits stalls on a course with many slabs: paving_bytes is quadratic in its pavable slabs

### Why
paving_bytes visits every element for each pavable slab (Beside.of), so world_fits takes time quadratic in a course's slabs before it can refuse, on a start and on a reload alike: 16000 spaced slabs took about 20 s, 48000 over 3 minutes, on a course the loader reads (found in U-EKWG2J5MXETWYURO).

### Done-when
- a course the loader reads, with as many pavable slabs as the format allows, is refused or accepted by world_fits at a cost bounded linearly (or near it) in its elements, by a refusal at bounded cost or a scalable estimate
- a test over legal courses with many slabs holds the time or the work to that bound, and fails when the scan is quadratic again

### Notes
Exact and scalable, not an estimate that loses fit: no neighbour-free bound is usable, since a slab with the SLABS_MOST less one it may have beside it alone takes about 12 MB, which refuses every course. So the slabs beside each slab are found with an index (sim/box_index, a Z-order packed tree over the ground and the height), and the look for one slab stops at SLABS_MOST less one (a region of more is refused before its triangles are made, so no more can be paved with it); that cap bounds a heap of slabs on top of each other, where the pairs are quadratic by themselves. A refusal at a bounded cost alone would not do: spaced slabs take 650 to 1000 bytes each, so 16000 fit the cap and still cost the quadratic scan to be accepted.

Height is an axis of the index, so that slabs at other heights are pruned in the tree and do not count against the cap only after being visited (review round 1: 64000 slabs on the same ground 0.002 m apart in height). The slabs marked paved, which are beside a slab whatever its height, are a group of their own with an index of their own; an unmarked slab asks the marked group at every height and its own group at its own.

The cap charge: a region holds the slabs that meet (Meeting, a seam of SEAM_WIDTH) or meet those, not the ones that touch, so the slabs the look stopped at may be ones with no corner on the sides while the ones it did not reach have 2 each. A slab with SLABS_MOST less one beside it is therefore given CORNERS_MOST = 4 * (SLABS_MOST - 1), the most a slab of a region of SLABS_MOST has (a corner is on at most one side). The loss: a slab with 255 touching slabs is charged up to about twice what its region of 256 can take (at most 6.3 MB of the 16 MB), which only a course of several such hubs would feel.

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Disproofs, written before the measure (round 2, after the review). (1) Claim: the work of the look for what is beside a slab is bounded for each slab whatever the heights. It is disproved if on a tower (the most slabs, 64000, on the same ground 0.002 m apart in height from -128 m: 320 records of 200 copies, a legal course) a slab's look exceeds 1 + 2 * FAN * (levels - 1) + 2 * LEAF = 97: the tower's slabs are in order of height in the curve and, 0.002 m being more than the 0.001 m of LEVEL, the box of a node touches the question only if it holds the slab's own height, or one cell of the curve with it, so 2 nodes a level, FAN nodes looked at under each, 2 leaves; a scan, or the height set aside after the visit, is 64000. (2) Claim: no layout of slabs gives a slab more than a budget of looks on a lattice or a line: it is disproved at 8000 slabs by exceeding 1 + (4 + 2 levels) * (FAN * levels + LEAF) = 673 (levels 5); the factor is 4 nodes of a level for the squares round the slab and one strip of a run that crosses a curve boundary for each of `levels`, and it is a budget, not a count any layout must meet (box_index says no layout-free count holds). (3) Claim: a heap of slabs on top of each other, or marked, is bounded by the cap: SLABS_MOST + 1 + 2 * (SLABS_MOST / LEAF + 1) + FAN * levels = 363 for each. (4) Claim: the estimate of a slab that the look stopped at, whose region may be 256 slabs with two corners each on its sides, is at least the corners of that region: it is disproved if the corners counted for the hub of 255 slabs touching in a row at its side, with 255 slabs inside it that no region joins to it, are below the 508 the region has on its sides (510 less the 2 at its ends). Measured after: tower 43 at most at 64000; lattice 211 at 8000; the hub counts CORNERS_MOST = 1020.
- Mutations, each failing the intended assertion and not the build. (a) height filtered after the visit (the box asked at every height, the slab set aside when its top is more than LEVEL away, the code reviewed): test_the_slabs_beside_each_slab_of_8000... failed with 'a tower: looked at 9144 for a slab, at most 81' and test_a_course_of_the_most_slabs... with 'looked at 73144 for a slab, at most 97' (73 s: the 4.1e9 inspections of the review). (b) the prune of a node whose box does not touch taken out: the 8000 test failed with '40 rows of 200: looked at 9144 for a slab, at most 673'. (c) the stop at SLABS_MOST less one taken out: 'stacked, paved false: looked at 9144 for a slab, at most 363'. (d) the charge of CORNERS_MOST taken out (the corners found kept): test_a_slab_with_slabs_on_top_of_it_and_a_region_at_its_side_takes_no_more_than_paving_bytes failed with 'the hub has 2 corners on its sides counted, its region has 508', where the bytes alone did not fail it (the estimate is slack by an order against what paving takes: 107 KB taken of 809 KB), so the corners are held on their own. All put back: all pass.
- Criterion 1: paving::paving_estimate counts the slabs beside each with box_index (3 axes: x, z and top; two groups, marked or not), so world_fits over 64000 slabs on a tower takes at most 43 looks a slab (97 allowed): test_a_course_of_the_most_slabs_is_decided_in_a_bounded_look_for_each_and_refused_and_one_of_a_few_thousand_fits (the loader made the course; the estimate ran in an arena of exactly paving_scratch and took no more; world_fits refuses it for its bytes and accepts 4000 spaced slabs). Smaller courses, 8000 slabs from the loader, hold each slab's look to a bound for lattices (square, touching, a column), the tower, and heaps marked or not: test_the_slabs_beside_each_slab_of_8000_are_found_in_a_bounded_look_for_each. Exactness against a scan, heights and marks included: test_what_is_beside_each_slab_is_what_a_scan_of_the_slabs_finds, test_the_index_finds_the_boxes_a_scan_finds_whatever_their_number. The bytes stay an upper bound: test_paving_a_course_takes_no_more_than_paving_bytes, test_a_region_of_more_slabs_than_a_mesh_holds_is_refused_within_paving_bytes, test_a_slab_with_slabs_on_top_of_it_and_a_region_at_its_side_takes_no_more_than_paving_bytes pass; indexes are made in the bytes box_index::bytes(count, indexes) says (test_an_index_is_made_in_the_bytes_asked_for).
- Criterion 2: the tests above, which fail when the scan is quadratic again (mutations a to c), over courses the loader reads: ids distinct (copies are numbered), every slab within the 500 m of the origin, assembled from parts of at most 2000 records (Layout in world_cap_test). mise run check passes, mise run test 1018 passed 0 failed, mise run fmt clean. The suite takes 1 m 58 s, where it took 1 m 53 s before the task and 2 m 17 s after round 1 (the 64000-slab repeats gone, one maximum-size check kept, which takes under a second); no timing test, no smoke (nothing drawn).

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: the course format's own limits (64000 elements, MAX_EXTENT 500 m, MIN_ELEMENT_SIZE 0.2 m) allow 64000 slabs spaced a hand apart, 66 MB of estimate, so refusing by bytes alone costs the scan; deciding at linear cost needs an index, and a stack of slabs on top of each other needs the region cap (SLABS_MOST) to be linear at all
- [ ] learning: a filter applied after a spatial query is no bound on the query: slabs on the same ground at heights a hair apart passed every slab to the filter, so the height is an axis of the index; and a cap that counts what a filter lets through does not advance on what it throws away
- [ ] backlog: regions_of, laid_tops, lined and agree in sim/paving are quadratic in a course's slabs too (regions_of tries every pair of elements, Plan.of in the inside loop), so a course that world_fits accepts, 16000 spaced slabs, still stalls at build; regions_of can ask box_index the same way
- [ ] decision: a generation's arena also reserves paving::paving_scratch of the most elements a course may have (about 6 MB), because deciding whether the world fits takes memory an arena never gives back; world_fits, world_need and world_bytes take that scratch allocator. Refs: src/drive/session.pmr#SCRATCH_MOST
- [ ] learning (performance): a debug pomar build runs about 5 ns for a counted look, so a 4.7e9-look mutation takes 24 s: a work-counting test needs no timing and can still be mutation-tested at full size
- [ ] process: pomar's check warns on a loop that only pushes, on a mut settled in one expression and on a too short block parameter name, which shaped box_index; none is friction

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 sim/box_index and Beside.of through it; world_fits takes a scratch; tests and mutations in Evidence
- 2026-12-17 review round 1: height as an axis of the index, the cap charged its corners, legal fixtures through the loader, per-slab bounds
