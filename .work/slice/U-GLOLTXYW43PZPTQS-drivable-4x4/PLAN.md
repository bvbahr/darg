# Plan

## Steps
- [ ] Review of this design, plan and the owner questions, independent of their author.
- [ ] The owner questions on a dert sheet; each answer recorded as a decision (or a revision of the one it touches, D-73CFM6YJXEGNM6FO's tuning clause under question 1's option (a)) before the PR it gates starts.
- [ ] Move to execute once the review is through; PRs 1, 2 and 8 need no answer and may start then.
- [ ] PR 1: the rig and the seam in src/sim/vehicle, the box car's harness on the moved seam.
- [ ] PR 2: the drivetrain and W2.4 on the 4x4.
- [ ] PR 8: the harness on the rig, W0 to W5 on the 4x4, the step's cost measured (needs W's finalize merged for its records).
- [ ] PR 3: the game drives the 4x4 (needs S3's PR 7 merged, and questions 1, 2, 4 and 6).
- [ ] PR 9: W6 to W12 on the 4x4, the box car deleted.
- [ ] PR 4: overrides and reload (questions 1 and 3).
- [ ] PR 6: the chase camera's turn and zoom.
- [ ] PR 5: the overlay (question 8).
- [ ] PR 7: scripts, identity, README's build-and-run (question 7).
- [ ] The owner's first drive, keyboard and gamepad, on a dert sheet with the build and tuning identity.
- [ ] Finalize: the learning on the five dimensions, the harvest, B-FXUNYSXDQU5SM3A2 and B-DOUF736JFKFB5PXG closed.

With two agents at once (AGENTS.local.md), the order runs as two lanes: the physics lane (1, 2, 8, 9) and the game lane (3, 4, 6, 5, 7), the second starting once PR 1 has merged and S3's PR 7 is in c3.

## Children
None: each PR is a step of this slice, tracked here.

## Verification
- Criteria 1 to 5 and 13 to 14: the sources-tests and tests targets in the C3 CI job, each scenario's figures written to Evidence beside the box car's and the Goose 4x4's; criterion 14 by a search of src and fixtures after PR 9.
- Criteria 6 to 11: headless tests on readings, commands, the merge and scripts, plus the render checks and the smoke under Xvfb.
- Criterion 12: the smoke in CI, and a run of the README's steps on a clean checkout.
- Criterion 15: the cost figures in Evidence and the learning.
- Criterion 16: the owner's dert sheet linked in Evidence.
- Criterion 17: each PR's review and CI run linked in Evidence; the learning recorded at finalize.

## Risks
- **Upstream reviews**: S3's PR 7 and W's finalize are both in review; the game lane waits on the first, PR 8 and PR 9 on the second. A change in either during review lands in this slice's PRs as a merge of c3, not a rework.
- **A W gate failing on the 4x4** at its fixed threshold. The Goose 4x4 passed all of them; the likely places are W6 (742 boxes in place of the tub, so clearance is read off a different body) and W11 (thin slabs at speed against a heavier chassis). A failure is shown with the run and goes to the owner; the gate does not move.
- **W2.4's pull-away band** (0.9 to 1.05 of the idle-torque prediction) depends on the tyre's slip at idle torque through first; Goose's 4x4 held it on its joint wheels, and the C3 wheels are the same Box3D joints, so a miss points at the drivetrain's wiring before the physics.
- **The step's cost** with 742 boxes on one body may be several times the box car's; it is reported, and a budget is the owner's call (question 5).
- **Text**: the overlay needs glyphs the line has never drawn; under question 8's recommended option, a font chosen for its licence and a screen-space layer are new code in src/gl, the largest piece outside physics, kept in its own PR so it cannot hold the drive back.
- **Reload rebuilding the world**: a new simulation beside the running one doubles the world's memory for a moment (course, props and the 4x4); S3 tested a replacement's teardown, and PR 4 measures the swap's time for the record.
- **Review load**: nine PRs, each needing an independent review; the two lanes keep two in review at once at most.
