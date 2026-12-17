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
finalize: the lead reviews the commit; the owner is told the jumps' collision changed from boxes and hulls to mesh triangles (crests differ by a few mm in launch)

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- toe strays, shipped rate, before (seam/launch): j1_approach>j1_kicker 26.96/44.35 mm, j1_landing>j1_downramp 26.97/44.35 mm, j2_approach>j2_kicker 54.5/0 mm; after, paved as one mesh: 0.0114/0.0 mm, 0.0127/0.0 mm, 0.0211/0.0 mm; control rate 0.0115, 0.142, 0.0124 mm (all flight 0.0). j1_table>j1_downramp (a flight entry, seam 0.1-0.96, flight 100-258 mm before) now seam 0.0035, launch 0.0001, flight 0.0042 mm, so it left KNOWN_FLIGHT. Command: mise run test -- --run test_a_wheel_rolls_over_every_shipped_crossing_as_it_is_known_to -v; CROSSING_COUNT 95 and the unreached counts 132/9 hold; 957 tests pass, check, fmt, smoke pass
- new mesh-to-box/hull boundaries: none, shown by the walk of each region's outline (paving::perimeter), not by ABUTMENT_COUNT 0, which cannot see a lateral step. Every open edge is a wall (the kickers', table's and downramp's sides and the table's front and crest ends, 1.22 or 2.02 m over the dirt base, nothing drivable) or a curb of 20 mm down to `base`, the dirt box, the step the approach and landing boxes had: 9 curb stretches, 8.0 m from the toes' centreline (under 9.233 m; the same step as before) at the approaches' and landing's sides, and their far ends at 144.5 and 102.5 m. Test: test_the_jumps_meshes_are_beside_the_base_and_nothing_else (3 marked regions, every shape beside any slab is `base`) and test_a_wheel_rolls_off_each_curb_of_the_jumps_meshes_as_it_did_before (both rates, 9 curbs, 2 spots each, 4 phases, watched 4 m past): the ball rides 5.0 mm higher on the mesh than on the box (L-SJEBDN3QFM4VTTGN) and the curb adds at most 0.35 mm (shipped rate) and 0.04 mm (control) to its stray, held to 3 mm
- the jumps' flights: test_a_wheel_flies_off_each_jump_as_it_did_before (both rates) pins a ball at 23.6 m/s (j1) and 27.8 m/s (j2) over the paved kickers against the unpaved: crest height within 0.04 m, climb within 0.08 m/s, apex within 0.045 m, landing within 0.5 m of the paved landing as measured (measured differences 8 to 29 mm, 0.02 to 0.05 m/s, 10 to 29 mm, 0.15 to 0.24 m). At the shipped rate j1's unpaved ball grazes the table's end (lands z 21.8) and the paved one clears it (z 27.6)
- review fixes: highest_at starts from the requested z (ramp hulls in any corner order); touching ramps of different rises are refused, naming both; a marked element that cannot be paved is refused at build, naming the element and the key (documented in course.pmr's Element); mutations each fail a test: highest_at taking the first point, agree removed, marked_all_paved removed. 966 tests pass, check, fmt, smoke pass

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: a toe is welded by an opt-in content flag paved on an element, not by paving every ramp whose toe meets a flat slab, which would pull about 40 other crossings (hills, humps) into the mesh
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
