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

#### T5a

4x4 figures are from a local `-v` run of `mise run test` (DARG_REQUIRE_VEHICLE_SOURCES=1), CI verdict: local pending CI. Box car figures are from the T5a baseline (`mise run test -- -v` on the unchanged branch; baseline.txt lines cited are in /scratch/agent1/darg/U-E3QH6KTC3D4H6ZZM, not durable). Goose figures are what `main` states; the S4 Evidence that held the rest was deleted at finalize (it is in history at af26120^, `.work/slice/U-G5LR22KCG5ZHPFIS-drivable-4x4/STATE.md:98-100`), cited as history, not main.

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|
| W11.1 wall, continuous on: chassis' reach past the far face (must be <= 0), past the near face (<= 0.05) | 60 Hz / 4 | -0.0499 m, +9.7e-05 m; tyres past far -0.4270 m; pass; local pending CI | -0.04998 m, +1.9e-05 m; tyres -0.0450 m; pass (baseline.txt:6817) | main states none (gated "as before", D-2DG5BJ2GEKOAFV5T line 28) |
| W11.1 control, continuous off: chassis' reach past the far face (must be > 0.1), tyres not past | 60 Hz / 4 | chassis -0.04997 m FAIL, tyres -0.4272 m pass; MISS, local pending CI (Q-O3) | chassis +0.2646 m, tyres -0.0207 m (baseline.txt:6826); that run was only recorded (`Mode.Record`), never judged: its figures would satisfy the new predicate, but no judged control ran | 1.195 m past the far face against the old 0.5 m ceiling (D-2DG5BJ2GEKOAFV5T:20); tyres -0.059 m, in history only (af26120^ STATE.md:98) |
| W11.2 strip, share of speed after (recorded) | 60 Hz / 4 | 0.8029; rear wheels 63.49 / 63.49 m past; lean 0.0 degrees; pass; local pending CI | 0.8160; lean 0.0 degrees (baseline.txt:6835) | 0.796 measured at 60 Hz, in history only (af26120^ STATE.md:99) |
| W11.2 strip, share judged [0.8, 1.05] | 240 Hz / 8 (shipped) | 0.98596; rear wheels 77.61 / 77.62 m past; lean 0.0 degrees; pass; local pending CI | none: no box car run at the shipped rate | 0.963, gated 0.8 to 1.05 (D-2DG5BJ2GEKOAFV5T:29 for the bound; the figure in history only, af26120^ STATE.md:99) |
| W11.2 strip control, continuous off (recorded) | 60 Hz / 4 | 0.9973; lean 0.2755 degrees; rear wheels 78.49 / 78.48 m | 0.9973; lean 0.0593 degrees (baseline.txt:6842) | main states none |
| W11.3 step, continuous on: outcome and bounds | 60 Hz / 4 | rebounded; arrived 7.658 m/s; at rest (speed 0.0); front 1.998 m short at the end, furthest +0.592 m; heading 2.205 degrees; thrown back 0.8232 (<= 1.2); rolled back 2.641 m (<= 5.047); lean 0.0; sink 0.0067 m (<= 0.05); run needs 12.745 s of 14; pass; local pending CI | none: no box car outcome-predicate run; the old test only asserted "neither climbed nor at rest", speed at end 0.9018, front 1.614 m short, furthest +2.860 m, sink 0.0337 (baseline.txt:6851-6857) | rebounded at 60 Hz, reverse 0.113 of 8 m/s, stood 2.51 m short, in history only (af26120^ STATE.md:100); main states none |
| W11.3 step, continuous off: outcome and bounds | 60 Hz / 4 | rebounded; arrived 7.658 m/s; at rest; front 1.751 m short, furthest +0.601 m; heading 4.007 degrees; thrown back 0.7780; rolled back 2.403 m; lean 0.0; sink 0.0825 (recorded only); pass; local pending CI | none: no box car outcome-predicate run; the old run was recorded, not judged: climbed, 4 wheels on top, speed at end 0.8956, furthest +12.664 m, sink 0.0829 (baseline.txt:6865-6871) | rebounded, reverse 0.093 of 8 m/s, stood 1.61 m short, in history only (af26120^ STATE.md:100); main states none |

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
