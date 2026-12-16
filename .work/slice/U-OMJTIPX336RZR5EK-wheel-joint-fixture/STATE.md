---
phase: finalize
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - 'W''s first pull request lands alone and first: S1''s import check extended so the sim may import B''s binding and the world settings and nothing reaching a device, the renderer or the filesystem, with negative tests for each forbidden root reached directly and transitively; the world settings module with the friction callback; and S1''s command extended with a handbrake (clamp, equality and IDLE tests), keeping S1''s positive-right steering and converting it at the joint'
  - A headless pomar test drives a box car with skelly's dry 4x4 figures, at 9.81 m/s2 and skelly's 0.5 rad lock, on four Box3D wheel joints behind a wheel seam (build, apply, read), through scenarios W0 to W12 (joint frames, rest, drive, braking, steering, suspension travel, a grip change, a landing from a drop, stability across steps, wheel shape, thin obstacles, a tilt table), each with a pass bound computed from the car's spec and its reason
  - The world uses the milestone's tyre friction rule (milestone PLAN.md) through one friction callback written in pomar, and W3.4 and W7 show a patch's effective grip within their bounds, measured only while every wheel touches the patch alone, or stand as the evidence against the rule
  - A many-contact fixture shows the callback running on more than one of Box3D's worker threads with results identical to one worker, and the callback's generated C calls nothing; otherwise darg runs one worker and the finding is recorded
  - The filter between a wheel and its own chassis is shown on a fixture of its own with a measured overlap, so it survives deleting the box car
  - The findings (what works, what misbehaves, which joint and solver settings matter) are recorded as learnings, each set against the Goose line's run at the same Box3D revision, and any failure that argues for cast-based wheels is stated with its test
  - 'The box car''s spec is one removable file: the seam and the scenarios take a vehicle spec as data, so S4 reruns them on the 4x4''s spec and deletes the box car without touching them'
  - The pull request into pomar is merged after an astra review, and a learning records the slice's evidence on toolchain, development friction, FFI, correctness and performance, separating pomar from Box3D
---

# slice/wheel-joint-fixture

## Purpose
Find out early whether Box3D wheel joints, called from pomar, give a car that grips, steers, brakes, rides its suspension and lands without blowing up, before the 4x4 depends on them (D-RVOUF5ERZNJVVNK6), and compare what pomar's run measures with the Goose line's run on the same Box3D.

## Scope
In: the first pull request, which S2, S3 and S4 build on: the physics import boundary, the shared world settings with the friction callback, and the handbrake on S1's command; the box car spec as one removable file; the wheel seam (build, apply, read); the binding calls these need, added to B's module with layout tests; the harness; scenarios W0 to W12 with computed bounds; the findings as learnings set against the Goose run.
Order: the first PR (merged), then the wheel-seam binding calls (child task), then W0 and W1 to W12, which wait on the owner's calls on the sheet `drive-calls/pomar-m1-wave-a.ask.json` (the parity run and the restated bounds).
Out: the 4x4's real driveline, torque curve and tyre curve (S4); drawing (W is headless); the course (S3); the cast-based wheel itself (only the evidence for it).

## Context & constraints
- Adapted from the Goose line's W (U-I4HYVZ3DFSQPMYEO, retired here; `dp dig U-I4HYVZ3DFSQPMYEO`) and the lead's calls on it; the Goose line's run of it on the same Box3D (branch `slice/wheel-joint-fixture`, 738cfd9) is comparison evidence, its solver findings adopted up front (DESIGN.md).
- Grip: the milestone's tyre friction rule (PLAN.md "Tyre friction rule").
- Binding: D-RVOUF5ERZNJVVNK6 (wheel joints first, switch only on a failed test), D-VI6GHHVTED4CSCEW (skelly is the source of driving values), D-F3G7J4PTL2L7V7IN (command boundary, determinism), D-75UCGDI4NJ6HMGKU (FFI evidence, adapters only where forced).
- Needs S1 (U-AX4RWFYEIX2RPTSY: test runner, tuning content, command struct, import check) and B (U-EYDT2WWLGYPPFMZW: the binding, extended here); headless only.

## Next

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- First PR, headless on this host: tools/check, tools/pomar test src (111, debug and --release), physics/box3d.sh test (10), tools/test-check-imports (new fixtures: accepted binding, direct reach with the binding present, transitive reach through the binding's imports/externs/libraries/foreign source, a symlinked binding), tools/test-hooks all pass. The product friction callback, a pomar fn set on b3WorldDef, slows a 0.4 box on 1.0 ground and a 0.5 on 0.5 as the product predicts (0.4 and 0.25 against 0.63 and 0.5 for the mean), within 0.1 m/s over 0.5 s; shipped tyre 0.75/0.80 and surface factors are content, and no test asserts the dry figure
- astra's six findings verified against pomar's load.c (project-relative paths opened as written; imported modules' _test files loaded in test builds) and Box3D (body.c wakes on nonzero velocity; B3_MAX_WORKERS 32) and fixed in the same PR
- tools/check-imports backstop: the sim's main and test programs built by pomar from the admitted files pass the lists; backstop-divergent shows a getpid pomar declares that the blinded lexical check missed is refused
- Scope of tools/check-imports (also in its header): a guard against accidental reach and toolchain drift, not against deliberately obfuscated source; lexical check first, pomar-output backstop the authority, native Linux debug and release only. The backstop builds in a fresh folder with a std of the listed modules and an empty vendor, POMAR_KEEP_ALL=1, requires exit 0 and every shard, runs no test; fixtures: an uncalled public wrapper of getpid (backstop-divergent), an unreviewed declarations-only module (backstop-unreviewed), both through tools/fixtures/blind-check-imports.py, a test-only driver the real check never reads
- W0-W4 merged as 3ed7de0: box car passes W0 to W4; Goose spec recorded; load estimate 26% off momentum (W5 dynamic loads wait on B-QOJYAXTBI3VQBXD5)
- Capsule against sphere merged as 627f52d: the capsule adds sideways force and kerb yaw; the sphere stays (D-LLHROFU57NHCBAB3)
- Per-wheel measure landed (U-N7WHNCFXKGNJGY76, #32; D-VYULNJ4BUTLR2Q4U): W5 can assert the whole-car resultant from momentum (`car::resultant`, load along the road's normal and friction in its tangent plane) and, at one sub-step only, the contact reference (`scenario_fixture::reference_load`); per-wheel suspension estimates are directional on a rolling car and per-wheel friction is unavailable
- Verdict, criterion 1 (first PR): met; import boundary with fixtures, world settings with the friction callback, handbrake with clamp, equality and IDLE tests, steering kept positive-right (first-PR line above; D-SZCMDY3TVLSO7VHX)
- Verdict, criterion 2 (W0 to W12 headless): met with known failures; every scenario has a test (src/sim/wheel_*_test.pmr, wheel_overlap_test.pmr for W6.0), landed as 3ed7de0 (W0-W4), #36 (W5-W7), #33 (W8-W12); pinned failures W5.3 reach 0.61 (B-QLEIBHNCT5GDXGXW), W7 mean 0.78 (B-2JWDYYZF2FYR6WIU), W9 at 1/15 s and one sub-step 0.135 m (B-MQZM3AZ76IWF3Y2H), W11 step with continuous collision (B-ZSNZBLLVKFOF54B7); the cast-based-wheel question is B-L3HK454RCCO2OZDB, the owner's
- Verdict, criterion 3 (friction rule): partly met; the callback is one pomar fn (src/sim/physics_world.pmr#mix_friction) and W3.4 stands within its bounds (L-HALIMNB2CP3BVIIF, L-CVLJAZV4DUQRVOVS); W7's on-window mean is 0.78 of the limit against 0.8, a known failure (L-RGJ7VACAYVPQBW65, B-2JWDYYZF2FYR6WIU), so W7 does not yet show the rule within its bound and does not stand as evidence against it either; the owner's call is B-L3HK454RCCO2OZDB
- Verdict, criterion 4 (threads): not met for the shipped callback; four workers ran a 400-box, 2400-contact pile bit-identical to one with a test-only C probe of a copy of the rule, and the shipped callback's emitted C calls nothing (L-P3Z7CTGBHXITJHEO, physics/worker_callback_test.pmr); the shipped callback on several threads is B-UBFDDGFT2CRZ42RS, and darg ships one worker (content/world_settings.json)
- Verdict, criterion 5 (filter): met; src/sim/overlap_fixture.pmr and wheel_overlap_test.pmr (W6.0) run a sphere and a box with no car, with collide_connected false against a true control, and measure the overlap
- Verdict, criterion 6 (findings as learnings): met for what works and what misbehaves, against the Goose run where it was compared (L-IC5C5BYVPS33XTCL, L-HPUD5ELI44L7FVME, L-YRNVVLHQ2WIMWLGR, L-YG7XVFU5AX3QKQYT, L-RGJ7VACAYVPQBW65, L-EXZBBRIBBKAELEOF, L-3RRV7OLTU6OIWGXX); the parity run (src/sim/goose_parity_test.pmr) prints figures beside the Goose run's; no failure is stated to argue for cast-based wheels, B-L3HK454RCCO2OZDB carries the question
- Verdict, criterion 7 (removable box car): met; src/sim/box_car_fixture.pmr's header states it, and goose_car_fixture and the scenarios take a spec as data; deleting it was not run here, S4's rerun is the proof
- Verdict, criterion 8: met; the first PR, #36 and #33 merged after astra reviews (Log), and L-3RRV7OLTU6OIWGXX records the five dimensions

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision (already D-LLHROFU57NHCBAB3): (with the owner) the road wheel's contact shape: on the wheel-contact rig (U-XFJAABKFC6CK4LMK, #24, physics/wheel_contact_test.pmr) a sphere or capsule swings the chassis at most 0.25 mm with every step loaded at 60, 120 and 240 Hz up to 30 m/s; the 32-side hull swings it 35 mm at 30 m/s and 60 Hz (22 mm with the start and ground moved: hull figures are samples, L-WFOG3RBA623MJPET) and has steps with no loaded contact at 120 and 240 Hz; driven by the spin motor, sphere and capsule stay at 0.11 mm or less (#25); W10 already takes the sphere; capsule against sphere is B-JETGA72UN3PLAQKL
- [x] decision (no record: S4's step-rate task U-CZPIW4VEQATBJEAG asks it, PLAN.md "step-rate", DESIGN §1, provisional 240 Hz in 8 sub-steps): (with the owner) the step rate: with a round wheel nothing on that rig asks for more than 60 Hz, held or driven (#25), though a driven chassis runs up to 8 % short of its spin's speed, most at 60 Hz (L-DSLMLRZCCNFZGPGM)
- [x] decision (D-SZCMDY3TVLSO7VHX): the sim reaches Box3D only through physics/box3d, by one relative path listed with its libraries and every Box3D function in toolchain/sim-physics.txt; refines D-UNQS4ACRPKGABQ33
- [x] decision (D-77ZYY7K3P3I5ZF57): world settings and materials are content documents of their own (content/world_settings.json, content/materials.json), not a tuning section; the friction rule is code, the figures are data
- [x] learning (L-MCLN7AMB3PZQVLKS): toolchain (pomar): a relative import may leave the project folder (../../physics/box3d works), so a module outside src can be reached; pomar fmt and check of src do not format or check it, so physics/ is its own project too
- [x] learning (already L-7PLFZZXXJPJN5KR3; the rest in L-3RRV7OLTU6OIWGXX): toolchain (pomar): the friction callback is a plain pomar fn assigned to a ?*#unsafe fn field with no cast; a test file shares its module's names but needs its own imports; #alloc and #unsafe must mark every call that reaches them, tests included
- [x] learning (folded into L-3RRV7OLTU6OIWGXX): friction (pomar): the checker's rules (no bare bool arguments, constructors named Type.fn, let mut never changed, a block's return leaves the function) cost edits but caught slips before a run; f-string-free enum matches replace if-chains
- [x] learning (folded into L-3RRV7OLTU6OIWGXX): FFI (pomar): no new layout was needed for four extra calls; ids, vectors and a function pointer field crossed as declared
- [x] learning (folded into L-3RRV7OLTU6OIWGXX): correctness (pomar): the product callback measured on Box3D at f555ee42 matches the prediction within 0.1 m/s in 0.5 s; bit-for-bit repeatable with three workers on a two-contact scene (not W9's many-contact proof)
- [x] learning (folded into L-3RRV7OLTU6OIWGXX): performance (pomar): not measured by this PR; the callback is one multiply, and its thread safety on several workers is W9's
- [x] learning (L-Z2GLHLWE6XCE6QHU): Box3D: friction mixing is a world callback set at creation; b3World_Get* exist for gravity, workers and maximum speed but not for contact tuning, so the contact settings are not read back by a test
- [x] backlog (dropped, no record: S4's input task bound the handbrake, PR #39): the handbrake has no device binding yet (S4); to_command always sends 0
- [x] backlog (already B-UBFDDGFT2CRZ42RS and L-P3Z7CTGBHXITJHEO): whether darg runs more than one worker is W9's call; the shipped world settings say 1
- [x] learning (L-5D546PRGJBXRA7CM): a hand-copied lexer drifts from the compiler's (six review rounds each found one: a raw string's first newline, a bare CR, a malformed \x escape, comments inside directives); a check that must agree with the compiler should take the compiler's own account (emitted C and its #line files) as a backstop, not copy more of its lexer
- [x] decision (D-SZCMDY3TVLSO7VHX, with the reach item above): refine D-UNQS4ACRPKGABQ33: tools/check-imports guards against accidental reach and against pomar bumps, not against source deliberately obfuscated to fool it (bare CRs in comments, malformed escapes, triple-quoted newlines); the lexical check is the fast first line that names file and line, the pomar-output backstop (the admitted files built alone by pomar into C, none pruned, held to the lists) is the authority, and code review is the defence against adversarial source

## Log
- 2026-12-16 initialized
- 2026-12-16 criteria and DESIGN.md carried from the Goose line's W (U-I4HYVZ3DFSQPMYEO), recomputed for skelly's dry 4x4, 9.81 m/s2, a 0.5 rad lock and the milestone's friction rule, with the Goose run's solver findings adopted and its disproved bounds restated
- 2026-12-16 design review (astra): first PR owns the import boundary and the handbrake; S1's steering sign kept; W6.0 filter fixture; W9 many-contact thread fixture; W3.4, W5.3 and W7 measured in isolation; W12 bisected; figures corrected
- 2026-12-16 phase initialize → execute
- 2026-12-16 handbrake on S1's command: clamp, equality, IDLE, tests; steering stays positive-right
- 2026-12-16 world settings and materials (tyre, surface factors) as content documents with loaders, bool and table reads added to the reader; the world settings are their own document, not a tuning section, so the stand-in's removal leaves them alone
- 2026-12-16 import boundary: the sim may import physics/box3d by the relative path, listed in toolchain/sim-physics.txt with its libraries and every Box3D function it declares; fixtures refuse direct and transitive reach
- 2026-12-16 rebased onto pomar after B merged (c916c67); the first PR's diff is W's alone
- 2026-12-16 CI builds Box3D before the headless tests, since the sim's tests now link it
- 2026-12-16 astra's review of the first PR: physics import spelled importer-relative only (symlink fixture), test siblings of the binding refused and the layout proof moved to physics/binding_test.pmr, body_set_linear_velocity marked #alloc, workers capped at B3_MAX_WORKERS 32, dry factor no longer asserted, committed .pyc removed
- 2026-12-16 astra's re-review: the normal-form rule now holds for every project import of the protected trees, not only the binding; fixture src/link/../sim/reach
- 2026-12-16 astra's re-review 2: symlinks refused anywhere in src/ and in physics/ outside the Box3D submodule, and every importer's project imports held to their normal form (pomar caches by normalized key but opens as written); fixture src/first.pmr loads the decoy before the canonical import
- 2026-12-16 astra's re-review 3: every project import from any importer must stay inside src/ (the listed physics binding apart, by its canonical spelling from a sim file); library paths carry no . or .. component; fixture src/alias.pmr through a symlink outside the walks
- 2026-12-16 astra's re-review 4: an import path is read only as a plain one-line literal of [A-Za-z0-9_./-]; triple-quoted, escaped, interpolated and spaced spellings are unreadable and refused (pomar's lexer drops a raw string's opening newline)
- 2026-12-16 astra's re-review 5: sources are read with newline="" so a bare CR is not a line end (pomar ends // at LF only), fixture src/sim/bare_cr.pmr; a #library platform override is refused (parse.c accepts linux/android/macos/windows/only on #library, #framework and #c_source; the last two are refused outright)
- 2026-12-16 astra's re-review 6: a // comment before an override's comma and a malformed \x escape closed in the checker's lexer (override read from the stream, \x without two hex digits refused); and a backstop: tools/check-imports gives the admitted files to pomar, builds the sim's main and test programs with --emit-c into DARG_BUILD (the binding's library stood in by stubs), and holds the C to the lists: every #line file admitted, every foreign extern named by a list (sim-std.txt gains 'emitted' lines for what tinygen emits and no std module declares). Fixtures backstop-accepted and backstop-divergent (the lexical reading blinded by CHECK_IMPORTS_WEAKEN).
- 2026-12-16 merged origin/pomar (S2's first PR); the backstop's first catch was a new emitted runtime function, rt_str_eq (string equality, read in rt.c), now on the list; reader's NotABool and flag came from both sides and are one
- 2026-12-16 astra's re-review 7: the weakening env seam removed from the check (a separate fixture driver patches it); the backstop builds unpruned (POMAR_KEEP_ALL), in a fresh folder, with only the listed std, fail-closed on any non-zero exit or missing shard, debug and release, no test run; rt_test_want admitted to the tests' build only (harness line); libm and formatter symbols the unpruned C declares are on the list
- 2026-12-16 merged origin/pomar again (S3's content/course folder module): the backstop's main imports a folder module by its folder, and the map runtime and atan2 the unpruned C declares are read and listed
- 2026-12-16 re-review 8 nits: rt_test_want is not emitted by a zero-match test build (checked: the backstop passes without it), so its harness exception is gone; shard check described precisely; doubled Harvest checkboxes fixed
- 2026-12-16 owner (drive-calls/pomar-m1-wave-a): dry grip 0.775, the parity run on the Goose spec as recorded data, the restated bounds adopted. Child task U-ZEXI7LCBSVDTVAOX (W0 to W4)
- 2026-12-16 W5 to W7 landed on the box car (task U-LXENMVKB3UVHYFT4, PR 36) with the Goose spec recorded; known failures: W5.3's reach over the first 1.5 s (B-QLEIBHNCT5GDXGXW) and W7's on-window mean (B-2JWDYYZF2FYR6WIU); whether the tyres need a cornering model is B-L3HK454RCCO2OZDB
- 2026-12-16 W8 to W12 landed on the box car (task U-SPLOPOQDQ2RXFC6P, PR 33) with the Goose spec recorded; known failures: W9 at 1/15 s and one sub-step (B-MQZM3AZ76IWF3Y2H), the W11 step with continuous collision (B-ZSNZBLLVKFOF54B7), and the shipped friction callback's threads not shown (B-UBFDDGFT2CRZ42RS)
- 2026-12-16 phase execute → finalize
