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
  - 'The W scenarios W0 to W12 run headless on the 4x4 in the C3 CI job: every gate and structural assertion passes at its unchanged threshold, at the rate D-2DG5BJ2GEKOAFV5T names for the gates it changed (W7''s 0.35 patch in both scenarios included), and each figure that decision marks measured is reported beside its gate'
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
- The authority for what each slice carries is the retired Goose units at d4e4fb3 (and, for delivered slices, the parent of their closing commit), each listed in PLAN.md's Sources; the pomar line's findings are inputs, not constraints.
- Parity fixes the acceptance and the gate matrix: no owner default changes a gate's threshold or rate, and a recomputed figure is a prediction, never a threshold (PLAN.md, "What parity fixes").
- No cornerstones before this milestone closes (B-5CH27PXD6MLYRGBK).
- The owner's calls on sheet c3-m1-calls, answered (PLAN.md, "The owner's calls"): the tyre's own grip with surfaces as factors (D-G56RCNKVLOCELJNC), contact callbacks unused (D-PV3AU6XJN4FGTJT5), each divergence between the lines ruled by the owner when its slice opens (D-5JO7DWGY6YPT64RZ), and a formatter found and enforced before S1 closes.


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
- [ ] process: the planner was briefed on a branch that lacked the spike's records, so B-QLGHOC5ZWSHJNP4D could not be folded with --from; brief a planner on a branch that already holds every record it is asked to fold
- [ ] process: awaiting on a parent holds all its children, so the owner's calls cannot hold planned slices (B's scope, S2, S3, W) without also holding S1; a way to hold a planned child, or opening it held, would fill the gap

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 Opened with the slice plan (PLAN.md) and S1 U-BNLD6BFE3AYRK3OT; the owner's calls drafted as sheet c3-m1-calls (tyre rule, contact callbacks, parity default, formatter, feel notes, Goose refs), for review before it goes out; they hold wave A, which is not opened yet, so no open unit is held
- 2026-12-16 Review (astra) fixed: the gate matrix is fixed outside every owner default, W7 at 0.35 included, and criterion 3 keeps its controls and measurements; B resolves the Box3D pin from goose_physics@805ad86 first; the feel notes are historical inputs and the feel-notes and goose-refs questions are dropped; Sources replace the scratch inventory
- 2026-12-16 Re-review (astra) fixed: the W rates as D-2DG5BJ2GEKOAFV5T classifies them, structural assertions gated throughout, W0 to W12 in criterion 3; the reset question states R and F5 under each default, F5's restart kept only as the answer leaves it
- 2026-12-16 owner's calls (sheet c3-m1-calls) recorded: D-G56RCNKVLOCELJNC (tyre 0.775, surfaces as factors; surfaces.json converted), D-PV3AU6XJN4FGTJT5 (callbacks unused; spike B-M4EJRNIISOPIIFER), D-5JO7DWGY6YPT64RZ (each divergence to the owner), formatter found and enforced in S1
- 2026-12-16 S1 (U-BNLD6BFE3AYRK3OT) delivered and closed: the toolchain pin, fixed-step simulation and window, the checks (boundary, SDL3, pins, c3fmt format) and the C3 CI job, green on 61f33de in pull request #37, awaiting merge; its five-dimension learning is L-G2JK3LBRQMYUIRJS, and the format check the owner asked for is enforced (c3fmt)
- 2026-12-16 B (U-UR4PEQBYMDFSU67J) delivered and closed: Box3D pinned as a submodule and bound through extern with no adapter, the unbound check, 63 tests, green on 4d4db43 in pull request #43; its five-dimension learning is L-HDCK24YVWPRSOLAW; the world constructor and the world settings in content are W's first PR
- 2026-12-16 S2 opened as U-ZIFGFO2FHLQZ444Y (slice/4x4-assembly-import) in initialize, designed, with the showroom question on sheet c3-s2-showroom
- 2026-12-16 S1 merged into c3 (1f0e014, #37); wave A opened early on B's reviewed code, W and S2 in design
- 2026-12-16 S2 (U-ZIFGFO2FHLQZ444Y) delivered and closed: the cached sources, the GLB reader, the assembly weighed by skelly's rule, the typed vehicle and its cited tuning (matching the golden's driving section without the suspension beams' riders, which a rigid chassis does not keep; the suspension is S4's), the chassis mass through B, the render contract with one verified sRGB encode (D-U5HTVHZ7CQKPLU7G) and the showroom, in six pull requests (#61 the last); the owner judged the showroom's look right and the native render-check passes on turd1 (Mesa 25.0.7, GL 4.6 core, sRGB, six panes, 46010ce)
