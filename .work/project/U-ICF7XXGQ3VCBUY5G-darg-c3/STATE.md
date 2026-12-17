---
phase: execute
owner:
  - BR
  - claude
created: 2026-12-16
awaiting: owner
success_criteria:
  - darg's milestone 1 (physics and vehicles) runs in C3 on Linux
  - A written evaluation of C3, drawn from this project's learnings and set against the Goose and pomar lines', is in the owner's hands
---

# project/darg-c3

## Purpose
darg's vehicle-physics playground built a third time, in C3 beside the Goose and pomar lines, so the three languages can be judged on the same game. C3 is the owner's pick; source at ~/devel/c3c (v0.8.7).

## Scope
In: milestone 1 with the Goose milestone's acceptance and W gate matrix (D-UJCKJY3HR4YHVRY7), on Linux; Box3D through C3's extern, built as on the pomar line (D-X6QECLN7S6XDHDR5); SDL3 and OpenGL after a spike (D-YD3AIBGP4RRUNQEF); the three-way evaluation on the five dimensions.
Out: a browser build and other platforms (D-73CFM6YJXEGNM6FO); anything past the Goose milestone 1; the Goose code, which leaves this branch (D-QMUDI4KZELTBSTTF).

## Context & constraints
- C3 is pinned to 0.8.7 through mise (github:c3lang/c3c, tag v0.8.7, 90de6bb); ~/devel/c3c, checked out at that tag, is the source to read. The vendor bindings come from c3lang/vendor, read at ~/devel/c3-vendor (bd2c686), and are copied in by commit (D-73CFM6YJXEGNM6FO).
- The branch `c3` forks darg's main at d4e4fb3 (the Goose line with S4 closed and S5's slices open). Owner (C3 kickoff sheet, carry-over): as on pomar, the inherited Goose units retire here, their transferable designs, tests and acceptance carried into C3 units; the language-free decisions hold; the Goose-specific records are superseded; the learnings are sorted into transferable and Goose-only; the backlog is adapted item by item; the pomar line's findings are inputs, not its constraints.
- The line is driven by its own session in ~/devel/darg-c3, run as though a separate repo, with its own host settings (owner, question driver).

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
On hold since 2026-12-17: the owner set darg aside on all three lines ("we're abandoning darg for now - might revisit later"). No new work starts until the owner lifts the hold. Units, branches and PRs are kept, so the line can resume where it stopped. On resuming, each open unit's next step is:
- S4 drivable-4x4 (U-GLOLTXYW43PZPTQS): all nine PRs are merged. Apply the first-drive sheet (c3-s4-first-drive on the darg dert shelf), then finalize.
- S3 proving-ground (U-EWI4WEZB7PIR5NTB): apply the pictures sheet (c3-s3-pictures), then finalize.
- S5b rough-ground-and-air (U-QI22N2T3IK7FYUKY): the design is reviewed and merged (#119). Apply the answers to its six questions (sheet c3-s5b-design), then execute PLAN.md.
- S5c moving-contact (U-VZM2PKIOJS2QNDIW): the design is reviewed and merged (#120). Apply the answers to questions 1, 2, 3 and 5 (sheet c3-s5c-design), then execute PLAN.md.
- S5a: not designed yet. It waits on the S4 drive notes.
- check-inputs-honest (U-SGNA77PWEUOM46U5): PR #102 is open on branch c3-check-inputs-honest at 20f2f5e. Run review round 12 once the scope sheet (c3-check-inputs) is answered, then merge.
- Branch c3-manifest-parse (72ddf3e) is pushed and kept as it stands.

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
- 2026-12-16 kickoff sheet reviewed (astra, needs changes: Box3D's build, the SDL3 binding's version gap, the inherited workflows, the vendor pin, the host's capacity) and revised; handed to the owner
- 2026-12-16 Kickoff sheet answered and applied: D-73CFM6YJXEGNM6FO (supersedes D-23IZ7YJAH4XQ4H5O and D-2LJDRO5D63TRDQVI), D-UJCKJY3HR4YHVRY7, D-X6QECLN7S6XDHDR5, D-YD3AIBGP4RRUNQEF, D-QMUDI4KZELTBSTTF
- 2026-12-16 phase initialize → execute
- 2026-12-16 drive: carry-over running (Goose code removal; inherited units and records); SDL3/GL spike U-CW75WD46AEWFTAMM started (parallelism 3)
- 2026-12-16 drive: SDL3/GL spike U-CW75WD46AEWFTAMM delivered and closed: C3 0.8.7 with the unmodified vendor bindings draws a lit, depth-tested box on SDL 3.2.10 under Mesa; no binding fix needed
- 2026-12-16 Carry-over: inherited Goose units retired without finalize (project U-H2GKZYCQLINLK324, milestone U-CYOKJ7DQOPD7RTFN, slices U-YBIF2NZT4IYC7AO6, U-UDMA444MQHUP43DM, U-MECBQ66COWG2SLAR); they continue on main
- 2026-12-16 Carry-over: decisions sorted; D-HPCNBJNQ2VAZGZYY supersedes D-ACWQZXRLGCVWNY6P and D-P4AFTHHRZTOZCRY4 supersedes D-DP6IB4CYJS2KLGGY (Goose-specific); the rest kept, their refs into the Goose code dropped or pointed at the content they name
- 2026-12-16 Carry-over: learnings sorted; all 18 kept, the Goose-only ones (L-42JVNNJKBDIE2DDE, L-52LCID3GD45M2PME, L-6LCK7XGZGTJRWDGQ, L-BIZXPJFFMYXZBCET, partly L-6JJLEMEGT4QHZDLX) as the evaluation's evidence on Goose's toolchain, friction and FFI; refs into the Goose code dropped
- 2026-12-16 Carry-over: backlog adapted; B-5CH27PXD6MLYRGBK, B-6FX6H4Z5KAKNEGJ6, B-VN3NRNMD6OFT6CKY, B-6HQ4DFTH67RYX6NT, B-DTCOKS3Q6YYFOX7M and B-XDHRCXRIXJMAFT3W reworded for the C3 line; B-7ZC3ISYVL3LSBR6Y and B-HXWIJZNUNODZQZXX (goosew-only) dropped; the rest, the S5 feel inputs among them, kept as they are
- 2026-12-16 carry-over review: L-2YCO names the PR's base branch; L-6LCK and L-BIZX read as Goose-line comparison evidence
- 2026-12-16 carry-over review: D-YWWE supersedes D-EP52 and D-NX22 supersedes D-RVOU (Goose limits apart from C3 policy); Goose wording out of D-QA3U, D-WLII, D-2DG5, D-YSJD; prune safety back in D-HPCN; D-P4AF's showroom reason fixed
- 2026-12-16 carry-over review: B-6FX6 carries the bounded browser-versus-native Box3D step from B-HXWI
- 2026-12-16 Goose code, toolchain, tasks and workflows removed from the branch (D-QMUDI4KZELTBSTTF); the check keeps the licence lint and the vehicle-sources test; the language-free fixtures kept under fixtures/
- 2026-12-16 drive: carry-over and Goose removal reviewed (astra, two rounds each) and merged; milestone 1 planning under way
- 2026-12-16 Milestone 1 opened: U-VZCXZTHN4IJ3PDPF with its slice plan; S1 U-BNLD6BFE3AYRK3OT ready for a coder
- 2026-12-16 drive: milestone 1 U-VZCXZTHN4IJ3PDPF and S1 U-BNLD6BFE3AYRK3OT opened after review (astra); S1 coder started; plan's last review fixes and the owner's sheet in progress
- 2026-12-16 drive: owner's calls applied (D-G56RCNKVLOCELJNC, D-PV3AU6XJN4FGTJT5, D-5JO7DWGY6YPT64RZ; Goose task U-GATC2AY2KVH43WGN; spike backlog on all three lines); S1 review fixes in, formatter under way; slice B U-UR4PEQBYMDFSU67J started
- 2026-12-16 drive: B passed review (pushed c3-b-box3d-binding); S1 passed its fifth review, CI green on 70862d8, last two lows in hand; darg-c3 is its own clone, Goose's checkout moved to ~/devel/darg
- 2026-12-16 drive: S1 merged (1f0e014, #37); wave A opened early on B's reviewed code: W and S2 in design, B rebasing onto c3
- 2026-12-16 drive: B merged (b927375, #43) and closed; S2 design reviewed ready, PR 1 (render contract) and PR 2 (GLB reader) coding; W and S3 designs in fix rounds; S2 showroom sheet with the owner
- 2026-12-16 drive: merged S3 Box3D calls (#46), S2 render contract (#45), hook test (#50); GLB reader (#47) and course (#51) in CI; S2 sources, S3 paving and free camera coding
- 2026-12-16 drive: course (#51) merged; W PR 1 started on the owner's rulings; S2 PR 3, S3 paving and free camera in review fixes; GLB reader (#47) to rebase with S2 PR 3
- 2026-12-16 drive: GLB reader (#47), free camera (#52) and S2 sources (#54) merged; S2 PR 4 and PR 6 started; W PR 1 coded and reviewed, fixes queued; paving in second fix round
- 2026-12-16 hook: the pre-commit check ignores the staged copy's mise.toml, since a mise shim on PATH (python3, after a host install) read it from the copy and refused it as untrusted
- 2026-12-16 host: a global python shim (20:25) re-applies mise's env, so DARG_CACHE now keeps a value already set and the pre-commit check trusts its staged copy
- 2026-12-16 drive: W PR 1 merged (#56) after a host python shim broke the checks (fixed a229593); S2 PR 6 ready as #57; paving re-review 3; S2 PR 4 fixing load shares
- 2026-12-16 drive: S2 PR 6 merged (#57, build task conflict resolved, smoke passed on rerun after an xvfb-run cleanup flake); paving round 4 on lone slabs by actual geometry; S2 PR 4 load-share fix in re-review 3
- 2026-12-16 drive: S2 PR 4 ready by astra (round 4), PR #59 in CI; paving round 8 on the burial rule for a lone slab's support
- 2026-12-16 drive: S2 PR 4 merged (#59); S2 PR 5 (mass through B) and W PR 2 (shared fixture) started; paving round 8 in astra re-review
- 2026-12-16 drive: paving ready after astra's 11th round, PR #60 in CI; S2 PR 5 fixing its review; W PR 2 coding
- 2026-12-16 drive: PR 5 order test in astra re-review 2, W PR 2 fixing nine review findings, paving CI retry pending
- 2026-12-16 drive: PR 5 ready as #61; PRs 60 and 61 blocked on Docker Hub pull auth failures, retry at 22:10; W PR 2 fixing re-review 1 (tub height, braking note)
- 2026-12-16 drive: W PR 2 ready as #62 (CI held by Docker Hub); started W PR 3 (W0, W1) on c3-w-pr2 and S3 PR 4 (world) on c3-s3-paving
- 2026-12-16 drive: PRs 60–62 CI still blocked by Docker Hub; registry question on sheet drive-calls/c3-ci-registry; W PR 3 fixing five review findings, W PR 4 (W2) and S3 PR 4 (world) coding
- 2026-12-16 owner ruled sheet c3-ci-registry: CI pulls the pinned Debian image from ECR Public, same digest, after Docker Hub refused GitHub's runner logins
- 2026-12-16 drive: owner chose ECR Public for CI's image, PR 63 in CI; W PR 3 ready on re-review (c3-w-pr3 ffbf99c), waits on #62; S3 PR 4 (world) complete and in astra review; W PR 4 (W2) rebasing onto W PR 3
- 2026-12-16 drive: #63 merged (CI on ECR Public, sheet applied); PRs 60–62 reopened for fresh CI; S3 PR 4 fixing nine review findings; W PR 4 pushed as c3-w-pr4, fixing three review findings
- 2026-12-16 drive: #60 (paving) merged, worktree and branch removed; W PR 4 review fixes pushed (b975ba7), in re-review; Box3D's spin clamp named an eighth of a turn in L-7GPZS5R3EZML2HV3 and W DESIGN
- 2026-12-16 drive: #61 (S2 PR 5) and #62 (W PR 2) merged after CI passed on ECR Public, 286 tests on the merged c3; W PR 3 opened as #65; W PR 4 fixing two wording points from re-review 1; S2 finalizing (owner's look and native render-check answered)
- 2026-12-16 drive: #65 (W PR 3) merged, worktree and branch removed; W PR 4 opened as #66 (reviewed, CI running); W PR 5 (W3 brakes) started stacked on it
- 2026-12-16 drive: #66 (W PR 4, W2) merged; S2 finalize fixing six record findings from review; W PR 5 (W3) and W PR 6 (W5) coding; dev-proc-repo skelly mappings follow the checkouts' move to ~/devel
- 2026-12-16 drive: S3 PR 4 re-review 1: findings 4, 5 and 9 fixed; six remain (hull distinctness, stand-in support, spawn volume against overhead, seam traversal, drop coverage, covered probes); queued for the next free slot
- 2026-12-16 drive: S2 (4x4 assembly import) closed and merged, its 13 records reviewed; W PR 5 (W3 brakes) pushed as c3-w-pr5 with two gates under Goose's (rear right rolls 0.732 at 60 Hz, speed after the stop -2.07e-5), in astra review for their cause; S3 PR 4 fixing six re-review findings; W PR 6 (W5) coding
- 2026-12-16 drive: W PR 5 review: rig matches Goose, wheel inertia (disc against fitted box) the likely cause of the 0.732; five fixes plus cause runs (inertia, creation order, Goose's own residual) under way; W PR 6 (W5 steering) all gates pass, pushed as c3-w-pr6, in astra review; W PR 7 (W6 bumps) started
- 2026-12-16 drive: W PR 6 review: half-command steering maps through tan(steer·lock) where Goose takes steer·tan(lock) (6.5 % less tangent), the W5.3 impulse share DESIGN asks for is missing, W5.2's description is wrong; queued for the next free slot
- 2026-12-16 drive: W PR 5 re-review 1 ready on the five fixes; its owner question waits on an exact run: Goose's fitted wheel inertia is 2.1895 kg·m² axial (two concentric boxes by volume), not the 2.35 tried; the residual-sign recommendation (gate |speed|) is supported; queued for the next free slot
- 2026-12-16 drive: W PR 7 (W6 bumps) coded, pushed as c3-w-pr7, in astra review; W6.3's 0.15 m slab stalls the constant-torque box car at Goose's 0.12 throttle (owner call after review); W PR 5 exact fitted-inertia run (2.1895 kg·m²) under way
- 2026-12-16 drive: W PR 5's exact fitted-box inertia clears both red W3 gates with thresholds unchanged and W0-W2 green; adopting it, no owner call needed; W PR 7 review: five fixes under way, W6.3 slab drive put to the owner (sheet drive-calls/c3-w6-slab-drive); S3 PR 4 fixes in astra re-review 2
- 2026-12-16 drive: S3 PR 4 re-review 2: speculative contacts count as support (gate on normal impulse), the drop face inventory not pinned, two low; queued for the next free slot; W PR 6 steering mapping fixed (8a021db, curvature now 1.072 of the bicycle's against Goose's 1.2 % claim), pushed, in astra re-review
- 2026-12-16 drive: W PR 6 re-review 1: mapping fixed; impulse share to be pomar's whole-car momentum observable; Goose's own W5.2 reads 5.06 % excess against C3's 7.20 % (the 1.2 % learning is historical); fixes under way
- 2026-12-16 drive: W PR 5 adopts the fitted-box wheel inertia (983d081; all W0-W3 gates pass, W3.2 0.808 against Goose's 0.807), in astra re-review 2; S3 PR 4's four re-review-2 fixes started
- 2026-12-16 drive: W PR 5 re-review 2 confirms the fitted tensor matches Goose; four small fixes under way; W PR 7 five fixes in (1340dea), in astra re-review; W6.3 still with the owner
- 2026-12-16 drive: W PR 7 re-review ready (W6.3 with the owner); W PR 6 impulse share now pomar's whole-car observable (0.584 against pomar's 0.614), in astra re-review 2; W PR 8 (W8 landing) started
- 2026-12-16 drive: W PR 5 re-review 3 ready, PR #69 open, merging once CI passes
- 2026-12-16 drive: S3 PR 4 support now needs a pressing contact, the face inventory is pinned; in astra re-review 3; W PR 9 (W9 stability) started
- 2026-12-17 drive: merged W PR 5 (#69, W3 brakes on the fitted-box wheel); S3 PR 4 re-review 3 ready (one STATE line, then merge c3); W PR 6 merging c3 and rerunning W5 on the fitted inertia; briefly four workers while two short follow-ups run
- 2026-12-17 drive: W PR 8 (W8 landing) coded, all 27 landings pass at Goose's thresholds, pushed as c3-w-pr8, in astra review
- 2026-12-17 drive: W PR 6 on the fitted-box wheel reads W5.2 curvature 1.0503 against Goose's 1.0506 (gap 0.03 points, was 2.1); PR #70 open, astra re-review 3; W PR 8 review: stacking on W PR 7 to reuse its helpers, upper-stop gate to the spec's travel with both bounds
- 2026-12-17 drive: S3 PR 4 merge review ready, PR #71 open; PR #70 smoke step failed (showroom none-parts exit 5 after an xvfb-run cleanup error), rerun; W PR 9 review: finite, steer magnitude, pile descent, trace completeness, stacking on W PR 6 and 7; W PR 10 (W7 grip) started on W PR 6
- 2026-12-17 drive: owner answered c3-w6-slab-drive: match-torque (W6.3 driven at Goose's first-gear torque, 0.12 kept as measured); sent to W PR 7; W PR 6 STATE corrected and pushed, CI rerunning; PR 71 smoke flake rerun; B-77ZONAYNJGQSF5QB for the xvfb-run flake
- 2026-12-17 drive: merged W PR 6 (#70) and S3 PR 4 (#71) into c3, gates green on the merge (349+4, 74); W PR 7 ready after the match-torque ruling (W6.3 passes at both heights), PR #73 in CI; W PR 8 and 9 ready, waiting on W PR 7; W PR 10 fixing review; W PR 11 (W12 tilt) and W PR 12 (W11 obstacles) started
- 2026-12-17 drive: merged W PR 7 (#73) into c3, gates green (364+4, 84); c3-w6-slab-drive marked applied; W PR 8, 9 and 10 ready, opened as #74, #75, #76
- 2026-12-17 drive: W PR 9 (#75) merged into c3 after c3 was merged into it and CI passed; W PRs 8 and 10 rebased on c3 for CI; W PRs 11 to 13 and S3 PR 5 in review fixes; c3-s3-prop-spawn asked of the owner
- 2026-12-17 drive: W PR 8 (#74) merged into c3, gates green (365+4, 94); W PR 12's shared trace check (motion::contiguous) in its third review; W PRs 11 and 13 and S3 PR 5 fixing review findings
- 2026-12-17 drive: W PRs 11, 12 and 13 reviewed ready (12 carries the shared exact trace check, 11 and 13 build on it); W PR 10 (#76) merged with c3 and in CI; S3 PR 5 fixing a lower-bound regression from its review fixes
- 2026-12-17 drive: W PR 10 (#76), W PR 12 (#79) and S3 PR 5 (#80) merged into c3, gates green (408+4, 101); W PRs 11 and 13 merging c3 for their PRs; S3 PR 7 (drawing) started
- 2026-12-17 drive: W PR 11 (#82) merged into c3, gates green (422+4, 103); W PR 13 (#83) re-merging c3; S3 PR 7 in progress
- 2026-12-17 drive: W PR 13 (#83) merged into c3, so every scenario W0 to W12 is in; W's finalize being prepared; S3 PR 7 fixing its review
- 2026-12-17 drive: W finalize under re-review; S3 PR 7 on its third round of fixes (smoke narrowed, xvfb-run exit-5 flake to backlog); S4 initialize started
- 2026-12-17 drive: merged W finalize (held for owner sheet c3-w-finalize) and S3 PR 7 (#87); S4 design review returned 4 high findings, worker fixing; started S3 PR 8
- 2026-12-17 drive: closed slice W on the owner's rulings (D-N6DNEWRL4IYMRWNQ); applied the prop-spawn ruling to S3; S4 design in review round 3
- 2026-12-17 drive: S4 (U-GLOLTXYW43PZPTQS) initialized, its design passed review in three rounds, merged into c3 and held for the owner's seven questions (sheet c3-s4-questions)
- 2026-12-17 drive: precommit passed review round 3 (lows to Harvest), PR 94 in CI; S4 PR 1 opened as #96 and in Astra review
- 2026-12-17 drive: faster-precommit merged (#94) and closed; S4 PR 1 fixing review round 1; started tasks smoke-exit-code and check-inputs-honest
- 2026-12-17 drive: S4 PR 1 merged (#96); smoke exit-code merged (#99) and closed; S4 PR 2 coding; check-inputs coding
- 2026-12-17 drive: S4 PR 2 merged (#100); S4 PRs 8 and 3 started as two lanes; check-inputs (#102) and smoke-owns-its-run (#103) in re-review
- 2026-12-17 drive: smoke-owns-its-run merged (#103, four Astra rounds) and closed; check-inputs (#102) in round 6
- 2026-12-17 drive: S4 PR 8 (#104) merged after three Astra rounds; PR 3 and check-inputs in review fixes
- 2026-12-17 drive: S4 PR 3 (#106, the game drives the 4x4) merged after five Astra rounds; check-inputs scope put to the owner on a sheet
- 2026-12-17 drive: S4 PR 9 (#108, W6–W12 on the 4x4, the box car deleted) merged after three Astra rounds; gates 460+4 tests, 152 source tests, build and smoke rc 0
- 2026-12-17 drive: S4 PR 4 (#110, overrides and reload) merged after three Astra rounds; gates 488+5 tests, 152 source tests, build and smoke rc 0
- 2026-12-17 drive: S4 PR 5 (#115, the overlay through Nuklear) merged after four Astra rounds; gates 515+5 tests, 152 source tests, build and smoke rc 0; PR 7 started
- 2026-12-17 drive: S4 PR 7 (#117, scripted runs, build and tuning identity, drive task, README) merged after three Astra rounds; gates 547+5 tests, 152 source tests, build and smoke rc 0, CI passed; S4 awaits the owner's first-drive sheet
- 2026-12-17 drive: S4 code complete and held for the owner's first-drive sheet; wave C's S5b and S5c initialize started (designs, held for owner questions); S5a waits on the drive notes
- 2026-12-17 drive: S5c design (#120) merged after Astra round 4 ready; its questions 1, 2, 3 and 5 on the sheet c3-s5c-design
- 2026-12-17 drive: S5b design (#119) merged after Astra round 6 ready; its six questions on the sheet c3-s5b-design
- 2026-12-17 drive: darg on hold (owner, 2026-12-17); C3 work paused, units, branches and PRs kept
