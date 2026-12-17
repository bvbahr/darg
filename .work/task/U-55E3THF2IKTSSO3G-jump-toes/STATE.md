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
- new mesh-to-box/hull boundaries: none (ABUTMENT_COUNT 0 holds): the kickers, the table and the downramp are marked paved, so each toe lies inside a mesh; the regions are j1_approach+kicker, table+downramp+landing, j2_approach+kicker, whose outer edges are the course's ends (z -150, 130) with no shape beyond, so no boundary is nearer than 9.233 m because none exists

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: a toe is welded by an opt-in content flag paved on an element, not by paving every ramp whose toe meets a flat slab, which would pull about 40 other crossings (hills, humps) into the mesh
- [x] decision: the table is marked paved with the ramps, since the j1 table-to-downramp boundary sits 5.5 m from the landing toe, under the 9.233 m lead, and would be a new box-to-mesh boundary
- [x] learning: toolchain and correctness: paving needed sloped slabs (height by z, level slabs laid at one mean), and every flat-only assumption (probes stands_on, start_check corners, the look test's box bounds and flat top_area) was a place to find from the tests, not the compiler
- [x] learning: separating pomar from Box3D: the mesh is built in pomar from shared vertices, so a weld is a property of the point list and measurable in pure pomar; Box3D only has to be fed triangles that share vertices, and drops collapsed ones silently; the FFI stays untouched
- [x] learning: development friction: a marked shape that finds no slab to weld to is built apart without a word, so a test names the shipped marked elements; performance: no measured change, the three regions add 3 meshes
- [x] backlog: the unmarked ramps (hills, humps, ledges) still cross a box or hull to the mesh at the seams the crossing test lists as known; a flag per element does not scale

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 jump toes paved as meshes; evidence recorded
- 2026-12-17 phase execute → finalize
