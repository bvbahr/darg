# Plan

## Steps
One rule for entering execute: the unit moves to execute only when the independent review of this design is through and the owner has answered every question in DESIGN.md. No PR starts before then, and once in execute each PR starts when the PRs it follows have merged (DESIGN.md, Pull requests, the dependency graph).

- [ ] Review of this design, plan and the owner questions, independent of their author.
- [ ] The owner questions on a dert sheet; each answer recorded as a decision, or as the revision of the record it touches (D-73CFM6YJXEGNM6FO's tuning clause under question 1's option (a)).
- [ ] Move to execute.
- [ ] PR 1: the rig and the seam in src/sim/vehicle, the box car on the moved seam, the seam's learnings re-pointed.
- [ ] PR 2: the drivetrain and W2.4 on the 4x4 (after 1).
- [ ] PR 8: the harness in src/scenario, W0 to W5 on the 4x4, the step's cost on both workloads (after 2).
- [ ] PR 3: the game drives the 4x4 (after 2 and S3's PR 7).
- [ ] PR 9: W6 to W12 on the 4x4, the box car and its records retired (after 8).
- [ ] PR 4: overrides and reload, the drawing rebuilt with the world (after 3).
- [ ] PR 6: the chase camera's turn and zoom (after 3).
- [ ] PR 5: the overlay (after 4).
- [ ] PR 7: scripts, identity, README's build-and-run (after 4 and 5).
- [ ] The owner's first drive, keyboard and gamepad, on a dert sheet with the build and tuning identity.
- [ ] Finalize: the learning on the five dimensions, the harvest, B-FXUNYSXDQU5SM3A2 and B-DOUF736JFKFB5PXG closed.

With two agents at once (AGENTS.local.md), the order runs as two lanes after PR 2: the physics lane (8, 9) and the game lane (3, 4, 6, 5, 7), the game lane also waiting on S3's PR 7.

## Children
None: each PR is a step of this slice, tracked here.

## Verification
- Criteria 1 to 5, 13 and 14: the sources-tests and tests targets in the C3 CI job, each scenario's figures written to Evidence beside the box car's and the Goose 4x4's; criterion 14 by a search of src and fixtures after PR 9.
- Criteria 6 to 11: headless tests on readings, commands, the merge, the reload's refusals and scripts, plus the render checks and the smoke under Xvfb.
- Criterion 12: the smoke in CI, and a run of the README's steps on a clean checkout.
- Criterion 15: the cost figures, each with its workload, build and CPU, in Evidence and the learning.
- Criterion 16: the owner's dert sheet linked in Evidence.
- Criterion 17: each PR's review and CI run linked in Evidence; the learning recorded at finalize.
- Every PR: `dp check` shows no ref left behind by what it moved or deleted (DESIGN.md, Records move with their targets).

## Risks
- **S3's PR 7 is in review**: the game lane waits on it; the physics lane does not. A change to it during review lands in PR 3 as a merge of c3, not a rework.
- **A W gate failing on the 4x4** at its fixed threshold. The Goose 4x4 passed all of them; the likely places are W6 (742 boxes in place of the tub, so clearance and depth are read off a different body) and W11 (thin slabs at speed against a heavier chassis). A failure is shown with the run and goes to the owner; the gate does not move.
- **W2.4's pull-away band** (0.9 to 1.05 of the idle-torque prediction) depends on the tyre's slip at idle torque through first; Goose's 4x4 held it on its joint wheels, and the C3 wheels are the same Box3D joints, so a miss points at the drivetrain's wiring before the physics.
- **The fixture choice in PR 8** keeps two cars behind the harness for one PR's lifetime; PR 9 deletes it, so it never outlives the slice.
- **The step's cost** with 742 boxes on one body may be several times the box car's; it is reported on both workloads, and a budget is the owner's call (question 4).
- **Text**: the overlay needs glyphs the line has never drawn; under question 7's recommended option, a font chosen for its licence and a screen-space layer are new code in src/gl, the largest piece outside physics, kept in its own PR so it cannot hold the drive back.
- **Reload rebuilding the world and its drawing**: two worlds and two sets of meshes in memory for the moment of the swap; S3 tested a replacement's teardown, and PR 4 measures the swap's time for the record. An upload failure is reachable only under GL; PR 4 forces one in the render check, or records why it cannot, as no headless test reaches it.
- **Review load**: nine PRs, each needing an independent review; the two lanes keep two in review at once at most.
