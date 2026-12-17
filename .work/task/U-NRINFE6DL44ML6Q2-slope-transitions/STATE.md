---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the ground under each profile and 9.233 m or more of the base either side is one mesh, so the wheel meets the base box only that far from the slope
  - 'every new boundary between the mesh and the base box is a verified transition: measured with the crossings test''s method, because moving a boundary is not removing it'
---

# task/slope-transitions

## Purpose
Make the ground under each hill, hump, ramp and slope that meets the dirt base one mesh with the base nearby, and verify every new boundary

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-ARKDJTATGNF7ZSHR Verify a transition at each hill, hump, ramp and slope that meets the dirt base

### Why
TODO: the need or problem, and who has it.

### Done-when
- the ground under each profile and 9.233 m or more of the base either side is one mesh, so the wheel meets the base box only that far from the slope
- every new boundary between the mesh and the base box is a verified transition: measured with the crossings test's method, because moving a boundary is not removing it

### Notes
Measured: the base onto the humps, causeway ramps and `ledge_05_ramp`, climbing only; the hills g05 to g20 both ways and g30 to g100 climbing only; the ledge 20 and 40 ramps onto the base; the side slopes `cross_g10` and `cross_g20` onto the base only and `cross_g30` both ways; the ridges only as a compound (both feet in the window). Where neither wheel leaves, the seam stray is 9.1 to 144.4 mm; where the course's wheel is thrown its rise in the launch step is 44.3 mm over the twin's. Ways not measured (132 for a bend in the wheel's run, 9 for an uneven stretch) are not shown fine by this.

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Held for the owner: the scope calls are on the sheet /opt/coding/share/darg/drive-calls/pomar-slope-scope.ask.json: the washboards, the cross slopes, the course layout and the gaps between columns, the edges the test cannot measure, and the base-to-mesh throw. The sheet asks that every new edge is measured both ways where it can be, and that each way the test cannot reach is named with its reason (NO_LINE_BOUNDARY in crossings_test.pmr). The owner is also to accept or set the PROPOSED budgets and the regression margin (Evidence, E3 and E4): none of them is derived from physics.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
The current results come first, the mutations next, the history last. Each claim says what would disprove it, and was written before the measurement it is read against.

### Current results (commit of round 3; shipped rate 240 Hz x 8, control rate 60 Hz x 4)
- E1, what is measured. crossings::boundaries finds each open flat edge between a paved mesh and a box of the course's own at the mesh's height: 67 edges, 134 ways, of which 126 have a line and are measured, entries (base onto the mesh) and exits (mesh onto the base) both; 8 have none (E5). Over the real mesh, as the wheel meets it: every measured way is rolled over the course's own regions at the crossing (keeps_the_course_as_shipped).
- E2, what it shows at the shipped rate. Entries, 59 ways: seam 0.06 to 6.56 mm, launch step 9.61 to 10.93 mm, flight 156.95 to 173.89 mm. The 37 entries whose lead holds only the base show launch 9.61 to 9.69 mm and flight about 162 to 165 mm; the 22 lateral-patch entries (below) show the rest. Exits, 67 ways: seam 0.001 to 0.023 mm, launch 0 (within 0.0001 mm), flight 4.68 to 4.70 mm: a drop of the 5.1 mm RIDES_HIGHER, which is Seam in the lists only as the wheel is thrown (worst.thrown), not for its seam. At the control rate the ride is not 5.1 mm: exits seam 6.34 to 6.36 mm, launch and flight 0; entries launch 47.07 to 51.16 mm, flight 207.85 to 252.06 mm. The throw at the base-to-mesh edge is moved, not removed: the 44 mm launch of a ramp toe became a 9.7 to 10.9 mm one at the patch's edge at the shipped rate.
- E3, the exceptions (ways the proposed budget below does not hold), by class. Shipped, 25 ways: (a) 22 lateral-patch ways: base>cause_fore@-102.0+, base>ledge_05_fore@-107.0- and 20 hill ways whose lead (9.058 m at 240 Hz, 9.233 m at 60 Hz) holds the edge of a neighbouring patch (columns 4 m or 5 m apart; 2 x 9.233 m wanted) or a column's own far edge: seam 4.96 to 6.56 mm, launch 9.68 to 10.93 mm, flight 156.95 to 173.89 mm (so 10.93 mm and 173.89 mm are the largest of any entry); (b) 3 ways on the unpaved cross slopes (cross_g20>base@-64.0-, base>cross_g30@-88.0+, cross_g30>base@-88.0-): seam 3.2 to 4.3 mm, launch and flight 0. Control, 34 ways: the 22 of (a) (seam 5.17 to 6.64 mm, launch 47.08 to 51.16 mm, flight 207.85 to 252.06 mm); 4 cross-slope ways (seam 20.4 to 46.3 mm); and 8 ramp-toe ways, whose base box stays under the patch (seam 5.9 to 26.6 mm). That a neighbouring mesh edge in the lead is what throws the 22 is likely, because the baseline of 5 to 7 m before the edge is then taken over the other mesh, and the figures sit a ride higher; it is NOT PROVEN. The cross slopes and the ramp toes are not neighbouring-column cases.
- E4, the budgets and the margin, none derived.
  - The PROPOSED budget (crossings_test.pmr proposed_budget) is a proposal for the owner to accept or set, not a bound the physics establishes. L-SJEBDN3QFM4VTTGN gives a settled height difference of 5.1 mm between a wheel on a mesh and on a box; it does not bound the impulse of the step between them, and compare() measures a wheel's separation from the seamless twin, not its height over its take-off. Exit: seam within FELT_WITHIN 3 mm (the yardstick, DESIGN section 4), launch within RIDES_WITHIN 1 mm (a tolerance, not a step), flight within RIDES_HIGHER + RIDES_WITHIN 6.1 mm; the assumption is that the wheel only drops the ride. Entry: seam within 3 mm; launch and flight as an ideal ball of radius R = 0.375 m at v = 14 m/s climbing a corner of s = 5.1 + 1 = 6.1 mm with no loss at the impact: climb = v * sqrt(2 s / R) = 2.525 m/s, launch step within climb x period (10.52 mm at 240 Hz), flight within climb squared over 2 g (0.325 m). The assumptions are that the step reads as the ride and a corner of that height, that the climb is no more than an ideal corner's, and that the measured launch step and flight stray map to that climb and its apex; none is shown.
  - Control rate: CONTROL_EXIT (seam 6.4 mm) and CONTROL_ENTRY (seam 0.13 mm, launch 49.2 mm, flight 236 mm) are the most each class measured, to a hundredth of a millimetre past (the entry figures to a tenth): proposals as well, NOT DERIVED, since nothing derives the ride at 60 Hz (over the 42 mm the 5.1 mm gives).
  - The regression margin (HELD_MARGIN) is what the code does: a held way may measure 2 % of each held figure past it, per figure. A 5 mm seam may grow 0.1 mm, a 170 mm flight 3.4 mm, and a figure held at 0 (the cross slopes' launch and flight, the control exits' and toes') may not grow at all. It is not derived and not argued for: the owner is to set it.
- E5, the 8 ways with no line, each with its reason, asserted by kind (bent, uneven) and by the stated shape being in the lead (blocked_by; a shape without a plan, as the ridge and the rock, by its position to a metre either side of the lead): base>hump_aft@-128.0- (bent: the washboard w1's first ridge, z -120.25); base>hump_aft@-54.0- (uneven: kerb_h19, x -48 to -36, z -137 to -131); base>hump_fill_2@-66.0+ (uneven: rubble_03 at x -75.1, z -150.06); base>cause_aft@-102.0+ (uneven: the line at z -129.35 is beside ledge_20_top, x -121 to -107, z -137.5 to -123.5, in its lead); base>ledge_10_fore@-107.0- and base>ledge_20_fore@-107.0- (uneven: the causeway's banks, 0.6 m, x -102 to -90: cause_bank_2 at the line z -175.5 and cause_bank_4 at z -150.5); base>hill_g20_aft@-68.0- (uneven: hill g10's down ramp, x -64 to -52, z 26 to 46, at the line z 31); base>hill_g30_aft@-84.0- (uneven: hill g20's down ramp, x -80 to -68, z 16 to 26, at the line z 25). Not shown fine by this: they are not measured.
- E6, the slopes' curbs (world_files_test.pmr, the _hills_, _humps_ and _causeway_and_ledges_ tests, each rate; the 15 jump curbs by count as before). 56 curbs, asserted by identity (slab and x of the side) against a list derived from the layout: hills 7 x 4 = 28, humps (h05 and h10 up, top and down, two sides = 12; h15 up and down = 4) = 16, causeway 4, ledges 8. What is covered, and nothing else: the outward drop of a wheel off the mesh onto the base at 14 m/s, at two spots on each curb and four phases of the step, compared step by step with the course as it was (the slopes' shapes alone on the base, the ground they are paved with left out; for a ramp's side that is the old hull's own side profile), each difference within a bound derived from the 5.1 mm ride alone (Bounds.of). Not covered: a wheel climbing onto the mesh from the base (the crossings' ways), the stretches' ends, the whole length of each curb, other speeds or angles, the ground-level edges of the patches (measured in E1). The shortest curb is the hill g100's, 0.10 m (its 100 % slope rises CURB, 0.1 m; g60 0.17 m, g45 0.22 m): the 20 mm CROSS_WITHIN aiming tolerance is a fifth of it and a crossing may be 5 mm from its end (the spots are 25 mm in); the jumps' 0.22 m, the old figure, is the jumps' only. Three things were needed to make the comparison fair, and are findings: a wheel put down 14 m before a side of a 12 m mesh starts on the base and crosses the far edge (the entry throw), a 492 mm difference that is not the curb's, so the run starts 6.5 m before the side (SLOPE_RUN_BACK); the hills' columns are 4 m apart, so a wheel watched for 4 m hits the next column's wall, so SLOPE_FELT is 3 m; at the control rate the matched-step height gap includes what a wheel falling in at a ramp's side falls in a step, so fall_in * period is added to the height bound as to ride_within (zero for the jumps).
- Results: 977 tests pass, 0 fail (the same count as round 2: the tests are rewritten, not added); check, smoke and fmt pass.

### Mutations (each: what it was, the assertion that failed, then reverted and passed)
- M1, the measured world keeps the course's own regions. Defect: reaching() keeps a region only when a marked member meets the line. Failed: 'NOT THE COURSE'S OWN' for 220 ways and the final assertion '198 ways are not as they are known to be'; the build compiled.
- M2, the edges by identity. Defect: boundaries() skips every edge facing z. Failed: 'NOT FOUND edge' for each lost edge, then the edge assertion '... edges of the patches the layout gives are not found as crossings', before the count assertion (which would also fail: 163 found of 182).
- M3, the edges by identity, with the base in pieces. Defect: the base cut into four boxes 3 mm clear of the hill and hump columns' patches (more than the 1 mm LEVEL, so paving does not weld the base to them). Failed: 16 of the 67 edges NOT FOUND (the second shape of the crossing is base_east and so on, not 'base'); the edge assertion, before any roll. This mutation does not read what a wheel does leaving a patch with no box under it.
- M4, the edges by identity, with a proud patch. Defect: hill_g05_fore laid 4 mm proud. Failed: 3 edges NOT FOUND (the patch is no longer one region with its ramp). The slopes' curb test does not see this defect: the patch's ends are at ground level and skipped, and the curb count and names are unchanged.
- M5, the budgets by metric. Defect: sub_steps 8 to 2 in world_settings.json. Failed (shipped): 'OFF ...: flight over its held figure' for 10 held entries, 'OFF cross_g20>base@-64.0-: seam over its held figure', and 'NO BOUND' and 'NEW seam' for cross_g10>base@-40.0- (seam 3.78 mm over the 3 mm budget, a way the finer step had fixed); then 'ways are not as they are known to be'. The launch and the exits' budget did not fail at that step. With sub_steps 1, 92 ways were off: the exits' seam 4.9 mm and flight 4.9 mm (an earlier run, before each figure was named).
- M6, the reasons of the unmeasured ways. Defect: base>cause_aft@-102.0+ stated as blocked by ledge_40_ramp (the earlier, wrong reason). Failed: 'REASON base>cause_aft@-102.0+: ledge_40_ramp is not in its lead'.
- M7, the slopes' curbs by count (round 2). Defect: hill_g30_up unmarked. Failed: '54 curbs, 56 derived' (now the identity: GONE curb: hill_g30_up@...).
- M8, the slopes' curb path comparison: the height bound. Defect: the fall_in * period term dropped from Bounds.of's height. Failed (control rate): 'hill_g30_up curb at 0.25000003', the height 11.445 mm over its bound 11.137 mm; the shipped rate passed. Shows that the relaxed bound is needed at 60 Hz and that the assertion reads it.
- M9, the slopes' curb path comparison: the mesh. Defect: every mesh height laid 3 mm higher (paving.pmr height()): refused by the course's loader (a start 3 mm under the ground), not by the comparison; 1.5 mm higher: the comparison failed 'the wheel did not land' at hill_g05_fore (a 1.5 mm step is no drop), a precondition in the comparison and not its ride or height bound. Neither is the intended assertion on the ride, so M8 is the evidence for the bound.

### History (superseded; kept so the numbers are not read as current)
- Round 1 (commit 1b7b69d): the exits were measured over a reduced world that had lost the mesh (reaching() kept marked elements only), so they read a seam of 0.17 mm and were not listed; the claim C1 (the 182 crossings hold the boundaries; CROSSING_COUNT would change if a slab were removed) was a count, not a disproof of anything but a count change, and is replaced by E1 and M2 to M4. The C3 mutation (a base carved clear of hill_g10's ground) was read against that world: it failed '35 ways are not as they are known to be' with NEW seams on exits that are known seams now; it is replaced by M3, which reads the edge inventory, and what a wheel does leaving a patch with no box under it has not been measured since (the claim for keeping the base under each patch: a mesh with no box under it strays the 5.1 mm ride over FELT_WITHIN, rolling off it).
- Old build, slope toes on the base: seam 9 to 144 mm at 60 Hz (3 mm at 240 Hz), launch up to 44 mm, flight up to 184 mm. New build, each slope welded to its 10 m ground patch: toe seams 0.002 to 0.46 mm at the shipped rate. At the control rate 8 ramp-toe ways stay known seams (5.9 mm g05, 16.7 mm g10, 26.6 mm g20 and ledges; 29.9 mm in the old build) because the base box stays under the patch; they are in FIXED_BY_THE_FINER_STEP.
- Not paved: the cross slopes (turned, paving carries only unturned ramps) and the washboards w1 and w2 (a 64 or 48 slab region costs 10 to 13 s per way to measure against a 10 s test timeout). Columns closer than 2 x 9.233 m: the causeway and ledges 5 m apart laterally, the hill columns 4 m, the ledge gaps 6 m; humps merged by fills; the ledge fore patches 2 to 4 are 6 m; the last ledge top ends in a cliff.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: patches overlay the base box (equal tops) rather than carving it; carving leaves no box under the ground, and what a wheel does leaving such a patch is not measured. washboards and cross slopes stay unpaved, owner to judge.
- [ ] learning (correctness): the seamless twin follows real heights, so a pure height step shows as Bent/Uneven with no line, not as a seam; the seam criterion sees only ride and contact differences.
- [ ] learning (correctness): the edge from base box onto a mesh throws a wheel (launch step 9.7 to 10.9 mm, flight 157 to 174 mm at the shipped rate) and the mesh onto the base drops it 4.7 mm; the welded slope toe removes the 44 mm launch but moves a smaller one to the patch edge. Why the 22 lateral entries throw more is not proven.
- [ ] learning (performance): measuring a crossing grows steeply with paved region size (64 slabs about 13 s a way); cause not found, perf is not allowed on this host.
- [ ] learning (toolchain): the solidity check of a paved shape passes while each piece is 0.2 m thick; a thinner paved ridge (the washboards) would need the check to skip paved shapes, which is not done here.
- [ ] learning (correctness): a measurement that restricts its reduced world to marked elements measures a world that is not the course's: keep a whole region whenever any member reaches the line, and assert it (keeps_the_course_as_shipped).
- [ ] learning (development friction): an edge inventory by identity (derived from the layout), and the reason of each unmeasured way asserted, catch a finder defect or a wrong claim that a count misses; a carving margin must exceed LEVEL (1 mm) to cut the weld.
- [ ] learning (FFI / Box3D): nothing separates pomar from Box3D here: the 5.1 mm mesh ride and the control rate's different ride are Box3D's contact behaviour, read through the pomar probes.
- [ ] backlog: pave the washboards or speed up the crossing measurement; pave the cross slopes by letting paving rise along x; remove the base-to-mesh edge throw; the course edge and the 5 m column spacing are findings; measure a patch with no box under it.

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 slopes, humps, causeway and ledges are paved with 10 m patches; boundaries() in sim/crossings measures every mesh/base edge; lists re-baselined; 971 tests pass
- 2026-12-17 round 2: whole regions kept in the measured world, edges asserted by identity, bounds per seam/launch/flight, slopes' curbs compared; 977 tests pass
- 2026-12-17 round 3: budgets proposed not derived, regression margin recorded as coded, throw ranges and exception classes corrected, unmeasured ways asserted by reason, curbs asserted by identity, Evidence rewritten
