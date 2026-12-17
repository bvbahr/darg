---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-17
success_criteria:
  - the arenas' sizes come from a measure or carry a stated margin, and a test fails before the cap does
---

# task/stage-arenas

## Purpose
The stage's arenas hold a heavier vehicle or course than today's with a stated margin or a measure

## Scope
In: the stage's kept and meshes arenas in src/main.pmr, and tests of their formulas against heavier loads
Out: src/drive/session.pmr's generation arenas (task world-arenas); the other arenas of main

## Context & constraints
The formulas (kept_bytes, build_bytes) already scale with the vehicle and course; the arenas are sized from them, so the use of 84 and 88 percent is the formulas' slack. A debug build lets an arena grow to 4 times its cap; tests and release fail at it.

### Origin
Promoted from backlog: B-B5HVADBJDAYJSOUK Give the stage's arenas headroom or size them by measure

### Why
The stage's kept and meshes arenas are used to 84 and 88 percent of their formulas with the real 4x4 on the real course; a heavier vehicle or course fails at the cap.

### Done-when
- the arenas' sizes come from a measure or carry a stated margin, and a test fails before the cap does

### Notes
Sized by the formulas plus a stated quarter (stage::room_for), not by a dry-run measure: the exact triangle count of a hull needs the hull built, and a cap costs only address space.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- mise run check ok; mise run test 955 passed, 0 failed; mise run smoke ok (9 GL tests). Exit memory report, real 4x4 on the real course: stage 79 KB cap 84% -> 99 KB cap 67%, meshes 1.9 MB cap 88% -> 2.4 MB cap 70% (both off the report's 80% flag). Stage.build itself runs in arenas capped at kept_bytes/build_bytes: the real 4x4 on the real course in main_test.pmr's GL test (one pair of arenas for each of its two stages), and a made vehicle (120 models, 400 parts) and course (150 elements up to 80-point hulls, 60 markers of 7 colours, 20 hull targets) in stage_test.pmr's GL test. Mutations: a stray 800 KB allocation in Stage.build fails both GL tests at "stage is full"; pieces_bytes without its factor 2, and shape_bytes with floats counted once, fail at the arena's cap; dropping ALIGN_MOST from pieces_bytes does not fail (the formula carries more slack than its alignment term)
- astra review: round 1 ready after 3 fixes (9750287); round 2 all resolved, ready after an evidence count and a decision's wording (fixed by the lead)
- merged as d82212f (PR #84), CI green on 2f39b05

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision → D-E6FINCXVTIV2VRQN: the stage's arenas are capped at room_for(formula), a quarter over each formula, because a cap only reserves address space, tests run Stage.build in arenas capped at the formula itself so a formula outgrown fails a test while the program still runs, and a use at the formula then stands at the exit report's 80 percent flag; a quarter over a dry-run measure because the exact triangle count of a hull needs the hull built, and pomar's rt/memory.h recommends a quarter over reach; refs: src/stage/stage.pmr#room_for
- [x] learning → L-U2E4HUR6KOO5TLSK amended: its inference that a heavier load fails at the cap is corrected: the formulas scale with the load, so the 84 and 88 percent are their slack; only a formula that undercounts fails, which two loads (the real one and a made heavier one) held to the formulas do not rule out but make less likely

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 stage-arenas done: room_for margin in main.pmr, stage_test.pmr, evidence and harvest
- 2026-12-17 phase execute → finalize
