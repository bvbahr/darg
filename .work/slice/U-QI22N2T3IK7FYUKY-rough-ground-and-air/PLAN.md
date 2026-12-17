# Plan

## Steps
- [ ] Review of this design, plan and the owner questions, independent of their author.
- [ ] The six questions on a dert sheet; each answer recorded as a decision, or as a revision of the one it touches (D-FPHPJDPBSYO2GXX2 under question 2 (a), made by S5a), before the PR it shapes starts.
- [ ] Move to execute once the review is through and every question is answered.
- [ ] PR 1: helpers (the depth test among them: SAT, the sphere's closed form and the interpolated poses, held by hand-worked cases, the 45 degree tilt among them), theory and the joint failure (R9).
- [ ] PR 2: kerbs, bumps and crossed ground (R2, R3, R10), the slow 0.19 m kerb as question 4 rules (R2.3).
- [ ] PR 3: landings (R4); B-EA6ZAZUCLD7INNAF's note met.
- [ ] PR 4: trips and the recovery (R6.3, R6.4, R7).
- [ ] PR 5: the gear held in the air, armed once grounded since placement, and the jumps from their shipped starts and fixed lip speeds (R8, R5), reviewed by S5a's lead; B-DTCOKS3Q6YYFOX7M dropped (after S5a under question 6 (b)).
- [ ] S5a merged into c3.
- [ ] PR 6: slopes on S5a's car (R1), every earlier gate re-measured; R1.8's dirt climb limit reported to the owner and S5a (question 1).
- [ ] PR 7: the circles (R6.1, R6.2).
- [ ] PR 8: J1 reconciled (B-FT6UP4XCLR5DH2AK dropped), its measured lip speed added to R5, the shipped jump starts recorded against R5's snapshots, and the S4 notes that remain taken in.
- [ ] The owner's drive of the grades, rough ground, jumps and rollover rig, keyboard and gamepad, on a dert sheet with the build and tuning identity.
- [ ] Finalize: the learning on the five dimensions, the harvest (R9's learning among it), the backlog items closed.

## Children
None: each PR is a step of this slice, tracked here.

## Verification
- Criterion 1: R1, R2, R3 and R10 in sources-tests in the C3 CI job, each figure in Evidence beside its bound and the Goose car's; the exceptions question 4 lets stand recorded with their runs.
- Criterion 2: R4 and R5, the same way, R5's reconciled J1 run added by PR 8.
- Criterion 3: R6 against the per-side predictions, R7 from the roof.
- Criterion 4: R9 with its controls, and its learning at finalize.
- Criterion 5: R8, its matched run, R8.5's arming cases, W2.4's drivetrain tests unchanged and green in PR 5's CI run, and S5a's lead's review linked in Evidence.
- Criterion 6: the J1 run on the shipped course in Evidence, the start and note changed in PR 8.
- Criterion 7: W0 to W12 and W2.4 in each PR's CI run.
- Criterion 8: the owner's dert sheet linked in Evidence.
- Criterion 9: each PR's review and CI run linked in Evidence; the learning recorded at finalize.

## Risks
- **S5a is in flight**: PRs 6 to 8 wait on its merge, and PR 5 changes its files; the second to merge rebases, and PR 6 re-derives every bound S5a moves.
- **The joint may not fail at the envelope here**: PR 1 measures before it asserts, and what R9 then pins goes to the owner as question 4's separate departure.
- **S5a's gearbox state lands after PR 4 or PR 5**: R7 and R8 are extended to it (R8.6) by the S5a PR that adds it, or by PR 6.
- **Review load**: eight PRs, two in review at once at most beside S5a's and S5c's.
