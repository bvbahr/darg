# Plan

## Steps
One rule for entering execute: the unit moves to execute only when the independent review of this design is through and the owner has answered questions 1 to 3 in DESIGN.md. No PR starts before then, and once in execute each PR starts when the PRs it follows have merged (DESIGN.md, Pull requests, the dependency graph). Question 4 is asked after the windowed drive.

- [ ] Review of this design, plan and the owner questions, independent of their author.
- [ ] Questions 1 to 3 on a dert sheet; each answer recorded as a decision, or as the revision of the record it touches (D-X6QECLN7S6XDHDR5 under question 1's option (a) or (b)).
- [ ] Tell the S5a designer that this design is answered, with where per-car state lives (DESIGN.md, More than one vehicle), so that S5a's differential measurement can start (milestone PLAN, Wave C).
- [ ] Move to execute.
- [ ] PR 1: the Box3D fix, a change of its own, with its tests through the binding.
- [ ] PR 4: the gauges, pure, with their fixtures and property tests.
- [ ] PR 2: vehicles in the simulation, body identity, the world's reset of every vehicle.
- [ ] PR 3: the contact configuration (after 2).
- [ ] PR 5: the prop gates (after 3 and 4).
- [ ] PR 6: the pair gates and the cost (after 1, 3 and 4).
- [ ] PR 7: the rival, its tuning, script, driver and Y1 (after 3).
- [ ] PR 8: the rival drawn, tinted and in the overlay (after 7).
- [ ] Y1 run again once S5a's differential has merged; the script re-authored and measured if it fails.
- [ ] The owner drives the yard override in the window, keyboard and gamepad, on a dert sheet with the build and tuning identity, and answers question 4.
- [ ] Finalize: the learning on the five dimensions, the harvest.

With three agents at once (AGENTS.local.md) and S5a and S5b running beside, two lanes: the physics lane (1, 4, then 5 and 6) and the vehicles lane (2, 3, 7, 8). PR 2 changes every reader of `Sim.car`, as S5a and S5b may: whichever lands second rebases onto the other.

## Children
None: each PR is a step of this slice, tracked here.

## Verification
- Criterion 1: the fix's reproducing and no-regression tests in the C3 CI job, failing on the stock pin and passing on the fixed one; the pins check covering the fix.
- Criteria 2 and 6: headless tests on the vehicle list, commands, reset sequences, the tuning's refusals and the step-to-frame mapping; Y1's figures per loop in Evidence.
- Criterion 3: the filter matrix, enclosure, mass and paved-crossing tests; the W suite green with its gates unchanged.
- Criteria 4 and 5: the sources-tests target, each run's figures written to Evidence beside the Goose probe's (G5c), with the materials and μ in force.
- Criterion 7: the render check and the smoke under Xvfb in CI, then the owner's dert sheet linked in Evidence.
- Criterion 8: each mutation's run, the gate that killed it and the revert, in Evidence.
- Criterion 9: the cost figures, each with its build, CPU and host load, in Evidence and the learning.
- Criterion 10: each PR's review and CI run linked in Evidence; the learning recorded at finalize.

## Risks
- **Question 1 unanswered or answered (c)**: PRs 1 and 6 cannot start; the rest go ahead, and the slice stays open on criterion 5.
- **A gate failing on this line** at G5c's threshold (C4's thin margins in sustained contact, P2a's floor, C7 at this line's grip): shown with the run and put to the owner; the gate does not move.
- **Wave C overlap**: S5a and S5b change the car's drivetrain and src/sim/sim.c3 while PR 2 turns `Sim.car` into a list. The rebase rule and per-car state in `car::Car` keep it to a merge, not a redesign.
- **The Goose probe's source** lives in another agent's scratch and may be gone by PR 4; DESIGN.md's text is enough to rebuild the named cases, at more cost.
- **Review load**: eight PRs, each needing an independent review; two lanes keep at most two in review at once.
