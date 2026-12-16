---
phase: execute
parent: U-ICF7XXGQ3VCBUY5G
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - 'The owner drives skelly-assets'' classic 4x4 on the proving ground in the C3 build, with keyboard and with gamepad, and signs off its feel as weighty and forgiving on a dert sheet that records the build and tuning identity: it leans, grips and slides progressively and stays forgiving to drive'
  - That drive covers road speeds (accelerating, braking, cornering), rough ground (slopes, bumps, kerbs), jumps, landings, rollovers and recovery, surfaces of different grip, and contact with moving props and other vehicles, with believable physics and inertia
  - The W scenarios W0 to W12 run headless on the 4x4 in the C3 CI job and pass each gate at the rate D-2DG5BJ2GEKOAFV5T names for it
---

# milestone/physics-and-vehicles

## Purpose
Prove that a vehicle feels right in C3 plus Box3D: skelly-assets' classic 4x4, with its exported physical properties, driven on the proving ground, with the Goose line's milestone 1 acceptance (D-UJCKJY3HR4YHVRY7), so the three languages are judged on the same game.

## Scope
In: the slices in PLAN.md: S1 and the Box3D binding proof (B) side by side, wave A (S2, S3, W), S4, wave C (S5a, S5b, S5c), S6. The SDL3/GL spike (U-CW75WD46AEWFTAMM) is done and feeds S1's window step.
Out: milestone 2's backlog items (other ground, measurable criteria, thin obstacles, a character), more vehicles, other platforms and a browser build (D-73CFM6YJXEGNM6FO), and any Goose code on this branch (D-QMUDI4KZELTBSTTF).

## Context & constraints
- Binding on this line: kickoff D-73CFM6YJXEGNM6FO (C3 0.8.7 through mise and mise.lock, vendored bindings by commit, mise file tasks, Linux only, PRs into c3 with a C3 CI job of their own, JSON tuning); parity D-UJCKJY3HR4YHVRY7 (the Goose milestone's acceptance and its W gate matrix D-2DG5BJ2GEKOAFV5T, the five-dimension three-way evaluation); physics D-X6QECLN7S6XDHDR5 (Box3D at the Goose revision through C3's extern, its own CMake with pomar's configuration, layout and by-value round-trip tests first); renderer D-YD3AIBGP4RRUNQEF (SDL3 and OpenGL); D-QMUDI4KZELTBSTTF (the port reads the Goose code on main, at the commit each unit names).
- Kept from the Goose line, language-free: pillars D-VYHUNOROGJHUMLAJ, vehicles D-VI6GHHVTED4CSCEW, wheel joints D-NX224MMW3L42D7YP (its contact-callback policy open to the owner), proving ground D-DD5YX23AM4W3IDTS, fixed step D-F3G7J4PTL2L7V7IN, the step D-WLIIH7NBQGAYV46D, licence D-JO7PNQYUUANSDMVD.
- The authority for what each slice carries is the retired Goose units at d4e4fb3 (and, for delivered slices, the parent of their closing commit), read through the carry-over inventory; the pomar line's findings are inputs, not constraints.
- No cornerstones before this milestone closes (B-5CH27PXD6MLYRGBK).
- The owner's calls on sheet c3-m1-calls (PLAN.md, "Open to the owner") hold wave A's opening: the tyre rule changes S3's surface content and W's predictions, and the parity default shapes every slice design.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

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
- 2026-12-16 Opened with the slice plan (PLAN.md) and S1 U-BNLD6BFE3AYRK3OT; the owner's calls drafted as sheet c3-m1-calls (tyre rule, contact callbacks, parity default, formatter, feel notes, Goose refs), for review before it goes out; they hold wave A, which is not opened yet, so no open unit is held
