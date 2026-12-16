---
phase: execute
parent: U-FICPOEGLQKZ4SZ6R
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
Prove that a vehicle feels right in pomar plus Box3D: skelly-assets' classic 4x4, with its exported physical properties, driven on a hand-built proving ground, with the same acceptance as the Goose line's milestone 1 (retired here as U-CYOKJ7DQOPD7RTFN; it continues on main), so the two languages are judged on the same game.

## Scope
In: the slices and the renderer spike in PLAN.md.
Out: milestone 2's backlog items (other ground, measurable criteria, thin obstacles, a character), more vehicles, other platforms, a browser build.

## Context & constraints
Binding on this line: kickoff D-DZYKDUKDU4SMWJHG (pomar v0.1.0 pin, Linux only, PRs into pomar with a pomar CI job of its own, herder roles, JSON tuning); parity D-ZGDPJIVDXUXGOJBF (the Goose milestone's acceptance, the evaluation on five dimensions); physics D-75UCGDI4NJ6HMGKU (Box3D at the Goose line's revision through pomar's extern, thin C adapter allowed, proved first by a small test); renderer D-L2CXEDKE2I65SMW6 (SDL3 and OpenGL after a spike, task U-N7KCLZ2K4L2NWWTC).
Kept from the Goose line, language-free: pillars D-VYHUNOROGJHUMLAJ, vehicles D-VI6GHHVTED4CSCEW, wheel joints D-RVOUF5ERZNJVVNK6, proving ground D-BI2B7SFTJORIACPV (on this line, superseding the Goose line's, for paved regions built as one mesh), fixed step D-F3G7J4PTL2L7V7IN, licence D-JO7PNQYUUANSDMVD.
No cornerstones before this milestone closes (B-5CH27PXD6MLYRGBK).

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- S2 delivered: the classic 4x4 loads from pinned sources, matches skelly's golden (chassis 1580.6 kg, wheel 26.6 kg), is built as a Box3D body with that mass data and drawn in an orbit view; 585 tests pass on the real pack
- S2 criterion 5, answered by the owner (accept-showcase, D-3LCEHTOYL2BQGPQV; S4 draws exactly what it simulates): the orbit view's showcase draws the release's 77 sites from 62 models (src/assets/vehicle_look.pmr, vehicle_look_test.pmr), while the physical assembly is 71 fittings plus the stowed spare as chassis kit and the showcase omits that spare; the owner accepted the release showcase for S2

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the tyre friction rule (PLAN.md): multiply, the tyre at skelly's mean peak, surfaces as factors of dry asphalt; recorded once the owner accepts the dry figure and W3.4 and W7 have measured it

## Log
- 2026-12-16 initialized
- 2026-12-16 carry-over review: PLAN keeps S3's props extension and seam fallback, has W's predictions recomputed, restores the separate go/no-go at close, takes retired units from dp dig only; the spike's result recorded
- 2026-12-16 phase initialize → execute
- 2026-12-16 owner started the drive toward milestone 1 completion (/loop /dev-drive parallelism=3); adapted plan taken as approved
- 2026-12-16 wave A opened in initialize with designs: S2 U-GO4FAHXPAJENBQ6G, S3 U-4I7722ARMW3ULA7G, W U-OMJTIPX336RZR5EK; the tyre friction rule proposed in PLAN.md
- 2026-12-16 wave A design review (astra): one owner for each shared piece (W: import boundary, world settings, friction, handbrake; S3: the sim's world and poses; S2: render extension); content readers take bytes; friction table at stated precision
- 2026-12-16 drive: wave A designs reviewed by astra and revised (branch pomar-wave-a-designs); owner calls on sheet <shelf>/drive-calls/pomar-m1-wave-a.ask.json
- 2026-12-16 S1 (U-AX4RWFYEIX2RPTSY, toolchain-loop-ci) delivered: pinned pomar, fixed-step sim behind commands, checks, hooks and CI, SDL3 and GL window; PR #4 ready after four astra rounds, merge pending
- 2026-12-16 slice B (box3d-binding, U-EYDT2WWLGYPPFMZW) delivered: Box3D reachable from pomar through extern with no C adapter, proof green in CI (PR #7)
- 2026-12-16 slice S3 (proving-ground, U-4I7722ARMW3ULA7G) delivered: the course as JSON content in the sim's Box3D world, each paved region one welded mesh (all 23 seams within 3 mm), grip by the friction rule, a free camera and scripted kinematic targets; PRs #13, #19, #20, #21 and #28; evidence learning L-NQILHZ564BPSQZEC
- 2026-12-16 S2 (slice/4x4-assembly-import, U-GO4FAHXPAJENBQ6G) delivered: pins and verified fetch (#12), render contract and the 4x4 drawn (#15), assembly by skelly's rule against its golden (#16), chassis mass data read back through Box3D (#22), orbit view with its CI framebuffer read-back (#23), tar reader on the verified archive and the committed golden (#26); evidence in L-TNVEO56YZQGRJ6KT
