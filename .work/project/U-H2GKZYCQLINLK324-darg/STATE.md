---
phase: execute
owner:
  - BR
  - claude
created: 2026-12-16
awaiting: owner
success_criteria:
  - Slice road-and-surfaces is delivered, after which the Goose line pauses (D-2KI4ZHH34JFLZM2U)
  - A written evaluation of Goose, drawn from the project's learnings up to the pause, is in the owner's hands for the go/no-go on a game
  - The owner has decided whether darg becomes a game, and whether the Goose line resumes or ends
---

# project/darg

## Purpose
A vehicle-physics playground in Goose that also evaluates Goose as a whole. The owner then decides whether darg becomes a game. It is a variant of skelly and mork that deliberately does not follow their path.

## Scope
In: TODO
Out: TODO

The milestone stays open during the pause. If Goose ends, scrap its unfinished slices and milestone before closing the project; if it resumes, revisit the project's scope and criteria.

## Context & constraints
Three lines build the same game, so the go/no-go also compares languages. The written evaluation has a preliminary one to start from, at S4: gpc21:/opt/coding/share/darg/language-comparison/report.md.

The owner's weights for it (2026-12-17): two-way calls with C, a fast and informative edit and build loop, and mistakes caught before the program runs. Measure those three most closely, and test per-frame memory with them, which the preliminary comparison did not. The owner finds pomar nicest to work with, Goose least nice and C3 nicest to read, and worries less about pomar's age than about its closed development (one commit per release).

How much memory safety weighs depends on the code, in the owner's view (2026-12-17): less in low-stakes game code, a great deal in engine and server code, where Goose is likely the strongest of the three. So the evaluation judges the languages for each kind of code, not once for all.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Held: darg is set aside in all three lines (D-E5E3UPSPKABPTCNF); only the owner's word resumes it. On resuming, first ask the owner which line continues and whether the success criteria still fit. Goose then picks up at slice/road-and-surfaces, on its branch, whose sheets s5a-step7 and s5a-step8 wait on the owner.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 Owner: no cornerstones until milestone 1 is complete (B-5CH27PXD6MLYRGBK). Remote is the public GitHub repo; CI checks every pull request.
- 2026-12-16 drive: parallel 3 — S1 coder and S2 research running; web-export review done, recorded as backlog.
- 2026-12-16 drive: S2 research merged (7c2927f); its three owner calls drafted on a sheet, astra reviewing.
- 2026-12-16 drive: S2 owner sheet out; W and S3 opened with design-only research running beside S1 (3 slots).
- 2026-12-16 drive: S1 code in, draft PR #1 with CI running; Opus render step started (slots: S1 render, W design, S3 design).
- 2026-12-16 drive: W and S3 designs merged; S3 owner sheet out; S2 rework from skelly and a goosew shadow-run spike (owner's ask, task U-3G55MK4JJQXQBAJU) started beside the S1 render step.
- 2026-12-16 drive: goosew shadow job merged (PR #3); S2 back for review fixes; S3 fixing butt seams; W in second fix round
- 2026-12-16 drive: W merged (PR #2), harvested and closed; box car removal moved to S4; S3 seams fixed, merging main before review; S2 fixing review
- 2026-12-16 drive: S2 merged (PR #5); S4 opened as U-G5LR22KCG5ZHPFIS
- 2026-12-16 drive: grid moire (#10) and dynamic props (#14) merged; ramp-toe approved after six rounds
- 2026-12-16 drive: ramp-toe seam (#9) merged; S4 in rework after review (W gates restored)
- 2026-12-16 drive: owner answered the S4 sheet: W gates revised as astra recommended; feel 'carry on' with notes for S5a; grid, left-hand drive, midtones, rubble and free camera kept
- 2026-12-16 drive: S4 merged (PR #17); opened S5a U-YBIF2NZT4IYC7AO6, S5b U-UDMA444MQHUP43DM, S5c U-MECBQ66COWG2SLAR
- 2026-12-16 drive: owner prefers an open differential per axle for S5a's drift question, with a lockable mode wanted for the 4x4; the S5a designer measures both modes once S5c's revision reports (parallelism 1)
- 2026-12-16 owner: drive parallelism is 3, set in the untracked AGENTS.local.md; a third line, C3, opened on branch c3 (project darg-c3, U-ICF7XXGQ3VCBUY5G)
- 2026-12-16 drive: S5a driveline round 4 under astra review (c962d5b); S5c round 6 FIX (P2a through-crossing), designer relaunched; s5-decisions braking question rewritten from confirmed comparison
- 2026-12-16 drive: owner answered s5-decisions (all 10); S5a and S5b released with the answers; S5a round-5 designer folds them in with astra's round-5 fixes; S5c round 7 under astra review (1e36025); S5b design update waits for a slot
- 2026-12-16 drive: S5a design approved by astra (round 8, 6d97b9a); pi Sonnet coder started on PLAN steps 1-3. S5c P2a redesign (1196b9c) under astra round 9
- 2026-12-16 drive: S5a step 1–3 code review returned FIX (coupled-brake inertia model, non-finite brake torque); fix brief queued. mise-tools coder (U-BPGDJI4J7UYABJIC) started.
- 2026-12-16 drive: mise task U-BPGDJI4J7UYABJIC merged (PR #53): node, actionlint and shellcheck pinned, mise.lock with CI in locked mode, every hook and CI task through mise run. S5c round 11 FIX, gated on the owner's tunnel-scope sheet. S5a code fixes in their third round (consistent coupled-braking model).
- 2026-12-16 drive: owner answered the S5c tunnel sheet (deep and body-through crossings only; 240 Hz × 8 physics only); S5c criterion narrowed and Neon's design fix round 11 started. S5a braking reference in its fifth round (single grip-clamped balance, shaft-speed engine braking).
- 2026-12-16 drive: S5a's braking reference approved in code review 7 (single grip-clamped balance; engine braking on all-rolling or pedal-saturated stops only; checked stop/try_stop); main merged into slice/road-and-surfaces; PLAN step 4 (coupled driveline) started. S5c design in fix round 12 (τ = 100 mm settled).
- 2026-12-16 drive: S5c's design approved in review 14; its rival-car calls (questions 1, 2, 4) are on an owner sheet and the slice is held on them. S5a step 4 is coding.
- 2026-12-17 drive: S5a step 4 approved by astra after three rounds (Sonnet subagent coder); owner ruled the rig refuses unevenly geared axles; step 5 (gearbox, engine braking, overlay) started
- 2026-12-17 drive: merged PR #89 (selective checks, U-QLOTYMI24FME5K76): commits run dp check only, pushes run mise run check on the tip, mise run test takes module names; owner answered the s5a-bounds sheet (all four as recommended)
- 2026-12-17 drive: S5a step 5 approved after five astra rounds; owner answered s5a-bounds and s5a-shift-end; step 6 (reverse latch) started
- 2026-12-17 drive: S5a step 6 (reverse latch) approved after three astra rounds; step 7 (grip-patch fixtures, G6 G7 G9 G10) started
- 2026-12-17 drive: S5a step 7 (G6 G7 G9 G10) approved by astra after four rounds; five gate calls wait on the owner (sheet s5a-step7)
- 2026-12-17 drive: S5a step 8 (steering aid) approved by astra after two rounds, apart from three G8 design calls (sheet s5a-step8); S5a held on the owner
- 2026-12-17 owner: the Goose line pauses after S5a (D-2KI4ZHH34JFLZM2U); the first criterion is now that slice, not the milestone
- 2026-12-17 owner: darg is set aside in all three lines, perhaps to be revisited (D-E5E3UPSPKABPTCNF); S5a stops unfinished
