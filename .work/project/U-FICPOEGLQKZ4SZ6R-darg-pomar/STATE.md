---
phase: execute
owner:
  - BR
  - claude
created: 2026-12-16
awaiting: owner
success_criteria:
  - darg's milestone 1 (physics and vehicles) runs in pomar on Linux
  - A written evaluation of pomar, drawn from this project's learnings and set against the Goose line's, is in the owner's hands
---

# project/darg-pomar

## Purpose
darg's vehicle-physics playground built a second time, in pomar instead of Goose, beside the Goose line, so the two languages can be judged on the same game. pomar is the owner's pick; source at ~/devel/pomarlang (v0.1.0).

## Scope
In: milestone 1 with the Goose line's acceptance (D-ZGDPJIVDXUXGOJBF), on Linux; Box3D through pomar's extern (D-75UCGDI4NJ6HMGKU); SDL3 and OpenGL after a spike (D-L2CXEDKE2I65SMW6); the evaluation on the five dimensions.
Out: a browser build and other platforms (D-DZYKDUKDU4SMWJHG); anything past the Goose line's milestone 1.

## Context & constraints
- pomar is pinned to release v0.1.0 (tag v0.1.0, b5e8c70), the owner's choice: its linux-x64 release tarball is the toolchain, and ~/devel/pomarlang (checked out at that tag) is the source to read.
- The branch `pomar` forks darg's main at 17a8933. Owner (pomar kickoff sheet, carry-over): the inherited Goose units retire here, their transferable designs, tests and acceptance carried into pomar units; the language-free decisions hold; the backlog is adapted item by item.

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Held since 2026-12-17: the owner set darg aside, all three lines ("we're abandoning darg for now - might revisit later"). It is a pause: units, branches and draft PRs are kept. Release this hold to resume. Every task branch below is pushed to origin; the worktrees are removed, so check a branch out again to resume it.
- task/paving-build-linear (U-GAM3N5T52YJBLXSR), c79d643d: astra's first-round findings are fixed. Next, one verification of those fixes by astra, then PR, CI, merge, harvest. Untested still: a generation built in exactly generation_bytes with a many-regions course, and a mutation that drops temp_end.
- task/fixture-arenas-to-peaks (U-Y7BYPACDBDZWEMHL), 6630e88b: astra's first-round findings are fixed. Next, one verification of those fixes by astra, then PR, CI, merge, harvest. Its Harvest carries a decision that fixture caps follow measured peaks beside P7.
- task/w-bump-landing-4x4 (U-SPFHEO3CQLWDTCJF), d3c33d08, draft #124, and task/w-obstacle-4x4 (U-E3QH6KTC3D4H6ZZM), 2cee8e90, draft #126: wait on the owner's sheet pomar-w-misses (Q-O1, Q-O2 for #124; Q-O3 for #126). Apply the answers, then astra, CI, merge.
- task/w-turn-grip-4x4 (U-JTB5EIT35SCKZCAS), 43ca1cde, draft #123: waits on sheet pomar-w-turn-grip; record pomar's decision against main's precedent, then astra, CI, merge.
- task/slope-transitions (U-NRINFE6DL44ML6Q2), 6ed4f750: waits on sheet drive-calls/pomar-slope-scope.
- After the W tasks merge: T6 of the drivable-4x4 slice (.work/slice/U-CZPIW4VEQATBJEAG-drivable-4x4/W-ON-4X4.md).

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] process: main and pomar share one clone's .git/config; a hooksPath set there by one line runs on the other. Each line installs its hooks with git config --worktree.
- [ ] process: dev-proc's installed pre-commit hook (dp check --staged --hook) reports cross-repo refs as not found because git exports GIT_DIR and GIT_INDEX_FILE into hooks; report upstream to dev-proc.

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 Kickoff sheet answered and applied: D-DZYKDUKDU4SMWJHG (supersedes the Goose kickoff record), D-ZGDPJIVDXUXGOJBF, D-75UCGDI4NJ6HMGKU, D-L2CXEDKE2I65SMW6.
- 2026-12-16 Carry-over: the inherited Goose units retired on this branch (project U-H2GKZYCQLINLK324, milestone U-CYOKJ7DQOPD7RTFN, slices U-5JUORIEVP4L6RN6Z, U-76UT6GGOXOEKRJB3, U-I4HYVZ3DFSQPMYEO, U-QF2JELBWUYJK2ZYU, task U-3G55MK4JJQXQBAJU); they continue on main, and dp dig <id> shows them here.
- 2026-12-16 Carry-over done: milestone U-OTZ33ADLNWQZB23E opened with the Goose milestone's acceptance and an adapted plan, slices U-AX4RWFYEIX2RPTSY (S1) and U-EYDT2WWLGYPPFMZW (Box3D binding) in initialize, backlog adapted (B-6FX6H4Z5KAKNEGJ6 rewritten for pomar, B-5CH27PXD6MLYRGBK retargeted, B-VN3NRNMD6OFT6CKY noted, the rest kept).
- 2026-12-16 drive: spike U-N7KCLZ2K4L2NWWTC closed (4 learnings); S1 and B coding, wave A designs being written (3 slots)
- 2026-12-16 drive: S1 merged (PR #4) and closed; wave A designs merged (PR #6); B in final fixes; W and S2 first PRs started (3 slots)
- 2026-12-16 drive: B merged (PR #7); S2 first PR merged (PR #12) after three astra rounds; W first PR in its seventh round (import checker vs pomar's lexer, adding a pomar-output backstop); S3 first PR fixing review; S2 render extension started (Opus)
- 2026-12-16 drive: S3 first PR merged (#13); S2 assembly (#16) and render (#15) in review; W re-review 8 ready, nits pending; Box3D seam calls promoted to U-EVIQYBQBJ67DTHDT
- 2026-12-16 drive: W first PR merged (#11, 8a826d9); S2 assembly merged (#16, cc84a03); S3 second PR (Box3D world, start checks, friction and seam tests) started; S2 render fixes and Box3D seam calls (#18) running
- 2026-12-16 drive: S2 render merged (#15, b1e6365); owner build of b1e6365 at gpc21:/scratch/agent2/darg/owner-dist/darg-pomar-linux-x64.tar.gz; Box3D seam calls (#18) on a third review round; S3 world PR running
- 2026-12-16 drive: #18 through re-reviews 3-4 (hull validation, density-scaled overflow); #19 seam spike: welded conforming mesh 0.038 mm vs boxes 261 mm, fallback 1 removes 0 of 20, drum wheel hops 121 mm on flat — astra re-reviewing before the owner call on D-DD5YX23AM4W3IDTS; S3 drawing PR #20 green, frames on shelf, astra reviewing
- 2026-12-16 drive: merged S3's world PR #19 (seam criterion measured open, 20 known failing + 3 unmeasured); owner sheet pomar-s3-ground asks the mesh supersede of D-DD5YX23AM4W3IDTS; #18 moving to a body-level mass check; #20 merging pomar
- 2026-12-16 drive: merged S3's drawing PR #20; started S3's targets-into-world PR; owner binary rebuilt from 617c2c3+; #18 on round 8 (replay Box3D's mass arithmetic)
- 2026-12-16 drive: merged #18 (Box3D wheel-seam calls) after re-review 8, closed its task with harvest; #21 (S3 targets) back to its coder with astra's findings (arena sizing, solver limits, transform doc); started S2 mass hand-off (Sonnet) and S2 orbit view + CI smoke (Opus)
- 2026-12-16 drive: merged #23 (S2 orbit view + CI read-back) after two astra rounds; #21 (S3 targets) rated ready after four rounds, one test to add; #22 (S2 mass) on its third fix round (exact inertia check)
- 2026-12-16 drive: #21 (S3 targets) merged after an astra merge check; #22 back for Box3D's shape-order replay; #24 (wheel contact) back for rig asserts and evidence wording
- 2026-12-16 drive: #24 (wheel contact shapes) merged and its task closed; the shape and step-rate calls go to W with the owner; #22 back for the mesh path and negative volumes
- 2026-12-16 drive: #22 (S2 mass hand-off) merged; S2 now waits on the owner's golden-fixture and asset-fetch calls; #25 (motor-driven wheel contact) in CI after re-review 3
- 2026-12-16 drive: #25 merged; both owner sheets answered and applied (W, S2, S3 released; apt drift kept, B-VQVRVYTJOXUAXHLM dropped; earcut: exclude the samples, B-MA2OYSXOJPUQK2A3 released); tasks started: W0-W4, tar reader and golden, seam mesh
- 2026-12-16 drive: #26 (S2 tar reader and golden) merged; the REUSE samples task scrapped on the owner's call (earcut stays ISC, D-X5ANOMHTIOTAULNZ); #27 (W0-W4) back with the coder after astra's review
- 2026-12-16 drive: S3 seam mesh (#28) in astra review; capsule against sphere (U-GDPP25ZJPA3MHB23) started; S2 finalize running
- 2026-12-16 drive: S2 finalize (#29) back with its agent after astra's review; the showcase criterion asked of the owner (drive-calls/pomar-s2-showcase); S4 (U-CZPIW4VEQATBJEAG) opened, its design waits for a slot
- 2026-12-16 drive: S4 design (#31) in astra review (ten owner questions; Goose S4 found 240 Hz necessary); #27 one Medium left; #28 four-way weld and seam-edge test; #30 contact frame fix
- 2026-12-16 drive: W0-W4 (#27) and capsule (#30) merged and closed; S3 mesh and S4 design back in fixes; S4 owner sheet out
- 2026-12-16 drive: S4 design merged (3f22c02), held on the owner's sheet; per-sub-step impulse (#32) narrowed after review; W8-W12 started; S3 mesh in re-review 5
- 2026-12-16 drive: S3 mesh merged (13ed076), task closed; S3 agreed S4's tuning-integration owns the surface source; S3 finalize started; #32 and #33 back with coders after astra
- 2026-12-16 drive: S3 delivered and closed (#34, 5d2e947); per-wheel load ready after astra round 5, finalizing; W8-W12 in re-review fixes; settle-step measuring the shipped box-hull crossings
- 2026-12-16 drive: per-wheel load measure delivered (#32, 285647e); W5-W7 started (U-LXENMVKB3UVHYFT4); settle-step back for review fixes
- 2026-12-16 drive: W8-W12 delivered (#33, fb8cab9); owner answered S4 design and S2 showcase, applied; owner paused new starts; S2 finalize (#29) rebasing; settle-step finalizing
- 2026-12-16 drive: settle-step delivered (#35, adf9a32); S2 delivered and closed (#29, da54a6e) on the owner's accept-showcase; W5-W7 in review fixes; new starts paused by the owner
- 2026-12-16 drive: W5-W7 delivered (#36, 364b15a) after three astra rounds; W slice has no open task; nothing running; holding on the owner's pause
- 2026-12-16 lead handed over from agent2 to agent1 (owner's word), in agent1's own clone ~/devel/darg-pomar; the host's drive settings read from an untracked AGENTS.local.md; still holding on the owner's pause
- 2026-12-16 drive: owner resumed; S4 to execute; rig, input and override-merge started (3 slots)
- 2026-12-16 drive: merged input (#39), render-text (#40); closed them and the wheel-joint-fixture slice; chase-camera finalized, PR #41; rig and drivetrain in review fixes; started orbit-smoke-corner
- 2026-12-16 drive: merged #41 chase-camera, #42 orbit-smoke-corner, #44 rig (closed); drivetrain wiring into car.pmr started; step-rate opened (U-XF5SAZUBAQF5UJ76, from B-EZGSBUCR62E3K5CS) and started
- 2026-12-16 drive: merged drivetrain (#48) and showroom-from-assembly (#49) and closed both; fixed the drive tests the two broke together; ticked S4 waves 0 and 1; opened mise-tasks from B-IMXVNWF3P3Y4A5QS (owner's ask) and started its coder; step-rate in its third astra review, four owner calls to come
- 2026-12-16 drive: owner answered the step-rate sheet (all five as recommended) after astra corrected its wording; step-rate applied them, astra rounds 5-6, PR #58 open; mise-tasks round 2 CI green, astra round 2 not ready (Python shadows Pillow, pin bumps unpushable), coder fixing; B-YX7AWWBBVSEKOG4J (pomar 0.1.1) waits on mise-tasks
- 2026-12-16 drive: step-rate merged (#58; 912 tests, smoke 6 on pomar), closed and pruned, sheet applied; game-drive opened (U-RXJJOVERLMXDAJMY, carrying B-35XHUQF5BZS4SHNT) and its coder started; mise-tasks finalizing after astra round 3
- 2026-12-16 drive: mise-tasks finalized by its coder (pomar merged in, 912 tests), astra round 4 launched
- 2026-12-16 drive: mise-tasks merged (#55; 912 tests, smoke 6 through mise on pomar) and closed; locked install vs global tools recorded as B-BHJBRNZXU6N4I4XP (p1); game-drive through astra round 3, merging pomar
- 2026-12-16 drive: game-drive merged (#64) and closed; pomar 0.1.1 bump through astra, PR #67; next tuning-integration
- 2026-12-16 drive: pomar 0.1.1 bump merged (#67) and closed; tuning-integration started
- 2026-12-17 drive: ci-image merged (#68) and closed; tuning-integration astra round 1 not ready, coder fixing
- 2026-12-17 drive: opened locked-setup (U-B5T4AATG33LS262L) from B-BHJBRNZXU6N4I4XP
- 2026-12-17 drive: tuning-integration merged (#72) and closed; overlay unblocked
- 2026-12-17 drive: opened overlay (U-A7AIGN3QQQOSAJD3)
- 2026-12-17 drive: locked-setup merged (#77) and closed; overlay in CI (#78)
- 2026-12-17 drive: overlay merged (#78) and closed; drive-and-feel waits on w-on-4x4
- 2026-12-17 drive: opened stage-arenas (U-7W5X3T3JOKENVWUV) and world-arenas (U-YMEUR454W3L6Z5UU) from the backlog
- 2026-12-17 drive: opened jump-toes (U-55E3THF2IKTSSO3G) from the backlog
- 2026-12-17 drive: opened rig-slip (U-SOLMUJWCZS46F464) and cornering-shares (U-LHMZP7J4VNCLU7LM); world-arenas in CI (#81), stage-arenas pushing, jump-toes fixing round 1
- 2026-12-17 drive: merged world-arenas (#81) and closed it; cornering-shares and jump-toes r2 in astra review; stage-arenas #84 in CI
- 2026-12-17 drive: cornering-shares and rig-slip through astra round 2, PRs #85 and #86 opening; mass-readback (U-54MMDXQAS62FEXBX) started
- 2026-12-17 drive: stage-arenas merged (#84) and closed
- 2026-12-17 drive: owner adopted two process changes, reviewed by astra: AGENTS.md asks a disproof and a caught mutation for every measured bound; D-EJZGPXMD3JEAOWHY batches ready PRs behind one CI run on their combined tree
- 2026-12-17 drive: opened wheel-overlap (U-RKCDNFYKVR64TCAR) from B-HOQXW6MJCAFRV4SW; jump-toes' owner calls applied (D-ZX37Q4KAYLOAVZXA on its branch)
- 2026-12-17 drive: merged #85 (cornering-shares) and #86 (rig-slip) as the first batch, behind integration PR #90; both units closed
- 2026-12-17 drive: opened last-impulse (U-PJKMRK3MJOXJMXHK) from B-GYIACCRNDLHBVBPU
- 2026-12-17 drive: gated B-2JWDYYZF2FYR6WIU on the owner (tyre or W7 bound); wheel-overlap reviewed ready, PR pending its test run; course-load sheet answered (raise LOAD_MOST to 1 GiB), passed to the coder; transitions item B-ARKDJTATGNF7ZSHR waits for jump-toes to merge, since both touch the crossings
- 2026-12-17 drive: merged jump-toes (#93) and closed U-55E3THF2IKTSSO3G; last-impulse in astra review
- 2026-12-17 drive: opened slope-transitions (U-NRINFE6DL44ML6Q2) from B-ARKDJTATGNF7ZSHR
- 2026-12-17 drive: merged capture-flags (#92) and closed U-TGIPHHXMJAJ4TNYU; next, wheel-overlap and last-impulse share one CI run
- 2026-12-17 drive: merged wheel-overlap (#95) and last-impulse (#97) on one integration run and closed both; course-past-load is ready after six astra rounds
- 2026-12-17 drive: course-past-load merged (#101) and closed; contact-capacity reviewed (runs alone: check input); slope-transitions scope sheet with the owner
- 2026-12-17 drive: merged #88 (backstop-cleanup) and closed U-5VMREA4CBEB2OYLW; slope-transitions and spring-force at astra round 3
- 2026-12-17 drive: merged #105 (mass-readback), recorded D-GAV56FW7GCVFGKDM, closed U-54MMDXQAS62FEXBX; contact-capacity next in the solo CI queue
- 2026-12-17 drive: merged #107 (contact-capacity), recorded L-4GNNDA6C5VGJ4KDN and L-HACWFSZQSARVAKJX, closed U-ICFVRNLKTV6ZY6PO; spring-force (astra round 8 ready) next to PR; gate-flakes round-1 fixes under way
- 2026-12-17 drive: merged #109 (spring-force), corrected L-RMADK4UZQE2FMWVR, recorded B-BAZXHK3MFCVYBWE5, closed U-E5YPXF3X2G45HWXQ; gate-flakes round-2 fixes under way
- 2026-12-17 drive: opened U-OXZ3Z4TPPZOLRQUF (anchor-traction) from B-RQXNALUINBUGZYJY in the slot spring-force freed
- 2026-12-17 drive: gate-flakes merged as #112 and closed (timing tests run apart; checks print why they fail)
- 2026-12-17 drive: anchor-traction merged (#113) and closed; w-on-4x4 planned (6 tasks), plan under astra review
- 2026-12-17 drive: hook-stand-in merged (#114; test-hooks 6m46s to 32s) and closed; lever-allowance in astra round 3; w-on-4x4 plan in its 4th revision
- 2026-12-17 drive: lever-allowance through 4 astra rounds, PR #116 in CI; w-on-4x4 plan cleared after 6 rounds, T1 w-harness-4x4 coding; world-fits-linear started from B-A6H54NXFT2Z7OUNJ
- 2026-12-17 drive: lever-allowance merged (#116) and closed; LEVER_SOURCE replaced by a derived bound
- 2026-12-17 drive: w-harness-4x4 (T1) merged (#118) and closed; W reads the vehicle's own corners and the 4x4 has one way in; T2a, T2b and T4 next
- 2026-12-17 drive: T2b, T3 started; T2a and T4 reviewed (fixes); world-fits pivots to a bounded-cost refusal after astra r2 and a reviewed pivot
- 2026-12-17 drive: T2a #121 and T2b #122 open after astra r2; T4 draft #123 for CI to confirm its misses (P9); T5a started
- 2026-12-17 drive: merged #121 (T2a) and #122 (T2b) as a batch, harvested and closed; T4 misses CI-verified, sheet pomar-w-turn-grip out; T3 r1 ready after fixes (queued); world-fits r3 in
- 2026-12-17 drive: merged #125 (w-stability-shape-tilt-4x4) and closed it; #127 (world-fits-linear) in CI; T3 and T5a held on sheet pomar-w-misses (Q-O1 to Q-O3)
- 2026-12-17 drive: merged #127 (world-fits-linear) and closed it
- 2026-12-17 drive: started paving-build-linear (U-GAM3N5T52YJBLXSR) and fixture-arenas-to-peaks (U-Y7BYPACDBDZWEMHL) from the backlog while the W tasks wait on the owner
- 2026-12-17 drive: held by the owner; paving-build-linear (c79d643d) and fixture-arenas-to-peaks (6630e88b) pushed to their task branches, review fixes done, re-review pending
- 2026-12-17 held: the owner set darg aside (pause, not scrap); all task branches pushed, worktrees removed, next steps in Next
