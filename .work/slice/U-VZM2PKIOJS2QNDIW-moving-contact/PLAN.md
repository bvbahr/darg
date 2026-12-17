# Plan

## Steps
One rule for entering execute: the unit moves to execute only when the independent review of this design is through and the owner has answered questions 1, 2, 3 and 5 in DESIGN.md. No PR starts before then, and once in execute each PR starts when the PRs it follows have merged (DESIGN.md, Pull requests, the dependency graph). Question 4 is asked after the windowed drive.

- [x] The Goose probe's fixtures copied into goose-probe/ while the other agent's scratch still holds them: P2a's (the probe's source and run40's output) and the Box3D fix's (its two C fixtures).
- [ ] Review of this design, plan and the owner questions, independent of their author.
- [ ] Questions 1, 2, 3 and 5 on a dert sheet; each answer recorded as a decision, or as the revision of the record it touches (D-X6QECLN7S6XDHDR5 under question 1's option (a) or (b); D-7AZD5LKLIELXLCGC under question 5's option (a)).
- [ ] Tell the S5a designer that this design is answered, with where per-car state lives (DESIGN.md, More than one vehicle), so that S5a's differential measurement can start (milestone PLAN, Wave C).
- [ ] Move to execute.
- [ ] PR 1: the Box3D fix, a change of its own, with its tests through the binding, made from goose-probe/'s two C fixtures, which it then deletes; it merges before either lane starts.
- [ ] PR 4: the gauges, the 107 fixtures as a C3 test source, property, subdivision and reversal tests, C4's hidden-overlap fixture; the rest of goose-probe/ deleted (after 1).
- [ ] PR 2: vehicles in the simulation, body identity, the world's reset of every vehicle (after 1).
- [ ] PR 3: the contact configuration, the hull's refusals, the crossing's cost baseline, the bullet's effect on tgt_crossing reported before and after, the car into it and it into the stopped car (after 2).
- [ ] PR 5: the prop gates and their baselines (after 3 and 4).
- [ ] PR 6: the pair gates and the cost baselines (after 3 and 4).
- [ ] PR 7: the rival, its tuning, script, driver, the reset-pose tests and Y1 with its baseline (after 3).
- [ ] Y1 run again once S5a's differential has merged; the script re-authored and measured until it passes.
- [ ] PR 8: the rival drawn, tinted and in the overlay (after 7 and the Y1 rerun).
- [ ] The owner drives the yard override in the window, keyboard and gamepad, on a dert sheet with the build and tuning identity, and answers question 4.
- [ ] Finalize: the learning on the five dimensions, the harvest.

With three agents at once (AGENTS.local.md) and S5a and S5b running beside, PR 1 first and alone, then two lanes: the physics lane (4, then 5 and 6) and the vehicles lane (2, 3, 7, then 8). PR 2 changes every reader of `Sim.car`, as S5a and S5b may: whichever lands second rebases onto the other.

## Children
None: each PR is a step of this slice, tracked here.

## Verification
- Criterion 1: the fix's reproducing and no-regression tests in the C3 CI job (contacts, normals and separations against a fresh search, and cache retention), failing on the stock pin and passing on the fixed one; the pins check covering the fix.
- Criteria 2 and 6: headless tests on the vehicle list, commands, reset sequences, poses after a mid-loop reset against the equivalent fresh start, the tuning's refusals and the step-to-frame mapping; Y1's step-by-step figures per loop in Evidence, before and after S5a's differential.
- Criterion 3: the filter matrix (the course's and the W scenarios' worlds), enclosure, hull refusals, mass and paved-crossing tests; the W suite green with its gates unchanged.
- Criteria 4 and 5: the sources-tests target, each run's figures written to Evidence beside the Goose probe's (G5c), with the materials and μ in force.
- Criterion 7: the render check and the smoke under Xvfb in CI, then the owner's dert sheet linked in Evidence.
- Criterion 8: each mutation's run, the gate that killed it and the revert, in Evidence.
- Criterion 9: each workload's frozen baseline in Evidence by the protocol in DESIGN.md (Cost), measured again at every later S5c PR's review and at finalize.
- Criterion 10: each PR's review and CI run linked in Evidence; the learning recorded at finalize.

## Risks
- **Question 1 unanswered or answered (c)**: the unit does not enter execute, or under (c) PR 1 cannot merge; since every PR follows PR 1, nothing starts and the slice stays open.
- **A gate failing on this line** at G5c's threshold (C4's thin margins in sustained contact, P2a's floor, C7 at this line's grip): shown with the run and put to the owner; the gate does not move.
- **Wave C overlap**: S5a and S5b change the car's drivetrain and src/sim/sim.c3 while PR 2 turns `Sim.car` into a list. The rebase rule and per-car state in `car::Car` keep it to a merge, not a redesign.
- **PR 8 waits on S5a's differential** and Y1's rerun on it, so S5c closes after S5a.
- **Review load**: eight PRs, each needing an independent review; two lanes keep at most two in review at once.
