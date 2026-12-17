---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - The assembled 4x4 from S2 drives on S3's course on wheel joints from W, road wheels mapped by site in typed content (spare excluded), with a basic drivetrain; it draws exactly the parts it simulates, the spare included
  - Gamepad (deadzones, disconnect) and keyboard (steering assistance) input with default bindings; reset to a safe spawn that clears velocities and interpolation history
  - A toggleable overlay (speed, commands, wheel contact and travel, active tuning), tuning JSON with typed partial overrides, a reload key and explicit reload errors (D-DZYKDUKDU4SMWJHG), and a chase camera
  - W's scenarios rerun on the 4x4 and the box car's spec deleted; a documented Linux build-and-run
  - The owner's feel notes come back on a dert sheet recording the build and tuning identity
  - Each pull request into pomar is merged after an astra review
---

# slice/drivable-4x4

## Purpose
The owner drives skelly's assembled 4x4 on the proving ground and says how it feels, on a car built as the Goose line's S4 built it, so the two lines' feel and effort compare (D-ZGDPJIVDXUXGOJBF); W's box car gives way to one source of each figure.

## Scope
In: the 4x4 from S2's assembly and typed vehicle on W's wheel joints in S3's world; road wheels by fitting, axle and side, spare excluded; static load shares, the placement offset and static sag; placement and recovery at the course's starts; the step rate confirmed; a basic drivetrain (engine curve, automatic gearbox, high range); gamepad and keyboard input with deadzones, disconnect, steering assistance and default bindings; reset; the overlay and the text it needs in the render contract; tuning overrides, one surface source and reload; the chase camera; W0 to W12 on the 4x4 and the box car's removal; the release path and README's build-and-run; the feel-notes sheet; retiring S1's stand-in.
Out: any further drivetrain or suspension mechanism (low range, clutch, engine braking, slip curve, anti-roll, solid axles, air drag, gear holding in the air, gears by the driver), which stay evidence-backed candidates for the S5 slices' envelopes and enter S4 only if an S4 acceptance test fails without one; cast-based wheels (D-RVOUF5ERZNJVVNK6); sound; any platform but Linux.

## Context & constraints
- Builds on unmerged work: W's seam and vehicle layer (PR #27, W5 to W12 still to come), S3's course world and paving (PR #28), S2's finalize (PR #29). PLAN.md's wave 0 needs none of them.
- The command boundary stands (D-F3G7J4PTL2L7V7IN): input assists on its side and the sim never reads a device; scripted runs replace devices and clock in one place (D-3HXIK776YJZPUUJP).
- What is drawn goes through src/render (D-TKQR7RZDDWYT3UD2); looks and bindings are content with loaders in src/content (D-BME2TSTSRWPAP4GA); tuning not owned by the export is validated JSON with a reload key (D-DZYKDUKDU4SMWJHG); driving values come from skelly at the pin (D-VI6GHHVTED4CSCEW).
- The friction rule is the milestone PLAN's: the tyre's 0.775 times the surface factor.
- The Goose line's S4 (U-G5LR22KCG5ZHPFIS) is carried by the milestone PLAN's S4 entry: only figures main's records state, or its state at af26120^ shows, are cited.
- Lead's calls (2026-12-16, on astra's design review): wheels derived by fitting, axle and side; skelly's frame with the placement offset apart from static sag; 240 Hz in 8 sub-steps as the provisional baseline, confirmed by step-rate; a licensed bitmap font through a screen-space layer.
- Pinned pomar v0.1.0; checks through tools/; build output under DARG_BUILD.

## Next

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

### W-on-4x4 comparison

Filled by each row task under its own heading only (cells per the plan's P6). T6 audits it.

#### T1

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|
| W6.0 | - | car-independent: no comparison | - | - |

#### T2a

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|

#### T2b

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|

#### T3

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|

#### T4

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|
| W5.1 inner angle (deg, [32.03, 34.03]) / displacement (m, <= 0.02) | 60/4 | 33.033 / 0.00147, pass; CI: pending | 33.032 / 0.00147, pass (P5 baseline: 33.03199 at half a second, 33.032887 at the end, 0.0014731467 m) | main states none |
| W5.2 curvature (per m; band [0.0980, 0.1151]) | 60/4 | 0.10552 against the bicycle's 0.10653, pass; rolls outward 1.151 deg; CI: pending | 0.10552 per m, pass; rolls outward 1.162 deg (P5 baseline) | main states none |
| W5.3 reach share of mu N ([0.8, 1.05]) | 60/4 | 0.6176, local miss pending CI (CI: pending); at 240/8: 0.8852, pass (a diagnosis, not a run of the suite) | 0.614, known miss (B-QLEIBHNCT5GDXGXW) | main states none |
| W7.1 on-share ([0.8, 1.2]), patch 0.4 | 60/4 | 0.7770, local miss pending CI (CI: pending); at patch 0.35: 0.8259, pass; at 240/8, 0.4: 0.9896, pass, but end side-slip 7.80 deg misses <= 5 | 0.782, known miss (B-2JWDYYZF2FYR6WIU) | main states none (its gate, not a figure: patch 0.35 in both scenarios, .work/decisions/D-2DG5BJ2GEKOAFV5T-the-w-gates-hold-at-the-game-s-step-the-60-hz-figu.md:31) |
| W7.2 switched-window share / next-step grip, patch 0.4 | 60/4 | 0.8506 / 0.7681 (six steps 0.7867), pass; unswitched prefix bit for bit; control 3.0317 m/s2 (needs 3.345 at 0.4, 2.927 at 0.35): the rule gives 0.35, owner-gated (Q10); the test fails at its rule line until the patch moves; CI: pending | 0.849 / 0.767 (six steps 0.787), pass (P5 baseline); the unswitched control and the rule: none: no box car run | main states none (its gate, not a figure: patch 0.35, .work/decisions/D-2DG5BJ2GEKOAFV5T-the-w-gates-hold-at-the-game-s-step-the-60-hz-figu.md:31) |

#### T5a

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|

#### T5b

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|


## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
Durable records promoted from these keep the why and resolving refs (path#symbol) only; figures stay in tests and Evidence.
- [ ] decision: road wheels are derived from the typed vehicle by fitting, axle and side, joined to their bodies by fitting id; no mapping document (lead's call)
- [ ] decision: the chassis keeps skelly's frame; the hub's rest is its site, so the car stands at the placement offset, apart from the spring's static sag; springs sized by skelly's static load shares (lead's call)
- [ ] decision: the game's step rate and sub-steps as step-rate confirms them against its five gates (baseline 240 Hz in 8, lead's call); refs content/tuning.json, content/world_settings.json
- [ ] decision: the stepper's catch-up budget is 8/60 s, not a step count, so a faster rate does not shrink it; refs src/sim/stepper.pmr
- [ ] decision: a step's 95th-percentile cost is under 1 ms in release on the fixed runup workload, a new pomar budget (24 % of a core at 240 Hz), not inherited from the Goose line
- [ ] decision: (Q3, owner chose (a); Q6 (a) keeps the Goose chase camera) S4's drivetrain is the engine curve through an automatic gearbox in high range, reverse on the brake below a set speed, the fixture's constant drive kept apart
- [ ] decision: rolling resistance belongs to the tyre; surfaces stay at 0, answering S3's open point; W's theory runs with it at 0
- [ ] decision: a tuning reload and a placement are separate requests; a launch (start, `-start`, restart) gives a fly-by start its authored speed, a recovery (reset) is at rest and never replays it (a departure from the Goose line, which ignored start speeds)
- [ ] decision: a step rate ships only if it passes every step-rate gate; else the owner decides the trade-off
- [ ] decision: a tuning override is a partial document over the named content documents, merged by member and by id, refusing what the base lacks, then read by each document's own loader
- [ ] decision: the course's materials are the one source of surface grip; content/materials.json keeps the tyre (with S3)
- [ ] decision: (Q7, owner chose (a)) R reloads the tuning and then recovers at rest, as D-DZYKDUKDU4SMWJHG says; the restart command reloads and launches; no third key
- [ ] decision: supersede D-447YERD6PZCFC5AJ: the chase camera follows the chassis from its own content document
- [ ] decision: the render contract gains a screen-space text layer; the font is licensed content (lead's call)
- [ ] decision: S1's stand-in retires; the playable launch opens in Chase; the orbit view turns about the driven car, with no separate inspection mode (Q8, owner chose (a)); the first drive opens at s5a_standing_runup (Q9)
- [ ] decision: (Q10, owner chose (a)) the Goose rulings carry as gates unless they conflict with a pomar decision or this line measures materially differently; W7's patch moves to 0.35 only on DESIGN §4's measured rule
- [ ] decision: (owner, pomar-s2-showcase) S2's orbit view keeps the release's showcase; S4 draws exactly the parts it simulates, the spare included
- [ ] backlog: S5a input on this line too: the Goose owner's first-drive notes (gearing, coasting drag, understeer; af26120^ STATE) and the off-centre drift question (B-5OBP6ABKE24XUF6S on main)
- [ ] backlog: S5 candidates with evidence, not commitments: gear holding in the air (B-DTCOKS3Q6YYFOX7M on main), axle beams on crossed ground (B-6HQ4DFTH67RYX6NT on main)
- [ ] backlog: S2's "load content/vehicle_tuning.json in Content.load" and "measure the 742 boxes" close in rig and step-rate
- [ ] backlog: W's "the handbrake has no device binding yet" closes in input; B-ATUWHLHXZDVQNXX2 closes with the owner's drive
- [ ] learning: (to confirm in step-rate) W's corner rig measured height variation per step, not absolute sink, so it cannot speak for the road drop the Goose line measured on the 4x4 (D-WLIIH7NBQGAYV46D on main)
- [ ] process: a slice that ran on another line after its milestone retired its units needs a carry entry when the line's slice opens, not at its design review
- [ ] process: two task PRs green apart broke pomar together (#48's tests named a fixture call #49 renamed); before merging the second of two open PRs, merge pomar into it and let its CI run again

## Log
- 2026-12-16 initialized
- 2026-12-16 design and plan written from wave A's PRs and the Goose line's S4; ten questions for the owner
- 2026-12-16 design review (astra, not ready, 12 findings) answered: lead settled Q1, Q2, Q4, Q5; per-scenario gate table; step-rate acceptance and S3 migration; one surface source; reload against D-DZYKDUKDU4SMWJHG; golden shares; placement apart from recovery; release path; Chase by default; ownership of shared boundaries; S5 kept out; Goose citations verified and carried in the milestone PLAN
- 2026-12-16 re-review 2 (astra, not ready, 9 findings) answered: anchor below the site by the 62.1 mm sag, W1.1's lean bound; the gate table splits kept from Q10(a) assertions with rates and controls, W11.3 at production rolling resistance; reload apart from placement, restart launches; step-rate ships only a passing candidate, after #28, with an 8/60 s catch-up and a labelled 1 ms budget; W7 read on the matched unswitched control; W10's runs named
- 2026-12-16 re-review 3 (astra, not ready, 6 findings; the lead corrected the sheet's Q10(a)) answered: the gate table splits always, replaced and added gates, step-rate's unconditional; W11.3's continuous-off penetration diagnostic; W3.2's exact spin ratios; the cost workload on a fixed runup route at 15 m/s; W6.3's tilt and W11.2's control restored
- 2026-12-16 2026-12-16 owner answered Q3, Q6 to Q10 (each (a)) and accepted S2's showcase (S4 draws the parts it simulates, spare included); held on the owner's pause of new starts
- 2026-12-16 phase initialize → execute
- 2026-12-16 owner resumed new starts; tasks rig (U-RD5ITCW2WHZKO72U), input (U-BEUYFN5P5LVGUY4I) and override-merge (U-APP5JNLMI562SW3J) opened
- 2026-12-16 task render-text (U-GKLAA42MRME5B7FG) opened; override-merge in astra review (PR #38)
- 2026-12-16 task chase-camera (U-YJMUJMVZ5JGIUHVI) opened on input's branch; input in astra review (PR #39)
- 2026-12-16 task drivetrain (U-ME6ZFMDVL2VRX2HA) opened beside rig; render-text in astra review (PR #40), input in re-review (PR #39)
- 2026-12-17 2026-12-17 waves 0-2 merged but w-on-4x4 (rig #44, drivetrain #48, showroom #49, step-rate #58, game-drive #64, tuning-integration #72, overlay #78); w-on-4x4 being planned (survey of DESIGN §4's rows, split into tasks, astra review before coding); drive-and-feel after it
- 2026-12-17 w-on-4x4 plan reviewed by astra over six rounds (physics and figures independently confirmed); kept as W-ON-4X4.md; T1 w-harness-4x4 (U-W72PVN36ZDH43HSD) started
