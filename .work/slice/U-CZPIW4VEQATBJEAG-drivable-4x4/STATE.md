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

4x4 figures: `DARG_REQUIRE_VEHICLE_SOURCES=1 mise run test -- -v` at task/w-bump-landing-4x4 (7f113b63; since then only labels naming the 60/4 run were reworded, no figure or line moved), /scratch/agent1/darg/U-SPFHEO3CQLWDTCJF/after1.txt, cited as A:line. Box car: the P5 baseline, B:line (baseline.txt, same folder). CI verdict on every 4x4 cell: pending, the lead's push (CI prints no passing figure, P6). Goose: G1 = D-2DG5BJ2GEKOAFV5T line 20 and 26-27, G2 = `af26120^:.work/slice/U-G5LR22KCG5ZHPFIS-drivable-4x4/STATE.md` lines 88-96, both read from the Goose checkout's main; the Goose 4x4 carried rolling resistance 0.015, this 4x4 has 0 (the box car's), so Goose's speed figures are not like for like.

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|
| W6 run 1 (0.10 m at 3 m/s): hub rise most / least, travel, pitch, settle, 1.01 | 60/4 | every W bound passes: hub rise 0.10337 / 0.10214 m, pitch 2.85 deg, speed after over before 0.5576 (A:293-312) | hub rise 0.103375 m, pitch 2.847 deg, speed after over before 0.55686 (B:6614-6625) | main states none |
| W6 run 1: tub's least clearance over the ridge (CLEARANCE_LEAST 0.10 m) | 60/4 | 0.11573 m, pass; the per-box reading (A:301) | 0.16143742 m, the same reading (B:6622) | main states none |
| W6 run 1: largest lean (30 deg, added) | 60/4 | 2.85 deg, pass (A:311) | none: no box car run | main states none |
| W6 run 1: structure (meets the ridge, finite, no wheel touches the chassis, hubs back on their lines, rear tyres clear, flat coast matches) | shipped 240/8 | passes; hub rise 0.10247 m, pitch 2.87 deg, lean 2.87 deg, clearance 0.1115 m recorded (A:320-345) | none: not run at shipped | main states none for the structure; lean 2.70 deg (G2:95) |
| W6.1 speed when both rear tyres clear the ridge over the matched flat coast, in [0.6, 1.0] (added) | 60/4 | 0.55587, FAIL: local miss, CI pending (P9, Q-O1); both existence checks hold (A:313-314) | none: no box car run | main states none like for like (rolling resistance differs; see the context below) |
| W6.1 the same ratio | shipped 240/8 | 0.58354, recorded (A:344) | none: no box car run | main states none like for like (see the context below) |
| W6 0.20 m ridge at 6 m/s: largest lean (30 deg, added) | 60/4 | 4.46 deg, pass; the stroke's end is not reached, -0.0207 m (recorded); speed lost 6.84 m/s (A:348-358) | none: no box car run | main states none |
| W6 run 2 (0.20 m at 15 m/s): the stroke's end, W's 30 mm give | 60/4 | +0.0317342 m past it, the tracked exception pinned in (30, 35] mm; lean 17.19 deg recorded (B:462,469; the pin B:719) | +0.0150568 m, lean 15.88 deg (B:6557,6564) | W6 lean 38.7 deg at 15 m/s at 60 Hz, measured (G2:95) |
| W6 run 2 | shipped 240/8 | -0.0359678 m past it (within W's give), lean 10.86 deg, structure judged (B:411,418) | none: not run at shipped | 8.81 deg lean at the game's step (G2:95) |
| W6.3 crossed ground (0.06 m): the least share of static load, at least 0.10 | 60/1 reference (the contact loads); the crossing's check at 60/4 | 0.11014 (wheel rear left, 5.58 s), pass; static_load from `car::corner` asserted to 1.1e-4 against golden (A:401) | 0.13642877 (B:6594) | main states none |
| W6.3 tilt under 6 deg (judged inclusive at 6 deg, W's `within`) | 60/4 | 1.7402 deg, pass (A:402); the one-sub-step (60/1) reference run reads 1.8248 deg (A:391) | 1.7279 deg (B:6600) | main states none |
| W6.3 the 0.15 m run, recorded | 60/1 and 60/4 | at 60/1: least share 0.3135, speed at the end 0.209 m/s, 9.54 m; at 60/4: tilt 4.18 deg (A:367-379) | 0.28348285 least share (B:6575) | main states none |
| W8 landing from 0.1 m and 0.5 m: every bound at 2 and 4 sub-steps, 8 control but sink | 60 Hz | every bound passes; tub clearance 0.1726 / 0.1154 m, sink 0.0021 / 0.0040 m at 4 sub-steps (A:424,423,459,458) | tub 0.3001 / 0.2429 m, sink 0.0021 / 0.0039 m (B:6711,6710,6746,6745) | main states none |
| W8 landing from 0.1 m and 0.5 m: the step-rate's own gates, sink under 0.05 m | shipped 240/8 | sink 0.0020449 / 0.0037410 m, tub 0.1697 / 0.1117 m, pass (B:430,441,431,442; this task changes nothing in them, they run in holds_every_gate) | none: not run at shipped | main states none |
| W8 landing from 2.0 m: 2 and 4 sub-steps | 60 Hz | every bound passes; sink 0.0235 m at 2, 0.0075 m at 4 sub-steps (A:490) | sink 0.00727 m at 4 (B:6777) | 0.0073 m (G2:90) |
| W8 landing from 2.0 m: 8 sub-steps control, chassis speed at the end (at most 0.02 m/s) | 60 Hz | 0.058886 m/s, FAIL: local miss, CI pending (P9, Q-O2); sink 0.079 m recorded (A:494,498); a 12 s diagnostic at 8 sub-steps reads 0.058 to 0.0616 m/s, at 4 sub-steps 0.0 | 0.0 (B:6781), sink 0.0790 m (B:6785) | main states none |
| W8 landing from 2.0 m, constraint hertz 30, 60, 120, recorded | 60 Hz, 4 sub-steps | sink 0.0075025 m and tub 0.0082 m at all three; the peak off-line distance 0.00016746 m at 30 and 0.00014359 m at 60 and at 120 (A:509,517,525 and the lines after each) | sink 0.0072702 m and tub 0.1358 m at all three (B:6791-6808) | main states none |
| W8 landing from 2.0 m: the step-rate's own gates, sink under 0.05 m | shipped 240/8 | speed 0.0, sink 0.00693 m, pass (B:448,452; this task changes nothing in it, it runs in holds_every_gate) | none: not run at shipped | 0.0077 m (G2:90) |

Context, not comparison cells (a different quantity, height, rate or rolling resistance from the 4x4 row above, so it is kept out of them): the Goose 4x4's W6.1 speed ratio, at rolling resistance 0.015, was 0.692 at 60 Hz and 0.700 at the game's step (G2:96), and G1:20 gives its end-of-run share 0.42 / 0.43; its W6.1 tub clearance 0.172 m was read over all 742 chassis boxes above the ground (G2:88); its W6 lean at the game's step was 2.70 deg for the small ridge, 9.80 deg at 6 m/s and 8.81 deg at 15 m/s, gated at 60 Hz for the small ridge and 6 m/s (G1:26, G2:95); its W6.3 lightest wheel was 0.119 at 60 Hz and 0.100 at the game's step, at 0.08 m (G2:88); its W8 sink at 2 m was 0.0073 m at 60 Hz and 0.0077 m at the game's step (G2:90); and at 2.0 m and 8 sub-steps at 60 Hz its tyre sank 7.9 cm (landing_fixture header).

#### T4

| row | rate | 4x4 | box car | Goose 4x4 |
|---|---|---|---|---|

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
