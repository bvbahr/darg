---
phase: initialize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - The assembled 4x4 from S2 drives on S3's course on wheel joints from W, road wheels mapped by site in typed content (spare excluded), with a basic drivetrain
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
In: the 4x4 from S2's assembly and typed vehicle on W's wheel joints in S3's world; road wheels mapped by site, spare excluded; static load shares and the 7 mm sag; a safe spawn at the course's starts; a basic drivetrain (engine curve, automatic gearbox, high range); gamepad and keyboard input with deadzones, disconnect, steering assistance and default bindings; reset; the overlay and the text it needs in the render contract; tuning overrides and reload; the chase camera; W0 to W12 on the 4x4 and the box car's removal; the README's build-and-run; the feel-notes sheet; retiring S1's stand-in.
Out: low range, clutch and shift time, engine braking and inertia, gears by the driver, the slip curve, anti-roll, solid axles, air drag (S5a); rough ground, landings and rollover tuning (S5b); props and a second car (S5c); cast-based wheels (D-RVOUF5ERZNJVVNK6); sound; any platform but Linux.

## Context & constraints
- Builds on unmerged work: W's seam and vehicle layer (PR #27, W5 to W12 still to come), S3's course world and paving (PR #28), S2's finalize (PR #29). PLAN.md's wave 0 needs none of them.
- The command boundary stands (D-F3G7J4PTL2L7V7IN): input assists on its side and the sim never reads a device; scripted runs replace devices and clock in one place (D-3HXIK776YJZPUUJP).
- What is drawn goes through src/render (D-TKQR7RZDDWYT3UD2); looks and bindings are content with loaders in src/content (D-BME2TSTSRWPAP4GA); tuning not owned by the export is validated JSON with a reload key (D-DZYKDUKDU4SMWJHG); driving values come from skelly at the pin (D-VI6GHHVTED4CSCEW).
- The friction rule is the milestone PLAN's: the tyre's 0.775 times the surface factor.
- The Goose line's S4 (U-G5LR22KCG5ZHPFIS, closed on main after this milestone retired its Goose units) is the prediction for every figure and the source of the owner's earlier rulings (sheet s4-feel).
- Pinned pomar v0.1.0; checks through tools/; build output under DARG_BUILD.

## Next
The owner answers DESIGN.md's questions (Q1 to Q10) on a dert sheet. Then the first task to start is **input** (PLAN.md, wave 0), which needs nothing unmerged; overrides and chase-camera can start beside it.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: (with the owner, Q1) road wheels map to corners from S2's typed vehicle by axle and side, refusing any other layout; no separate mapping document
- [ ] decision: (with the owner, Q2) the chassis frame is skelly's placement frame; hubs rest at their sites and the car stands 7 mm above the ground, each spring sized to its static share as skelly's staticLoadShares gives it
- [ ] decision: (with the owner, Q3) S4's drivetrain is the engine curve through an automatic gearbox in high range with reverse on the brake below a set speed, as the Goose line's D-FPHPJDPBSYO2GXX2; the rest of skelly's drivetrain waits for S5a
- [ ] decision: (with the owner, Q4) the game's step rate and sub-steps, settled by the rig task's measurement against W's 60 Hz proposal and the Goose line's 240 Hz in 8 (D-WLIIH7NBQGAYV46D on main)
- [ ] decision: rolling resistance belongs to the tyre (skelly's vehicle resistance 0.015); surfaces stay at 0, answering S3's open point
- [ ] decision: a tuning override is a partial document over the named content documents, merged by member and by id, refusing what the base lacks, then read by each document's own loader
- [ ] decision: (with the owner, Q7) F5 reloads and restarts at the start; R resets under the tuning in force
- [ ] decision: supersede D-447YERD6PZCFC5AJ: the chase camera follows the chassis from its own content document
- [ ] decision: (with the owner, Q5) the render contract gains a screen-space text layer; the font is content
- [ ] decision: (with the owner, Q8) S1's stand-in retires once the 4x4 drives; the orbit camera turns about the driven car
- [ ] backlog: the milestone PLAN's carry list has no entry for the Goose line's S4, which closed on main after the retirement; add one (Q10) so S5's slices read it too
- [ ] backlog: the Goose owner's S4 feel notes (gearing, coasting drag, understeer) and the off-centre drift question are S5a input on this line too (B-LPYD3IR6FZRSRQFG, B-5OBP6ABKE24XUF6S on main)
- [ ] backlog: the automatic gearbox hunts in the air (B-DTCOKS3Q6YYFOX7M on main); hold the gear while no driven wheel is grounded, in S5b if not here
- [ ] backlog: S2's "load content/vehicle_tuning.json in Content.load once S4 consumes it" and "measure the 742 boxes" close in the rig task
- [ ] backlog: W's "the handbrake has no device binding yet" closes in the input task; B-ATUWHLHXZDVQNXX2 closes with the owner's drive
- [ ] learning: (to confirm in rig) the Goose line's sphere wheel sinks at road speed at 60 Hz (L-FPJ7IBNPAAUNB2AN on main); W's rig at the box car's load did not show it, so the rate a rig asks for depends on the vehicle on it

## Log
- 2026-12-16 initialized
- 2026-12-16 design and plan written from wave A's PRs and the Goose line's S4; ten questions for the owner
