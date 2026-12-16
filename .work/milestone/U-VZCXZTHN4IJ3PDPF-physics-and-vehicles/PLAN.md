# Milestone 1 (physics and vehicles), C3 line: slice plan

Adapted from the Goose line's owner-approved plan (milestone U-CYOKJ7DQOPD7RTFN, retired here; `dp dig U-CYOKJ7DQOPD7RTFN`) as the pomar line adapted it (`git show origin/pomar:.work/milestone/U-OTZ33ADLNWQZB23E-physics-and-vehicles/PLAN.md`). The slices and their acceptance are the Goose line's (D-UJCKJY3HR4YHVRY7); what changes is the toolchain, the binding to Box3D and the renderer. This plan names what each C3 slice keeps, recomputes, asks and drops against its Goose original; Sources, at the end, says where each original is read.

Every slice ends with a pull request into `c3`, the C3 CI job green, an independent review (reviewer from agent-herder.local.toml), and a learning on the five dimensions (toolchain, development friction, FFI, correctness, performance) that says for each finding whether C3 or a library (Box3D, SDL3, GL, Mesa, the vendor bindings) causes it, and where the Goose or pomar figure is missing or measured differently (D-UJCKJY3HR4YHVRY7).

## What parity fixes
The Goose milestone's acceptance, the W scenarios W0 to W12 with their gates, and the rates D-2DG5BJ2GEKOAFV5T sets for the gates it changed are fixed on this line. No owner default below changes them. That decision's classification, held as it stands:
- W2.1 drift: gated at the game's step (0.5 degrees, 1 m); the 60 Hz run and the centred control measured.
- W3.2: the lag gated at both rates at 0.8 of skelly's pedal (0.2 at 60 Hz, 0.1 at the game's step); the full pedal gated at both rates on what it does (the lighter rear locks, the other three roll).
- W6 lean: the 15 m/s ridge gated at the game's step (30 degrees) and measured at 60 Hz; the small ridge and 6 m/s gated at 60 Hz; the structural checks gated at every rate run.
- W6.1 speed after the small ridge: gated at 60 Hz (0.6 to 1.0); the game's step measured.
- W11.1 wall at 60 Hz: with continuous collision gated as before; without it, gated on the chassis passing the far face by more than 0.1 m and the tyres not.
- W11.2 strip: gated at the game's step (0.8 to 1.05); 60 Hz measured.
- W11.3 step at 60 Hz, continuous collision on and off: gated on its bounded outcomes.
- W7 grip patch: 0.35 in both scenarios.
Every other W gate and every structural assertion stays gated as the Goose scenarios state it. A measured figure is run and reported beside its gate, never asserted. A slice that recomputes a figure recomputes the prediction a gate is compared with, never the gate's threshold; a gate the C3 car fails at its threshold goes to the owner with the run, not to a new bound.

## Steps
- [ ] Wave 0: S1 merged (#37, 1f0e014) and B side by side; B delivered, pull request #43 pending merge. B's PR merges after S1's, as it joins S1's CI job and hooks.
- [x] The owner's calls that shape wave A (tyre friction, contact callbacks, parity default; sheet c3-m1-calls) answered and recorded before S2, S3 and W open.
- [ ] Wave A, after S1 and B: S2, S3 and W in parallel. What draws waits on S1's window step.
- [ ] S4, the first owner drive.
- [ ] Wave C: S5a, S5b and S5c, in parallel apart from S5a's differential measurement (below).
- [ ] S6: sign-off and close.

## Children

### Wave 0, now

**S1, toolchain, loop, checks and CI** (U-BNLD6BFE3AYRK3OT; Goose original U-76UT6GGOXOEKRJB3)
- Keep: a fixed-step simulation behind the input-command boundary, devices becoming commands and the simulation reading no device, window or clock, with digital steering assistance on the input side (D-F3G7J4PTL2L7V7IN); one source for the game's step, content/tuning.json's step_hz, reached by the tests through one shared entry (D-WLIIH7NBQGAYV46D); glTF's frame, +z forward and +y up (D-3AVGS3PLOADD4OHI); the render loop interpolating between steps through a shared transform, render and camera contract; a CPU-only test entry that opens no window and polls no input; a loader that refuses a whole file naming the key (the pillars); blocking checks on a copy of what is staged; PILLARS.md naming what enforces each pillar; the scenarios of the Goose tests (sim, input, pose, tuning).
- Recompute: the toolchain is c3c 0.8.7 through mise with its checksum in mise.lock, and the sdl3 and opengl bindings copied from c3lang/vendor bd2c686 (D-73CFM6YJXEGNM6FO); `mise-tasks/check` gains the C3 compile of every target, the boundary, SDL3 and pin checks and a format check, beside the licence lint and the vehicle-sources test it holds; the local hook runs it and then `dp check --staged`, and the CI job runs it with the tests and the windowed build linked against the minimum SDL3 (dp check cannot run on GitHub's runners); the boundary check is rebuilt on C3's modules, pomar's closed allowlist (D-UNQS4ACRPKGABQ33) as an input; the window step builds on the spike's findings.
- The format check: c3c 0.8.7 has no formatter of its own, which does not show that no usable one exists. S1 starts without one, and closes only with a format check enforced (the owner's call, sheet c3-m1-calls: find one, cursorily, and fork it into shape if need be).
- Folded in: B-QLGHOC5ZWSHJNP4D, the minimum SDL3 and a check that fails a change calling a binding function that SDL lacks.
- Drop: the Goose submodule, its compiler build and its pin-by-import check; goose_gfx and the lavapipe Vulkan path; the Goose test code itself.

**B, Box3D binding proof** (no Goose original: Goose's physics package wrapped Box3D in its own C layer. Pomar's U-EYDT2WWLGYPPFMZW is the precedent.)
- First, the pin. The Goose line's known pin is its package, goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f (main's src/*.goose import lines). Read on 2026-12-16 from a fetched copy of that package, its third_party/box3d gitlink is f555ee42084e0b43cbffa863f40bff8117c08896, the revision pomar pins. B resolves it again from the package's own repository and records the full revision with its source before it adds the submodule; a mismatch goes to the owner before any pin is adopted.
- Then: Box3D at that revision as a submodule, built by its own CMake in single precision, static, with floating-point contraction off, from a mise file task into DARG_BUILD; C3 extern declarations for what darg calls, with a thin C adapter only where the ABI needs one, each adapter function named in a learning (D-X6QECLN7S6XDHDR5); layout tests (size, alignment and field offsets of every struct that crosses, against the C compiler's own figures) and by-value round-trip tests; a headless world, body, wheel-joint and step test.
- Friction mixing, a mechanism separate from the owner's callback policy: Goose's package mixes friction through a world friction callback written in its C layer (its src/physics_core.c at that commit), not a shape setting, and pomar does the same in pomar. B confirms at the pinned revision how mixing is set and whether the callback can run on Box3D's worker threads, and treats both as hypotheses until its tests show them. If a callback is the mechanism, it is written in C3 and called from the solver: the line's first C-to-C3 callback, evidence of its own. Contact filters and pre-solve callbacks are a different question, the owner's (D-NX224MMW3L42D7YP).
- Pomar inputs: L-CGUCS3W43FKCOZMN (a submodule needs the pinned sources in the hooks, REUSE, CI and the build), D-X5ANOMHTIOTAULNZ and L-7JWBUJDEGFTN7F4J (REUSE and Box3D's samples), L-YRNVVLHQ2WIMWLGR (a stale wheel-joint force getter).
- Why a slice of its own and not part of S1: it carries the milestone's main FFI risk and an owner question if it fails, and W, S3 and S4 rest on it; inside S1 it would hold up the checks and CI everything else needs. The two share only the toolchain pin.

### Wave A, after S1 and B
The three run in parallel. What they share has one owner each, so no two slices write it and none waits on a guess:

| shared piece | owner | who waits on it |
|---|---|---|
| The physics import boundary: S1's boundary check extended so the simulation may import B's binding and nothing that reaches a device, the renderer or the filesystem, with a negative test per forbidden root | W, first PR | S3's world, S2's mass test |
| The world settings and the friction rule (the owner's tyre call), installed in every world darg creates | W, first PR | S3's world |
| The handbrake on S1's command | W, first PR | S4 |
| The first production Box3D world in the simulation: its lifetime, per-body poses with full rotation, and interpolation across them | S3 | S4 |
| The render contract's extension: per-part colour, mirrored transforms and blending | S2 | S3's drawing |

**S2, 4x4 assembly import** (U-5JUORIEVP4L6RN6Z)
- Keep: the pins (toolchain/vehicle-sources.json) and the verified, digest-keyed cache (D-HPCNBJNQ2VAZGZYY); the GLB subset and its refusal list; skelly's aggregation rule and the golden (fixtures/classic_4x4_golden.json, from tools/skelly-golden); the wheel radius rule; the typed vehicle reading skelly's part blocks whole, with cited stand-ins (D-IY3CWO2YAVLHSFOH); skelly's dry build (D-S67DLKNZNYBBPKGY); linear light encoded to sRGB once, with see-through parts drawn last (D-YWWE2DED6BWR7HIY); the showroom as its own entry (D-P4AFTHHRZTOZCRY4); the export's traps (L-H2CW5SSIRP6KKUPV).
- Recompute: what the game reads from the cache, the archive or an unpacked copy, by what C3's standard library offers (D-HPCNBJNQ2VAZGZYY leaves it to the line); Box3D's mass arithmetic through B, mass data set last (L-6JJLEMEGT4QHZDLX, pomar L-TZDGHK2MIBRSVCAG); the render smoke becomes a GL smoke under Mesa's software driver, reading GL_VERSION and capturing through BMP (L-TT4KOVHUOS4ALAVL); the GL framebuffer that does the single encode, recorded as the slice's own decision with evidence that the driver gives what it asks for (D-YWWE2DED6BWR7HIY; pomar D-PLQFWLXNSOCVDPO6 as input). S1's window step draws only a lit primitive and leaves this choice to S2.
- Ask: whether the showroom draws the release's showcase or exactly the simulated parts, where pomar's owner took the showcase (D-3LCEHTOYL2BQGPQV on pomar) and the Goose line drew the assembly; the owner rules it when S2 opens (D-5JO7DWGY6YPT64RZ).
- Drop: Goose's fetch-outside-the-language workaround as a constraint; Goose API names.

**S3, proving ground** (U-QF2JELBWUYJK2ZYU and its tasks: grid moire, dynamic props, ramp-toe seam)
- Keep: the course content on this branch (content/course, content/look.json) and its format, refusals and constants; the layout's calls; the free camera and scripted target as their own command boundary; the paving, seam and grid designs (D-LP6OOQFXMUU32H5P, D-PZVM2FTP3H7WUILL, D-7RFQ2PGYNX7YMBXQ, D-QA3UJYZJ32ROJGN7); dynamic props reset to their authored pose (D-YSJDWFH3TAOY6YOA); the language-free fixtures under fixtures/; the scenarios of the Goose tests (course, world, paving, target, camera, look, props) and its render checks.
- Recompute: surface friction under the owner's tyre rule (D-G56RCNKVLOCELJNC; content/course/surfaces.json already holds the factors); the physics calls through B; pomar's paved-region mesh (D-BI2B7SFTJORIACPV on pomar) is an input, not a constraint.
- Drop: Goose file names, its exception-based refactor, its harvested Goose-only learnings.

**W, wheel-joint fixture** (U-I4HYVZ3DFSQPMYEO)
- Keep almost all: what Box3D's solver says about wheel joints (axes, the spring on the reduced mass, rest point, spin clamp, motor torque, collideConnected, travel and load from transforms and manifolds); the harness; scenarios W0 to W12 with their reasons; the whole gate matrix as "What parity fixes" states it, at the game's step (D-WLIIH7NBQGAYV46D); the sphere tyre and the wheel seam (D-LSGJGT7RDXZBPSIH, D-L4XFPUD4MV7OZTA5, D-ONPBCD7BAKR2L2P6, D-DU42U7DAXOV6LMZ7); the switch rule to cast-based wheels (D-NX224MMW3L42D7YP).
- Recompute: the predictions that depend on the tyre's friction (stopping distances, lateral limits, a patch's limit), under the owner's tyre rule (D-G56RCNKVLOCELJNC), with no contact filter or pre-solve callback (D-PV3AU6XJN4FGTJT5), each beside the gate it feeds, the gate's threshold unchanged; each Goose learning on Box3D (L-7GPZS5R3EZML2HV3, L-FPJ7IBNPAAUNB2AN, L-4PMAVJAW3V3UP36J, L-ZKHGBSKAS25GP6BY) confirmed through B rather than assumed; workers compared at 1 and 4 (pomar L-P3Z7CTGBHXITJHEO).
- On the Goose line S4 moved W's scenarios onto the 4x4 and removed the box car. Here W starts from the box car again, as its only regression guard until S4 moves the scenarios onto the 4x4.
- Drop: comparisons with Goose's wrapper and its defaults.

### S4: the drivable 4x4, first owner drive (U-G5LR22KCG5ZHPFIS)
- Keep: the twelve criteria; one source per figure derived from the assembly; the automatic gearbox (D-FPHPJDPBSYO2GXX2); the chase camera's turn conventions (D-76YBHRUV3EERDRE6); typed partial overrides (D-XNEH4PPE6B2WOPZU); a reload checked whole before the running drive is let go; scripted runs (D-ZAA42NSQAI672DDV); the content already on this branch (content/tuning.json, content/vehicle_tuning.json, content/scripts); the box car's removal once W runs on the 4x4; the gate matrix, W7 at 0.35 included.
- Recompute: the step rate's measurements and its cost on this line, as evidence for the evaluation (D-WLIIH7NBQGAYV46D holds); SDL3 input (pomar L-RO45IZVQDPFNZUGU on trigger rest values).
- Ask, when S4 opens (D-5JO7DWGY6YPT64RZ): where pomar's S4 diverged from the Goose rulings, placement at the start's authored speed and what the reset key does. The two decisions do not conflict: D-D27DHMNKZT2EEBU4 gives F5 the reload and restart, and the kickoff D-73CFM6YJXEGNM6FO asks for tuning loaded on a vehicle reset. What conflicts with the kickoff's plain reading is Goose's R, which recovers without reloading. The options for the reset key:
  - Goose's: R recovers at rest under the tuning in force; F5 reloads and restarts. The kickoff's clause is revised so a recovery need not reload (pomar weighed this as its Q7(b)); D-D27DHMNKZT2EEBU4 holds.
  - pomar's: R reloads, then recovers at rest; F5 still reloads and restarts. Both decisions hold as written (pomar's owner took this as Q7(a), with its restart on another key).
  - Whichever the owner takes, S4 keeps F5's restart only as that answer leaves it.
- The owner's feel notes come back on a dert sheet that records the build and tuning identity.

### Wave C: the envelope, in three slices, after S4
- **S5a, road and surfaces** (U-YBIF2NZT4IYC7AO6): acceleration, braking and cornering at road speed; progressive lean, grip and slide; grip patches; the gearing and air drag; the off-centre drift (B-5OBP6ABKE24XUF6S); the slip-angle sweep (B-XOIRITSN4EDKGIRA); the rear brake balance (B-M2ZORRAUOBJSWMKJ). The Goose owner's direction on the differential: an open differential per axle, with a lockable mode wanted, both measured by S5a "once S5c's revision reports", so S5a's differential measurement waits on S5c's revised design and is the one ordering inside wave C.
- **S5b, rough ground and air** (U-UDMA444MQHUP43DM): slopes, bumps and kerbs, jumps and landings, tilted and three-wheel landings, rollover and recovery; the gear held in the air (B-DTCOKS3Q6YYFOX7M); J1's lip speed (B-FT6UP4XCLR5DH2AK); a wheel-joint failure reproduced in a test before any cast-based plan (D-NX224MMW3L42D7YP).
- **S5c, moving contact** (U-MECBQ66COWG2SLAR): the prop classes, a second 4x4 on scripted input through the same command boundary, car-to-car impacts gated, drivable among them in the window.
- Deferred: B-6HQ4DFTH67RYX6NT (the wheels on the axle beams) stays backlog, outside this milestone's plan, as the Goose milestone's acceptance does not ask for it; it comes in only if S5b's crossed-ground runs fail the envelope through the independent corners, as a scope change put to the owner.
- Historical inputs, not commitments: the Goose owner's first-drive notes (B-LPYD3IR6FZRSRQFG) and the tilted-landing gap (B-EA6ZAZUCLD7INNAF), read where they now live (Sources). Whether they hold for the C3 car is for the owner's C3 drive at S4; S5a and S5b take them in as that drive leaves them.
- Shared pieces: S5a owns the drivetrain and tyre tuning; S5b's gear hold lands as a change S5a's lead reviews; S5c owns the second vehicle and its reset.

### S6: sign-off and close
- Tune on the full route with both inputs until the owner signs off "weighty and forgiving".
- Then close: the C3 evaluation, drawn from the slices' learnings and set against the Goose and pomar lines', goes to the owner (project U-ICF7XXGQ3VCBUY5G); cornerstones (B-5CH27PXD6MLYRGBK) and the owner's go/no-go on the C3 line are separate decisions.

## The owner's calls
Sheet c3-m1-calls, answered 2026-12-16:
- **Tyre friction**: the tyre's own 0.775, surfaces as factors of dry asphalt (D-G56RCNKVLOCELJNC, superseding the inherited Goose rule); the Goose line gets the same as a task of its own. Shapes S3 and W.
- **Box3D contact filters and pre-solve callbacks**: unused in milestone 1 (D-PV3AU6XJN4FGTJT5); a spike across the three lines is B-M4EJRNIISOPIIFER. Shapes W's design.
- **Divergences between the lines**: no default; the owner rules each when its slice opens (D-5JO7DWGY6YPT64RZ). Shapes S2's showroom and S4's placement, reset and reload.
- **Format check**: S1 looks for a usable C3 formatter, a cursory check, forking an existing one if that is what it takes, and enforces it.

## Risks
- **The Box3D binding's ABI.** By-value structs, unions and callbacks across C3's extern are where a binding goes quietly wrong; B's layout and round-trip tests come before anything is built on it, and a failure goes to the owner with evidence.
- **A callback from Box3D's solver into C3**, if friction mixing needs one, may run on Box3D's worker threads when workers exceed 1; it must touch no C3 state that is not thread-safe, and W9's worker comparison is where it would show.
- **SDL3 version gap.** The binding declares 70 functions SDL 3.2.10 lacks, and only the link catches a call to one (L-QH7BMXYATZWWJVGM); S1's check and its link against the minimum SDL3 close it before the window grows.
- **C3 is before 1.0.** The pin holds the compiler still; a bump is a change of its own (D-73CFM6YJXEGNM6FO). Its standard library may lack what S2's reader needs (gzip, tar, hashing), which moves work into the mise task or C3 code, and is evidence either way.
- **No formatter in c3c.** A third-party one may not exist or not be stable; then S1 forks one into shape, and what that costs is evidence for the evaluation.
- **The Goose and pomar baselines are both still moving.** The C3 slices read the retired Goose units at d4e4fb3 (and delivered slices before their close), not main's head; a later Goose acceptance change is a question for this line (D-UJCKJY3HR4YHVRY7).
- **Parallel slices touching the same files.** The shared-piece tables give each piece one owner; a slice that needs another's piece rebases onto it rather than writing its own.

## Sources
Every Goose source is a commit and path in this repo, so it cannot move under a citation; units cite it as `<commit>:<path>` while they work, and durable records cite the C3 code that holds the mechanism (D-QMUDI4KZELTBSTTF). Designs of delivered slices were deleted at their close, so they are read at the parent of the closing commit; the Goose tests were removed from c3 and are read at d4e4fb3, their scenarios, bounds and reasons carried, not their code.
- **Milestone**: `git show d4e4fb3:.work/milestone/U-CYOKJ7DQOPD7RTFN-physics-and-vehicles/STATE.md` and `PLAN.md` beside it.
- **S1**: `git show 2af785a^:.work/slice/U-76UT6GGOXOEKRJB3-toolchain-loop-ci/STATE.md`; tests at d4e4fb3: src/tests/sim_tests.goose, input_tests.goose, pose_tests.goose, tuning_tests.goose; the boundary was mise-tasks/boundary. Hooks: L-377SYW5ND7IZYQXZ, L-LFM3TBTZALMDLX5Z, pomar L-PRAXW2ORLT2LCECF. CI on pomar: D-7BBKXTFJTUQJVHSQ, D-GLYVNFVVMUSZ3XRD, L-QTB4UO662RKVY4CD, L-C3CAWMSP5DYYDVDO, D-WO4W2ON33AWJCDHG, D-UNQS4ACRPKGABQ33.
- **S2**: `git show f390935^:.work/slice/U-5JUORIEVP4L6RN6Z-4x4-assembly-import/DESIGN.md` and `STATE.md`; tests at d4e4fb3: src/tests/assembly_tests.goose, glb_tests.goose, vehicle_tests.goose, showroom_tests.goose. Pomar inputs: D-6P7KGL4YAE62D7WF, D-TYZO6KTWMNTXDHV7, D-VRTCDD5O35MVZPRB, D-PQ5SAHZVM73KPKU7, L-TZDGHK2MIBRSVCAG, L-YI4F3AKFEY2U5T3F, L-DQOAUKJRYRUWI3BL, L-JFYXUXVXGNJUWVD2, D-PLQFWLXNSOCVDPO6, L-TNVEO56YZQGRJ6KT.
- **S3**: `git show 45bd338^:.work/slice/U-QF2JELBWUYJK2ZYU-proving-ground/DESIGN.md` and `STATE.md`; tasks `git show d49dd19^:.work/task/U-PTRM7W7VSKLYC2DE-grid-moire/STATE.md`, `git show 0107d0a^:.work/task/U-BFKHPEHU5OK77XSM-dynamic-props/STATE.md`, `git show 9da8a7b^:.work/task/U-ZTNSSZH4YEWQHTVN-ramp-toe-seam/STATE.md`; tests at d4e4fb3: src/tests/course_tests.goose, course_world_tests.goose, paving_tests.goose, target_tests.goose, free_camera_tests.goose, look_tests.goose, prop_tests.goose, and src/render_check.goose. Pomar inputs: D-BI2B7SFTJORIACPV, D-CISBI6PTOJZG6JC7, D-7PMXWC7SC7EMXMQR, D-TRHYXLDEAX5T7C2W, D-SJHHBJA67XCLKGHY, D-2N6KN4JFYJUXT3SA, D-DCGGXVEOKAS2L347, L-NQILHZ564BPSQZEC.
- **W**: `git show 267ec4e^:.work/slice/U-I4HYVZ3DFSQPMYEO-wheel-joint-fixture/DESIGN.md` and `STATE.md`; tests at d4e4fb3: src/tests/scenario.goose, theory.goose, motion.goose, harness.goose and the *_tests.goose beside them (wheel axis, motor, shape, steering, grip, brake, bump, landing, stability, obstacle, drive, rest, tilt). Pomar inputs on the same Box3D revision: L-IC5C5BYVPS33XTCL, L-YRNVVLHQ2WIMWLGR, L-HPUD5ELI44L7FVME, L-4SYBZW43ILVQBVHL, L-AVTHOATPZEICXE2S, L-RYTTODLW7RUPMK4I, L-F272W4QSGCMJO3ZU, D-VYULNJ4BUTLR2Q4U, D-SXW2OFVCDNC5KF5E, D-FSCPOYL6I2IUQ7HJ, D-LLHROFU57NHCBAB3, L-P3Z7CTGBHXITJHEO, L-YX6ZUXSKCVDXM2D6; pomar's tyre rule in its milestone PLAN.md, "Tyre friction rule".
- **S4**: `git show af26120^:.work/slice/U-G5LR22KCG5ZHPFIS-drivable-4x4/STATE.md` (its criteria and the owner's s4-feel rulings); pomar's S4 design and its owner questions: `git show origin/pomar:.work/slice/U-CZPIW4VEQATBJEAG-drivable-4x4/DESIGN.md`.
- **S5a, S5b, S5c**: their acceptance at d4e4fb3, `.work/slice/U-YBIF2NZT4IYC7AO6-road-and-surfaces/STATE.md`, `.work/slice/U-UDMA444MQHUP43DM-rough-ground-and-air/STATE.md`, `.work/slice/U-MECBQ66COWG2SLAR-moving-contact/STATE.md`. The first-drive notes, verbatim, with the gearing arithmetic, are in S5a's Context there (from B-LPYD3IR6FZRSRQFG); the landing gap in S5b's (from B-EA6ZAZUCLD7INNAF). The differential direction is in the project's Log, `git show d4e4fb3:.work/project/U-H2GKZYCQLINLK324-darg/STATE.md`.
- **Goose physics package**: goose_physics@805ad8698593e2f7fb05d7b3f62d8cf75b6e435f; its docs/physics.md and src/physics_core.c say how it builds Box3D and mixes friction.
- **Evaluation shape**: pomar's per-slice five-dimension learnings (L-NQILHZ564BPSQZEC, L-TNVEO56YZQGRJ6KT, L-GADUGIPWCK6PSNKO, L-KXW7PNLK3NMGFBTO, L-XQDDHPBCQB47IGTU, L-MK3XTYAHGZTC5FPV) and the owner's retrospective L-2YDXHQ7MKJVGSTXM, all on origin/pomar.
- **The SDL3/GL spike's evidence**: darg's shelf, c3-sdl3-gl-spike.

## Settled
- The box-car fixture is in, as W: diagnostic only.
- Pre-commit checks block from S1, as the pillars require.
- Assets are fetched by digest and never committed (D-JO7PNQYUUANSDMVD); the golden fixture is already committed with its generator.
- The renderer is SDL3 and OpenGL, proven by the spike (D-YD3AIBGP4RRUNQEF); no binding fix was needed.

## Verification
- Criteria 1 and 2 are shown at S6: the owner's sign-off on a dert sheet that records the build and tuning identity and the route driven, with keyboard and with gamepad; the envelope is covered slice by slice, road and grip in S5a, rough ground and air in S5b, moving contact in S5c, each with headless tests and the owner's drive notes.
- Criterion 3 is shown when S4 has moved W0 to W12 onto the 4x4 and the C3 CI job runs them: every gate passes at its threshold and the rate "What parity fixes" names, structural assertions included, and each figure that list marks measured is reported beside its gate; S5a to S5c keep it so.
