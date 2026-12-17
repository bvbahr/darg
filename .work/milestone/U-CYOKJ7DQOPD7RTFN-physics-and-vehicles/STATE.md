---
phase: execute
parent: U-H2GKZYCQLINLK324
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - 'The owner drives skelly-assets'' classic 4x4 on the proving ground with keyboard and with gamepad, and signs off its feel as weighty and forgiving: it leans, grips and slides progressively and stays forgiving to drive'
  - That drive covers road speeds (accelerating, braking, cornering), rough ground (slopes, bumps, kerbs), jumps, landings, rollovers and recovery, surfaces of different grip, and contact with moving props and other vehicles, with believable physics and inertia
---

# milestone/physics-and-vehicles

## Purpose
Prove that a vehicle feels right in Goose plus Box3D: skelly-assets' classic 4x4, with its exported physical properties, driven on a hand-built proving ground.

## Scope
In: the slices in PLAN.md (owner-approved on the m1-plan sheet).
Out: milestone 2's backlog items (other ground, measurable criteria, thin obstacles, a character), more vehicles, other platforms.

## Context & constraints
The kickoff decisions bind: pillars D-VYHUNOROGJHUMLAJ, vehicles D-VI6GHHVTED4CSCEW, wheel joints D-RVOUF5ERZNJVVNK6, proving ground D-DD5YX23AM4W3IDTS, fixed step D-F3G7J4PTL2L7V7IN, defaults D-23IZ7YJAH4XQ4H5O, licence D-JO7PNQYUUANSDMVD. No cornerstones before this milestone closes.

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
- 2026-12-16 Kickoff sheet answered and applied; decisions D-VYHUNOROGJHUMLAJ, D-QK4BZOW25UVCVYZ7, D-RVOUF5ERZNJVVNK6, D-DD5YX23AM4W3IDTS, D-F3G7J4PTL2L7V7IN, D-23IZ7YJAH4XQ4H5O recorded.
- 2026-12-16 drive: S1 review fixes in, re-review FIX on 2 points (hook bootstrap, import scanner); W, S3 and S2 coding started on S1's head
- 2026-12-16 drive: S1 delivered (PR #1, 7d3f0f4) and closed
- 2026-12-16 drive: S3 delivered (PR #8, proving ground) and closed; records D-PZVM2FTP3H7WUILL, D-LP6OOQFXMUU32H5P, D-7AZD5LKLIELXLCGC
- 2026-12-16 drive: S2 delivered (PR #5, 4x4 assembly import) and closed; records D-ACWQZXRLGCVWNY6P, D-S67DLKNZNYBBPKGY, D-IY3CWO2YAVLHSFOH, D-EP52ZWMXUKWJNOT6, D-DP6IB4CYJS2KLGGY, L-H2CW5SSIRP6KKUPV; S4's backlog B-XDY2FUMSUMPSJWJZ, B-F3YF7NW2EAHG2A63, B-4CXOEEAQKL5E33GB, B-VVJ5FONJFQAM35TB
- 2026-12-16 drive: S2's merge of main approved on review; its nit, the showroom's ground colour asserted and refused out of range, added on PR #5
- 2026-12-16 drive: task/grid-moire delivered (PR #10, analytically filtered grid) and closed; records D-QA3UJYZJ32ROJGN7, L-7VSUWN3PNTPOVQBU; backlog B-4F2B7H3NTP5Y2XAJ
- 2026-12-16 task/dynamic-props closed: course props as dynamic bodies, reset to their authored pose (D-YSJDWFH3TAOY6YOA)
- 2026-12-16 drive: ramp-toe seam task delivered (PR #9, a joined profile's toe in the region's mesh); records D-7RFQ2PGYNX7YMBXQ, L-45DFOMYVEHET7H7S; backlog B-RSUB5NUEFPE6MT23, B-PPGYUJYCLSZDUCAZ
- 2026-12-16 S4 drivable 4x4 closed: skelly's 4x4 drives on the proving ground at 240 Hz in 8 sub-steps; owner (sheet s4-feel): W gates revised as astra recommended, each naming the rate it holds at (D-2DG5BJ2GEKOAFV5T): the drift, the fast ridge's lean and the strip at the game's step, the brake lag at both, the small ridge's speed and the wall and step runs at 60 Hz, with a bounded rebound accepted; the owner's feel notes and drift question are S5a input (B-LPYD3IR6FZRSRQFG, B-5OBP6ABKE24XUF6S)
- 2026-12-16 S4 gate review (astra, FIX) fixed: W11.3 bounds the peak rollback and needs the car settled, the rebound limit on every outcome; W6.1 reads each rear tyre's clearing and asserts it; the full-pedal spin needs samples and its rolling floor is 0.75; W11.1's pass is strict; D-2DG5BJ2GEKOAFV5T records each gate's rate. Mutations: rollback bound halved, run cut to 10 s, rebound 0.05 with STAND_OFF 5, ridge end +100 m, no braking samples, ROLLING 0.85, TUNNELLED 1.2: each fails
- 2026-12-16 S4 gate re-review (astra) fixed: W11.3's rollback bound holds on every outcome, beside the rebound limit; mutation: STAND_OFF 5 m with the rollback bound at a quarter (1.27 m), both runs fail
- 2026-12-17 owner: the Goose line pauses after S5a (D-2KI4ZHH34JFLZM2U); S5b, S5c and S6 wait and this milestone stays open
