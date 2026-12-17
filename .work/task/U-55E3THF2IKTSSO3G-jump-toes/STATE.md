---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - each jump toe's approach or landing box and the toe's first stretch of slope are one mesh
  - 'every new boundary between the mesh and a box or hull is a verified transition: measured with `test_a_wheel_rolls_over_every_shipped_crossing_as_it_is_known_to`''s method (the seamless twin, the seam, launch and flight read separately), and 9.233 m or more from the toe, or the task is not done'
---

# task/jump-toes

## Purpose
A wheel rolls from each jump toe's approach or landing box onto its ramp without a seam's stray

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-3NSJIC6VW45WEOI3 Verify a transition at each jump toe, where a wheel rolls from a lone approach or landing box onto a ramp

### Why
TODO: the need or problem, and who has it.

### Done-when
- each jump toe's approach or landing box and the toe's first stretch of slope are one mesh
- every new boundary between the mesh and a box or hull is a verified transition: measured with `test_a_wheel_rolls_over_every_shipped_crossing_as_it_is_known_to`'s method (the seamless twin, the seam, launch and flight read separately), and 9.233 m or more from the toe, or the task is not done

### Notes
The wheel rolled from `j1_approach` onto `j1_kicker`, from `j1_landing` onto `j1_downramp` and from `j2_approach` onto `j2_kicker` strays from the same wheel over a seamless mesh of the surface by 27.0, 27.0 and 54.5 mm in the seam. Where the course's wheel is thrown (both j1 toes) its rise in the launch step is 44.3 mm over the twin's; at `j2_approach` neither wheel leaves. Paving each approach box into a mesh together with the toe's first stretch of slope would weld the seam, where one hull for toe and approach would still end at its own edge against the next box. Partial paving only moves the box-to-mesh boundary, which is itself a crossing: the made apron's mesh onto hull strays 5.0 to 151.5 mm.


## Next
Open the PR

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- toe strays, shipped rate, before (seam/launch): j1_approach>j1_kicker 26.96/44.35 mm, j1_landing>j1_downramp 26.97/44.35 mm, j2_approach>j2_kicker 54.5/0 mm; after, paved as one mesh: 0.0114/0.0 mm, 0.0127/0.0 mm, 0.0211/0.0 mm; control rate 0.0115, 0.142, 0.0124 mm (all flight 0.0). j1_table>j1_downramp (a flight entry, seam 0.1-0.96, flight 100-258 mm before) now seam 0.0035, launch 0.0001, flight 0.0042 mm, so it left KNOWN_FLIGHT. Command: mise run test -- --run test_a_wheel_rolls_over_every_shipped_crossing_as_it_is_known_to -v; CROSSING_COUNT 95 and the unreached counts 132/9 hold; 957 tests pass, check, fmt, smoke pass
- new mesh-to-box/hull boundaries: none, shown by the walk of each region's outline (paving::perimeter), not by ABUTMENT_COUNT 0, which cannot see a lateral step. Every open edge is a wall (the kickers', table's and downramp's sides and the table's front and crest ends, 1.22 or 2.02 m over the dirt base, nothing drivable) or a curb of 20 to 100 mm down to `base` (20 mm on the approaches and landing, up to 100 mm on the low part of a ramp's side), the dirt box, the step the approach and landing boxes had: 15 curb stretches (stretches split where they cross 100 mm, so the low first 0.37 m / 0.22 m of the ramp sides count), 8.0 m from the toes' centreline (under 9.233 m; the same step as before) at the approaches', landing's and low ramp parts' sides, and the far ends at 144.5 and 102.5 m. Test: test_the_jumps_meshes_are_beside_the_base_and_nothing_else (3 marked regions, every shape beside any slab is `base`) and test_a_wheel_rolls_off_each_curb_of_the_jumps_meshes_as_it_did_before (both rates, 15 curbs, 4 phases, paths of paved vs boxes compared at launch, in flight and at landing, each bounded by the 5.1 mm ride (L-SJEBDN3QFM4VTTGN), gravity and the step, not by the result). The wheel is put down 14 m before the edge (not 4 m: 4 m is how far either side of the edge it is logged). On a ramp's side, which falls across its way, it is aimed uphill for each phase so that it crosses the edge at the spot meant, and the crossing (across, speed across) is recorded for both builds and asserted: off the spot at most 1.8 mm, between builds at most 1.8 mm (bound 20 mm); speeds across apart at most 0.0044 m/s (bound 0.041 at 240 Hz, 0.164 at 60 Hz). Distinct points: a quarter and three quarters of the short low parts (0.22 to 0.37 m), the middle and 1 m in from the end nearest a toe on the long ones. Lags are asserted as the derived bound plus the measured start drift (the mesh's wheel is 0.0265 m/s faster 4 m before the edge), both printed: before either wheel touches the ground, the ride alone, 5.1 mm (the residual already has the start's distance and the predicted drift taken off), measured at most 0.9 mm; from the first touch on, 5.1 mm plus one step's travel (the time-of-impact stop, solver.c:554-567, plausible, not shown for these runs) plus drift: 71 mm at 240 Hz (measured at most 7.4 mm) and 246 mm at 60 Hz (measured 122.6 mm). Each measured figure is the largest absolute longitudinal difference between the two builds' wheels, drift-adjusted, from the first touch onward, not a direction: it does not say the paved wheel is behind. Both exceed the 5.1 mm ride; the 60 Hz one is within a step's travel (233 mm). Ride at the edge 5.0 mm (ramp sides vary by what a step of the slope lowers a wheel, 3.1 to 9.7 mm, bound 5.1 plus 1 mm plus the fall in a step). An earlier figure of 126 mm at 240 Hz compared different steps of the two rolls and was wrong
- the jumps' flights: test_a_wheel_flies_off_each_jump_as_it_did_before (both rates) rolls a ball at 23.6 m/s (j1) and 27.8 m/s (j2) over the paved kickers from 4 phases and pins the paved crest height (+-1 mm), climb (+-0.01 m/s), apex (+-5 mm) and landing (+-2 cm) of each phase on its own, a regression pin, not a bound on the difference (the hull's ball is printed, not asserted): the paved ball is 5 mm higher at the crest (the ride) but at the shipped rate climbs up to 0.047 m/s faster (j1 phase 0; control flights reach 0.056 m/s) and its apex there is 28 mm higher (j1 phase 0; the 66 mm is j2 at the control rate); that is more than the ride. The change makes three welded regions (j1 approach and kicker, j1 landing with table and downramp, j2 approach and kicker); j2's separate landing stays a box. The shipped j1 landing moved from z 21.8 (hull, grazes the table's end) to z 27.6 (paved, clears it) in phase 0 of 4; in the other three both land at z 22.1
- review fixes: highest_at starts from the requested z (ramp hulls in any corner order); touching ramps of different rises are refused, naming both; a marked element that cannot be paved is refused at build, naming the element and the key (documented in course.pmr's Element); mutations each fail a test: highest_at taking the first point, agree removed, marked_all_paved removed. 966 tests pass, check, fmt, smoke pass
- astra review: rounds 1 to 5; round 5 ready after fixes (made in c63643b) and the owner's decisions; the owner sheet was reviewed by astra and revised to its wording
- owner (2026-12-17, sheet pomar-jump-toes): the curbs keep their old steps, the criterion counting new crossing places (D-ZX37Q4KAYLOAVZXA); j1's changed phase-0 flight is accepted as the regression baseline; the 60 Hz post-touch difference is recorded as unexplained and bounded, not holding the shipped rate, with no backlog item
- merged as #93 (36a7648): CI green (run 49969879449, 15m30s); local test 971/0 on the merged tree

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: a toe is welded by an opt-in content flag paved on an element, not by paving every ramp whose toe meets a flat slab, which would pull about 40 other crossings (hills, humps) into the mesh
- [x] decision: the owner's call, a crossing's lead is owed by new crossing places, not by a change of collision representation (D-ZX37Q4KAYLOAVZXA)
- [x] decision: the table is marked paved with the ramps, since the j1 table-to-downramp boundary sits 5.5 m from the landing toe, under the 9.233 m lead, and would be a new box-to-mesh boundary
- [x] learning: toolchain and correctness: paving needed sloped slabs (height by z, level slabs laid at one mean), and the flat-only assumptions (probes stands_on, start_check corners, the look test's box bounds and flat top_area) did not fail to compile: reading found most, and a review found three more (L-W2OLYADKEYSAV6VI)
- [x] learning: the crossing finder and stands_on see only same-height vertex meetings, so lateral 20 mm curbs to the base are never inventoried, a general blind spot (L-D5ZK4B7H2Y46SZ4H)
- [x] learning: separating pomar from Box3D: the mesh is built in pomar from shared vertices, so a weld is a property of the point list and measurable in pure pomar; Box3D only has to be fed triangles that share vertices, and drops collapsed ones silently; the FFI stays untouched
- [x] learning: development friction: a marked shape that finds no slab to weld to was built apart without a word, so the build now refuses it, naming the element and the key; performance: no measured change, the three regions add 3 meshes
- [x] backlog: the unmarked ramps (hills, humps, ledges) still cross a box or hull to the mesh at the seams the crossing test lists as known; a flag per element does not scale

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 jump toes paved as meshes; evidence recorded
- 2026-12-17 phase execute → finalize
- 2026-12-17 review fixes: curb perimeter inventory, ramp rises, highest_at, refused marks, flight pin, records
- 2026-12-17 round 2: curb trajectory comparison, low ramp parts as curbs, flight pins, records narrowed
- 2026-12-17 round 4: pre-touch lag held to the ride alone; the one full-suite failure seen in round 3 was the cost gate of the 4x4 (step_rate_test.pmr judge_cost: 95th percentile 4.574 ms against 1 ms, finished in 9.33 s), not a 10 s timeout, under a host load average of 38 to 68; passes alone, cause not established
- 2026-12-17 round 3: curb crossings aimed and asserted, lag allowance from the first touch, per-phase flight pins, records trimmed
- 2026-12-17 owner's calls applied: old-step, accept, note
- 2026-12-17 merged pomar: stage_test's new Element literal takes paved = false
