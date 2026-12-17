---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - regions_of, laid_tops, lined and agree in sim/paving take time linear (or near it) in a course's slabs, so a course that world_fits accepts at the most slabs the format allows is built without a stall, at start and on a reload
  - a test over legal courses with many slabs holds the work of building to that bound and fails when it is quadratic again
  - every bound added or changed has its disproof written before it is measured and a mutation that fails it, in Evidence
---

# task/paving-build-linear

## Purpose
Building the course world_fits accepts must not stall: finding the regions of a course of many slabs takes the work world_fits already bounded, not the square of the slabs.

## Scope
In: regions_of asks box_index for the slabs beside each slab (the questions paving_estimate counts); its grouping of slabs into regions is linear; a test of the work over the layouts the format allows and a comparison with the scan it replaces; the bytes of the build include what the index takes.
Also in: the build finds each element's region once (a table made while populating) where it searched the regions per element (marked_all_paved, paved_at in populate), and the bytes of the build include what that takes.
Out: each_stretch, next_on, faced and the overlap loop of Triangles.of (quadratic in a region, bounded by SLABS_MOST, not named by the unit); course_world::paved_at at runtime (the probes of a running world, not the build).

## Context & constraints
A region has at most SLABS_MOST (256) slabs, and Triangles.of and perimeter both refuse a larger one (mesh_holds) before laid_tops, lined and agree run. Those are then bounded by 256 slabs a region and, a course having at most a region for each two slabs, linear in the course with a constant of the format; `lined` repeats its scan of the edge pairs until none joins, at most once for each of the 4 SLABS_MOST edges, each scan the square of them, so its worst case is a constant of the format (cubic in 256), not of the course (about 2 scans measured). regions_of runs on the whole course, before any cap, and was the one that is quadratic in it (the scan of every pair, and the grouping that scanned the elements after each region's first).

### Origin
Promoted from backlog: B-SZM7FZ2AROASSWLD Paving's build scans (regions_of, laid_tops, lined, agree) are quadratic in a course's slabs

### Why
world_fits now decides a course in bounded work, but building the course it accepts is still quadratic: regions_of tries every pair of elements, with Plan.of in its inner loop. A course of 16000 spaced slabs is accepted and then stalls at build, at start and on a reload. regions_of can ask box_index, as world_fits does.

### Done-when
- regions_of, laid_tops, lined and agree in sim/paving take time linear (or near it) in a course's slabs, so a course that world_fits accepts at the most slabs the format allows is built without a stall, at start and on a reload
- a test over legal courses with many slabs holds the work of building to that bound and fails when it is quadratic again

### Notes
From world-fits-linear (U-KYRPHZH3RL4COOIR); see D-NZOV4UG4E3VEQAXK.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### Claims and what would disprove them (written before the tests were run)
regions_of (paving::regions_counting counts `looked`, the looks of the index, and `tried`, the pairs it compares):
- C1: it asks the questions paving_estimate asks, each slab of each group of both groups, so `looked` equals paving_estimate's `looked` and is at most looks_budget(n) = 512 n for a course world_fits decides. Disproved by `looked` differing from the estimate's, or over the budget, on any layout.
- C2: it compares only slabs the index finds beside a slab, so `tried <= looked` (each found slab is one look) and, on the spaced lattice of 64000, `tried` is 0. A scan of every pair makes `tried` n(n-1)/2, over the budget 512 n for every n above 1025 (that is 2.0e9 against 3.3e7 at 64000). Disproved by `tried > looked`.
- C3: on strips of L butted slabs, each slab has the one or two slabs of its strip beside it and none of another strip (0.1 m apart, over LEVEL), so `tried` is exactly 2 (L - 1) a strip and the regions are the strips; on pairs, `tried` is the number of slabs. Disproved by any other count or by a region that is not a strip.
- C4: what it gives is what the scan of every pair gives (same regions, same slabs, same order). Disproved by any difference on the small layouts of paving_test.
- C5: a build takes no more than world_bytes asked from the world's allocator, and what it finds the regions with (D-U3DDD7TMZXKBISHP: the paving scratch) comes from the scratch it is given, at most paving_scratch(n). Disproved by the peak of the world's arena passing the bytes asked, by the scratch's peak passing paving_scratch(n), or by the scratch staying empty (the index taken from the world again).
- C6: what regions_in keeps in its allocator is within regions_bytes(n), and what it finds them with in its scratch within paving_scratch(n), on every layout (pairs, strips, spaced, ramps, heaps). Disproved by a peak over either.
Review round (written before these tests were run):
- C7: paving::perimeter refuses a region of more than SLABS_MOST slabs as Triangles.of does (one check, mesh_holds, before laid_tops, lined and agree), with the same text. Disproved by perimeter laying a region of SLABS_MOST + 1 slabs, or a text unlike Triangles.of's.
- C8: grouping the slabs in regions visits them GROUPING_PASSES (4) times each whatever the regions (the sizes, the count of regions, the places of the regions, the filling): `grouped` is exactly 4 n on every layout. A per-region scan of the slabs after each region's first visits n for each region: on pairs(21, 101) (2121 regions, 4242 slabs) that is over 9 million, not 17 thousand. Disproved by `grouped` differing from 4 n.
- C9: a build finds the region and surface of each element from a table made once, in two passes (one over the elements, one over the slabs of the regions): `placed` is exactly n + (the slabs in regions); in pairs every slab is in a region, so 2 n. A search of the regions for each element visits the slabs of each region up to the element's: on pairs(21, 101) over 4 million for 4242 elements. Disproved by `placed` differing from 2 n.
- C10: finding the regions is bounded by the looked budget (C1, C2) and the grouping (C8), and the whole build by C7 to C9: the many-regions build test holds `looked`, `tried`, `grouped` and `placed` to these on a course the format allows.
Mutation planned for C1 to C3: restore the scan of every pair in regions_counting (counting `tried` for each pair); expected to fail C1 (`looked` 0 against the estimate's) and C2 (`tried` over `looked`), by the assertions of the tests, not the build.

### Derivations
- Budget: looks_budget(n) = LOOKS_PER_ELEMENT * n = 512 n (paving). `looked` is bound by it because regions_of asks what paving_estimate asks, and world_fits refused a course over it.
- Strips: a slab of a strip of L butted slabs has its neighbours in the strip beside it, 0.1 m from the next strip (over what meets), so each pair of neighbours is asked of both, 2 (L - 1) a strip; 128 strips of SLABS_MOST. Pairs: one neighbour a slab, n asked.
- Scan: n (n - 1) / 2 pairs, 2.0e9 for 64000 slabs, against 3.3e7 looks allowed.
- paving_scratch(n): the plans, places and boxes of the slabs, the indexes of both groups, the three tables of n ints that finding the regions takes, and the n places (Place, region and surface) the build looks elements up by; regions_bytes(n): a region for each two slabs and their n slab places. Both are the arithmetic of what is allocated, not a run. A generation reserves one SCRATCH_MOST: Built.build encloses world_fits in temp_begin/temp_end of the generation's Arena, so deciding gives its scratch back and the build reuses it (the peak is the base and the scratch while deciding, the base, the world and the scratch at the end).
- Grouping: GROUPING_PASSES = 4 passes over the n slabs (sizes by first slab, regions counted, regions made, slabs put in them), each visit counted: 4 n whatever the regions. The per-region scan visits n - first slab for each region.
- Places: n visits to make the table, one for each slab of the regions to fill it: n + (slabs in regions) <= 2 n. Searching the regions for each element visits n times the slabs of the regions: 4242 x 4243 = 18.0e6 for 4242 slabs.

### Results
- The regions of the layouts the format allows (spaced lattice 64000, column 3000, tiles 64000, decks), the strips and the pairs: C1 to C3 hold (the test passes in about 2 s in total, debug).
- Same regions as the scan of every pair, on 17 layouts and a ramp between two slabs (C4), and the regions the geometry gives: pairs(5, 7) 35, strips(4, 30) 4, the ramp between its neighbours 1 (replacing `regions > 10`, which a scan that lost regions could still pass).
- C5: a course of 2121 pairs and the stress course are built in the bytes asked, finding their regions in a scratch whose peak is within paving_scratch and above 0; C6 holds on five layouts.
- C7: the perimeter of a region of SLABS_MOST + 1 slabs is refused with Triangles.of's text; one of SLABS_MOST has its perimeter.
- C8, C9, C10: the layouts test, the many-regions test and the 2121-pair build hold `grouped` = 4 n and, in the build, `placed` = 2 n (8484 for 4242 slabs), `tried` = n, `looked` within the budget.
- The stress course keeps its bound of a third of WORLD_MOST and its name: the index is no longer in the world's bytes. The generation reserves WORLD_MOST + one SCRATCH_MOST; test passes 1063 / box3d 118.

### Mutations
1. All-pairs scan back in regions_counting, counting `tried` per pair: `test_the_regions_of_the_layouts_the_format_allows_...` failed at its assertion "spaced: 64000 elements looked at 0, the estimate at 6074428" (206 s, the stall); `test_the_regions_of_many_regions_are_found_...` failed at "536854528 pairs compared" against 65280. Assertions, not the build.
2. (before the scratch) regions_bytes without the index: the peak test failed "layout 0: 462 elements took 80088 of 35368". Its successor, `test_regions_in_keeps_..._in_paving_scratch`, holds the peaks of both allocators to regions_bytes and paving_scratch.
4. The index taken from the world's allocator again (populate gives regions_in the world allocator as its scratch): `test_a_course_of_many_regions_is_built_in_the_bytes_asked` failed "the regions were found without the scratch" (finding peak 0 of 601280) and `test_the_stress_course_asks_a_third_...` failed the same assertion (cap 276128); the world's peak stayed within the bytes asked (the estimate's slack), so the scratch assertion is the one that sees it. Assertions, not the build.
3. The index asked with `every = false` for the marked slabs (a slab beside a ramp goes missing): `test_regions_of_gives_the_regions_a_scan_of_every_pair_gives` failed, regions [0, 1] against the scan's [0, 1, 2].

Mutations against the final code (each failed its own assertion, not the build; each reverted):
5. Scratch ceiling: the places term taken out of paving_scratch: `test_a_course_of_many_regions_is_built_in_the_bytes_asked` failed "finding the regions took 667968 of 601280" (world_cap_test:436; the finding arena is twice the bytes, so it did not run out).
6. `tried <= looked`: tried counted 1000000 a pair (looked, and so the estimate equality, unchanged): the layouts test failed "tiles: 508884000000 pairs compared for 8038377 looks" (world_cap_test:373, that assertion).
7. Grouping alone back to the scan of the slabs after each region's first, counted in `grouped`, indexed discovery kept: `test_the_regions_of_many_regions_...` passed its regions, `tried` and `looked` assertions and failed "2211840 slabs visited to group 32768" (:399); the scan-comparison test still passed (same regions).
8. The lookup: a search of all regions for each element, counted in `placed`: the 2121-pair build test failed "17998806 slabs visited to place 4242" (:432, 4242 x 4243).
9. perimeter without mesh_holds: `test_the_perimeter_of_a_region_of_more_slabs_than_a_mesh_holds_is_refused` failed "the perimeter of a region over what a mesh holds was found".

## Harvest
- [ ] decision: build-time index memory (what regions_of finds the regions with, and the element-to-region table) lives in the paving scratch that a generation reserves once (SCRATCH_MOST), passed to course_build::build; deciding (world_fits) is enclosed in temp_begin/temp_end so the build reuses it (keeps D-U3DDD7TMZXKBISHP)
- [ ] learning: laid_tops, lined and agree run only on a region of at most SLABS_MOST slabs (perimeter now asks too), so they are linear in a course with a constant of the format; `lined` repeats its edge-pair scan until no join remains; the cost of a 256-slab strip region is about 300 ms in debug, 100 ms of it each_stretch
- [ ] backlog: each_stretch, next_on, faced and the overlap loop of Triangles.of are quadratic in a region (bounded by SLABS_MOST)
- [ ] backlog: layout_fixture::hubs comment says its hubs are a region of SLABS_MOST, but they give no region (slabs do not meet edge to edge)

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 regions_of asks the index and groups linearly; tests and mutations in Evidence
- 2026-12-17 coordinator: the index goes in the scratch (course_build::build takes it), not in the world's bytes; the stress bound is back to a third
- 2026-12-17 review (astra): perimeter asks mesh_holds; grouping and the element-to-region lookup counted and bounded; the generation reserves one SCRATCH_MOST (world_fits in a temp scope); mutations re-run on the final code
