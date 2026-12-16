# Milestone 1 (physics and vehicles), C3 line: slice plan

Adapted from the Goose line's owner-approved plan (milestone U-CYOKJ7DQOPD7RTFN, retired here; `dp dig U-CYOKJ7DQOPD7RTFN`) as the pomar line adapted it (`git show origin/pomar:.work/milestone/U-OTZ33ADLNWQZB23E-physics-and-vehicles/PLAN.md`). The slices and their acceptance are the Goose line's (D-UJCKJY3HR4YHVRY7); what changes is the toolchain, the binding to Box3D and the renderer. Where to read each Goose slice's design, acceptance and tests is in the carry-over inventory (Context below); this plan names what each C3 slice keeps, recomputes, asks and drops against it.

Every slice ends with a pull request into `c3`, the C3 CI job green, an independent review (reviewer from agent-herder.local.toml), and a learning on the five dimensions (toolchain, development friction, FFI, correctness, performance) that says for each finding whether C3 or a library (Box3D, SDL3, GL, Mesa, the vendor bindings) causes it, and where the Goose or pomar figure is missing or measured differently (D-UJCKJY3HR4YHVRY7).

## Steps
- [ ] Wave 0: S1 and B side by side. B's PR merges after S1's, as it joins S1's CI job and hooks.
- [ ] Owner's calls (sheet c3-m1-calls) answered and applied before wave A's slices open.
- [ ] Wave A, after S1 and B: S2, S3 and W in parallel. What draws waits on S1's window step.
- [ ] S4, the first owner drive.
- [ ] Wave C: S5a, S5b and S5c in parallel.
- [ ] S6: sign-off and close.

## Children

### Wave 0, now

**S1, toolchain, loop, checks and CI** (U-BNLD6BFE3AYRK3OT; Goose original U-76UT6GGOXOEKRJB3, `git show 2af785a^:.work/slice/U-76UT6GGOXOEKRJB3-toolchain-loop-ci/STATE.md`)
- Keep: a fixed-step simulation behind the input-command boundary, devices becoming commands and the simulation reading no device, window or clock (D-F3G7J4PTL2L7V7IN); glTF's frame, +z forward and +y up (D-3AVGS3PLOADD4OHI); the render loop interpolating between steps through a shared transform, render and camera contract; a CPU-only test entry that opens no window and polls no input; the content loader that refuses a whole file naming the key (the pillars); blocking checks run on a copy of what is staged, then `dp check --staged`; PILLARS.md naming what enforces each pillar; the scenarios of the Goose tests (sim, input, pose, tuning): exact elapsed time over whole steps, bit-identical repeats, interpolation at 0, 0.5 and 1, the camera's easing and its turn round a reversing subject.
- Recompute: the toolchain is c3c 0.8.7 through mise with its checksum in mise.lock, and the sdl3 and opengl bindings copied from c3lang/vendor bd2c686 (D-73CFM6YJXEGNM6FO); the checks are what c3c offers (it has no source formatter, see the owner's calls), the licence lint, the pins and the boundary; the boundary check is rebuilt on C3's modules, pomar's closed allowlist (D-UNQS4ACRPKGABQ33) as an input; CI is a C3 job of its own on pull requests into `c3`, on a pinned image that carries the minimum SDL3 (pomar's D-7BBKXTFJTUQJVHSQ and D-GLYVNFVVMUSZ3XRD as inputs); the window step builds on the spike's findings (L-QH7BMXYATZWWJVGM, L-W4Z77A4SPZGU4QU3, L-TT4KOVHUOS4ALAVL).
- Folded in: B-QLGHOC5ZWSHJNP4D, the stated minimum SDL3 and a check that fails a change calling a binding function that SDL lacks, since only the link catches it.
- Drop: the Goose submodule, its compiler build and its pin-by-import check; goose_gfx and the lavapipe Vulkan path; the Goose test code itself.

**B, Box3D binding proof** (Goose had none: Goose's physics package wrapped Box3D. Pomar's U-EYDT2WWLGYPPFMZW is the precedent.)
- What: Box3D at the Goose line's revision as a pinned submodule (pomar pins f555ee4 as that revision; B confirms it against the Goose physics package's pin), built by its own CMake in single precision, static, with floating-point contraction off, from a mise file task into DARG_BUILD; C3 extern declarations for what darg calls, with a thin C adapter only where the ABI needs one; layout tests (size, alignment and field offsets of every struct that crosses, against the C compiler's own figures) and by-value round-trip tests (structs passed and returned by value); a headless world, body, wheel-joint and step test (D-X6QECLN7S6XDHDR5).
- Also: how friction is mixed at this revision. If multiply is not a shape setting, a friction callback written in C3 and called from Box3D's solver, which is the line's first C-to-C3 callback and FFI evidence of its own. Contact filters and pre-solve callbacks follow the owner's call.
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

**S2, 4x4 assembly import** (U-5JUORIEVP4L6RN6Z, `git show f390935^:.work/slice/U-5JUORIEVP4L6RN6Z-4x4-assembly-import/DESIGN.md`)
- Keep: the pins (toolchain/vehicle-sources.json) and the verified, digest-keyed cache (D-HPCNBJNQ2VAZGZYY); the GLB subset and its refusal list; skelly's aggregation rule and the golden (fixtures/classic_4x4_golden.json, from tools/skelly-golden); the wheel radius rule; the typed vehicle reading skelly's part blocks whole, with cited stand-ins (D-IY3CWO2YAVLHSFOH); skelly's dry build (D-S67DLKNZNYBBPKGY); linear light encoded to sRGB once, with see-through parts drawn last (D-YWWE2DED6BWR7HIY); the showroom (D-P4AFTHHRZTOZCRY4); the export's traps (L-H2CW5SSIRP6KKUPV).
- Recompute: what the game reads from the cache, the archive or an unpacked copy, by what C3's standard library offers (D-HPCNBJNQ2VAZGZYY leaves it to the line); Box3D's mass arithmetic through B, mass data set last (L-6JJLEMEGT4QHZDLX, L-TZDGHK2MIBRSVCAG); the render smoke becomes a GL smoke under Mesa's software driver, reading GL_VERSION and capturing through BMP (L-TT4KOVHUOS4ALAVL); the GL framebuffer that does the single encode, recorded as the slice's own decision with evidence that the driver gives what it asks for (D-YWWE2DED6BWR7HIY; pomar D-PLQFWLXNSOCVDPO6 as input). S1's window step draws only a lit primitive and leaves this choice to S2.
- Ask: whether the showroom draws the release's showcase or exactly the simulated parts, where pomar's owner took the showcase (D-3LCEHTOYL2BQGPQV on pomar) and the Goose line drew the assembly; the parity default settles it unless the owner says otherwise.
- Drop: Goose's fetch-outside-the-language workaround as a constraint; Goose API names.

**S3, proving ground** (U-QF2JELBWUYJK2ZYU, `git show 45bd338^:.work/slice/U-QF2JELBWUYJK2ZYU-proving-ground/DESIGN.md`, and its tasks: grid moire, dynamic props, ramp-toe seam)
- Keep: the course content on this branch (content/course, content/look.json) and its format, refusals and constants; the layout's calls; the free camera and scripted target as their own command boundary; the paving, seam and grid designs (D-LP6OOQFXMUU32H5P, D-PZVM2FTP3H7WUILL, D-7RFQ2PGYNX7YMBXQ, D-QA3UJYZJ32ROJGN7); dynamic props reset to their authored pose (D-YSJDWFH3TAOY6YOA); the language-free test fixtures under fixtures/; the scenarios of the Goose tests (course, world, paving, target, camera, look, props) and its render checks.
- Recompute: surface friction under the owner's tyre rule; the physics calls through B; pomar's paved-region mesh (D-BI2B7SFTJORIACPV on pomar) is an input, not a constraint.
- Drop: Goose file names, its exception-based refactor, its harvested Goose-only learnings.

**W, wheel-joint fixture** (U-I4HYVZ3DFSQPMYEO, `git show 267ec4e^:.work/slice/U-I4HYVZ3DFSQPMYEO-wheel-joint-fixture/DESIGN.md`)
- Keep almost all: what Box3D's solver says about wheel joints (axes, the spring on the reduced mass, rest point, spin clamp, motor torque, collideConnected, travel and load from transforms and manifolds); the harness; scenarios W0 to W12 with their bounds and reasons, and the gate matrix by rate (D-2DG5BJ2GEKOAFV5T) at the game's step (D-WLIIH7NBQGAYV46D); the sphere tyre and the wheel seam (D-LSGJGT7RDXZBPSIH, D-L4XFPUD4MV7OZTA5, D-ONPBCD7BAKR2L2P6, D-DU42U7DAXOV6LMZ7); the switch rule to cast-based wheels (D-NX224MMW3L42D7YP).
- Recompute: every figure that depends on the tyre's friction, under the owner's tyre rule; each Goose learning on Box3D (L-7GPZS5R3EZML2HV3, L-FPJ7IBNPAAUNB2AN, L-4PMAVJAW3V3UP36J, L-ZKHGBSKAS25GP6BY) confirmed through B rather than assumed; workers compared at 1 and 4 (pomar L-P3Z7CTGBHXITJHEO).
- On the Goose line S4 moved W's scenarios onto the 4x4 and removed the box car. Here W starts from the box car again, as its only regression guard until S4 moves the scenarios onto the 4x4.
- Drop: comparisons with Goose's wrapper and its defaults.

### S4: the drivable 4x4, first owner drive (U-G5LR22KCG5ZHPFIS, `git show af26120^:.work/slice/U-G5LR22KCG5ZHPFIS-drivable-4x4/STATE.md`)
- Keep: the twelve criteria; one source per figure derived from the assembly; the automatic gearbox (D-FPHPJDPBSYO2GXX2); the chase camera's turn conventions (D-76YBHRUV3EERDRE6); typed partial overrides (D-XNEH4PPE6B2WOPZU); F5's restart (D-D27DHMNKZT2EEBU4); scripted runs (D-ZAA42NSQAI672DDV); the content already on this branch (content/tuning.json, content/vehicle_tuning.json, content/scripts); the box car's removal once W runs on the 4x4.
- Recompute: the step rate's measurements and its cost on this line, as evidence for the evaluation (D-WLIIH7NBQGAYV46D holds); SDL3 input (pomar L-RO45IZVQDPFNZUGU on trigger rest values).
- Ask: where pomar's S4 diverged from the Goose rulings (placement at the start's authored speed, the reload's meaning, W7's patch), the parity default answers unless the owner says otherwise.
- The owner's feel notes come back on a dert sheet that records the build and tuning identity.

### Wave C: the envelope, in three slices, after S4
- **S5a, road and surfaces** (U-YBIF2NZT4IYC7AO6, its acceptance at d4e4fb3): acceleration, braking and cornering at road speed; progressive lean, grip and slide; grip patches; the gearing and air drag; the off-centre drift (B-5OBP6ABKE24XUF6S) with the owner's direction on the differential (an open differential per axle, a lockable mode wanted; d4e4fb3's project Log); the slip-angle sweep (B-XOIRITSN4EDKGIRA); the rear brake balance (B-M2ZORRAUOBJSWMKJ). The Goose first-drive notes are inputs as the owner rules.
- **S5b, rough ground and air** (U-UDMA444MQHUP43DM): slopes, bumps and kerbs, jumps and landings, tilted and three-wheel landings, rollover and recovery; the gear held in the air (B-DTCOKS3Q6YYFOX7M); J1's lip speed (B-FT6UP4XCLR5DH2AK); a wheel-joint failure reproduced in a test before any cast-based plan (D-NX224MMW3L42D7YP).
- **S5c, moving contact** (U-MECBQ66COWG2SLAR): the prop classes, a second 4x4 on scripted input through the same command boundary, car-to-car impacts gated, drivable among them in the window.
- Shared pieces: S5a owns the drivetrain and tyre tuning; S5b's gear hold lands as a change S5a's lead reviews; S5c owns the second vehicle and its reset.

### S6: sign-off and close
- Tune on the full route with both inputs until the owner signs off "weighty and forgiving".
- Then close: the C3 evaluation, drawn from the slices' learnings and set against the Goose and pomar lines', goes to the owner (project U-ICF7XXGQ3VCBUY5G); cornerstones (B-5CH27PXD6MLYRGBK) and the owner's go/no-go on the C3 line are separate decisions.

## Open to the owner
Sheet c3-m1-calls on darg's shelf; the lead records each answer as a decision and moves this section into the slices it shapes.
- **Tyre friction**: this branch inherits D-D6H3QNYNRVQ63EBN (tyre 0.78, multiply, surfaces as authored); pomar's owner took the tyre's own 0.775 with surfaces as factors against dry asphalt. Holds S3 and W.
- **Box3D contact filters and pre-solve callbacks**: C3 can reach them, Goose cannot; pomar leaves them unused for parity apart from a friction callback; D-NX224MMW3L42D7YP leaves the policy to the owner. Holds B's scope beyond the proof and W.
- **Parity default** where the Goose and pomar lines ruled differently. Shapes S2's showroom, S4's placement and reload, and every later design.
- **No formatter**: c3c 0.8.7 has no source formatter, so the format half of the static-analysis pillar has nothing to run. S1 proceeds with the checks c3c has.
- **The owner's feel notes** (B-LPYD3IR6FZRSRQFG, B-EA6ZAZUCLD7INNAF), now only in the retired S5a and S5b at d4e4fb3: re-record them as backlog or not.
- **Refs into the Goose code**: whether a host mapping lets C3 records cite the Goose source they port.

## Risks
- **The Box3D binding's ABI.** By-value structs, unions and callbacks across C3's extern are where a binding goes quietly wrong; B's layout and round-trip tests come before anything is built on it, and a failure goes to the owner with evidence.
- **A callback from Box3D's solver into C3** (the friction callback) runs on Box3D's worker threads when workers exceed 1; it must touch no C3 state that is not thread-safe, and W9's worker comparison is where it would show.
- **SDL3 version gap.** The binding declares 70 functions SDL 3.2.10 lacks, and only the link catches a call to one (L-QH7BMXYATZWWJVGM); S1's check closes it before the window grows.
- **C3 is before 1.0.** The pin holds the compiler still; a bump is a change of its own (D-73CFM6YJXEGNM6FO). Its standard library may lack what S2's reader needs (gzip, tar, hashing), which moves work into the mise task or C3 code, and is evidence either way.
- **No formatter** weakens a pillar until the owner rules.
- **The Goose and pomar baselines are both still moving.** The C3 slices read the retired Goose units at d4e4fb3 (and delivered slices before their close), not main's head; a later Goose acceptance change is a question for this line (D-UJCKJY3HR4YHVRY7).
- **Parallel slices touching the same files.** The shared-piece tables give each piece one owner; a slice that needs another's piece rebases onto it rather than writing its own.

## Context
- The carry-over inventory, where to read each Goose slice and the pomar inputs: `gpc21:/scratch/agent1/darg/c3-carry-over/inventory.md`, scratch that goes when the carry-over is done; every source it names is a commit and path in this repo, which is what lasts.
- The SDL3/GL spike's evidence: darg's shelf, c3-sdl3-gl-spike.

## Settled
- The box-car fixture is in, as W: diagnostic only.
- Pre-commit checks block from S1, as the pillars require.
- Assets are fetched by digest and never committed (D-JO7PNQYUUANSDMVD); the golden fixture is already committed with its generator.
- The renderer is SDL3 and OpenGL, proven by the spike (D-YD3AIBGP4RRUNQEF); no binding fix was needed.

## Verification
- Criteria 1 and 2 are shown at S6: the owner's sign-off on a dert sheet that records the build and tuning identity and the route driven, with keyboard and with gamepad; the envelope is covered slice by slice, road and grip in S5a, rough ground and air in S5b, moving contact in S5c, each with headless tests and the owner's drive notes.
- Criterion 3 is shown when S4 has moved W0 to W12 onto the 4x4 and the C3 CI job passes them at their rates; S5a to S5c keep them passing.
