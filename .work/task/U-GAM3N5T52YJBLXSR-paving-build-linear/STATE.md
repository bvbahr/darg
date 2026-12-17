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
Out: each_stretch, next_on, faced and the overlap loop of Triangles.of (quadratic in a region, bounded by SLABS_MOST, not named by the unit); marked_all_paved and course_world::paved_at, which scan the regions for each element (bounded by what WORLD_MOST lets through).

## Context & constraints
A region has at most SLABS_MOST (256) slabs, and Triangles.of refuses a larger one before laid_tops, lined and agree run, so each of those is bounded by 256 slabs a slab and linear in the course; regions_of runs on the whole course, before any cap, and was the one that is quadratic in it (the scan of every pair, and the grouping that scanned the elements after each region's first).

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
Mutation planned for C1 to C3: restore the scan of every pair in regions_counting (counting `tried` for each pair); expected to fail C1 (`looked` 0 against the estimate's) and C2 (`tried` over `looked`), by the assertions of the tests, not the build.

### Derivations
- Budget: looks_budget(n) = LOOKS_PER_ELEMENT * n = 512 n (paving). `looked` is bound by it because regions_of asks what paving_estimate asks, and world_fits refused a course over it.
- Strips: a slab of a strip of L butted slabs has its neighbours in the strip beside it, 0.1 m from the next strip (over what meets), so each pair of neighbours is asked of both, 2 (L - 1) a strip; 128 strips of SLABS_MOST. Pairs: one neighbour a slab, n asked.
- Scan: n (n - 1) / 2 pairs, 2.0e9 for 64000 slabs, against 3.3e7 looks allowed.
- paving_scratch(n): the plans, places and boxes of the slabs, the indexes of both groups, and now the three tables of n ints that finding the regions takes; regions_bytes(n): a region for each two slabs and their n slab places. Both are the arithmetic of what is allocated, not a run. A generation reserves paving_scratch twice (deciding in world_fits, finding the regions in build), as an Allocator cannot be reset (only an Arena has temp_begin/temp_end, which a generation's allocator hides).

### Results
- The regions of the layouts the format allows (spaced lattice 64000, column 3000, tiles 64000, decks), the strips and the pairs: C1 to C3 hold (the test passes in about 2 s in total, debug).
- Same regions as the scan of every pair, on 17 layouts and a ramp between two slabs (C4): at least 10 regions found.
- C5: a course of 2121 pairs and the stress course are built in the bytes asked, finding their regions in a scratch whose peak is within paving_scratch and above 0; C6 holds on five layouts.
- The stress course keeps its bound of a third of WORLD_MOST and its name: the index is no longer in the world's bytes.

### Mutations
1. All-pairs scan back in regions_counting, counting `tried` per pair: `test_the_regions_of_the_layouts_the_format_allows_...` failed at its assertion "spaced: 64000 elements looked at 0, the estimate at 6074428" (206 s, the stall); `test_the_regions_of_many_regions_are_found_...` failed at "536854528 pairs compared" against 65280. Assertions, not the build.
2. (before the scratch) regions_bytes without the index: the peak test failed "layout 0: 462 elements took 80088 of 35368". Its successor, `test_regions_in_keeps_..._in_paving_scratch`, holds the peaks of both allocators to regions_bytes and paving_scratch.
4. The index taken from the world's allocator again (populate gives regions_in the world allocator as its scratch): `test_a_course_of_many_regions_is_built_in_the_bytes_asked` failed "the regions were found without the scratch" (finding peak 0 of 601280) and `test_the_stress_course_asks_a_third_...` failed the same assertion (cap 276128); the world's peak stayed within the bytes asked (the estimate's slack), so the scratch assertion is the one that sees it. Assertions, not the build.
3. The index asked with `every = false` for the marked slabs (a slab beside a ramp goes missing): `test_regions_of_gives_the_regions_a_scan_of_every_pair_gives` failed, regions [0, 1] against the scan's [0, 1, 2].

## Harvest
- [ ] decision: build-time index memory (what regions_of finds the regions with) lives in the paving scratch that a generation reserves, passed to course_build::build, not in the world's bytes (D-U3DDD7TMZXKBISHP); the generation reserves it twice because an Allocator cannot be reset
- [ ] learning: laid_tops, lined and agree run only on a region of at most SLABS_MOST slabs, so they are linear in a course with a constant of 256; the cost of a 256-slab strip region is about 300 ms in debug, 100 ms of it each_stretch
- [ ] backlog: each_stretch, next_on, faced and the overlap loop of Triangles.of are quadratic in a region (bounded by SLABS_MOST)
- [ ] backlog: marked_all_paved and course_world::paved_at scan all regions for each element (bounded by WORLD_MOST)
- [ ] backlog: layout_fixture::hubs comment says its hubs are a region of SLABS_MOST, but they give no region (slabs do not meet edge to edge)

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 regions_of asks the index and groups linearly; tests and mutations in Evidence
- 2026-12-17 coordinator: the index goes in the scratch (course_build::build takes it), not in the world's bytes; the stress bound is back to a third
