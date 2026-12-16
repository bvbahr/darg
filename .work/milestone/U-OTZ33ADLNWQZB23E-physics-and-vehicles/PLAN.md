# Milestone 1 (physics and vehicles), pomar line: slice plan

Adapted from the Goose line's owner-approved plan (milestone U-CYOKJ7DQOPD7RTFN, retired here; read it with `dp dig U-CYOKJ7DQOPD7RTFN`). The slices and their acceptance are the Goose line's (D-ZGDPJIVDXUXGOJBF); what changes is the toolchain, the binding to Box3D and the renderer.

Order: S1, B and the renderer spike side by side; then wave A (S2, S3 and W in parallel); then S4; then S5a, S5b and S5c; then S6.

Every slice ends with a pull request into `pomar`, the pomar CI job green, an astra review, and a learning that records the slice's evidence on toolchain, development friction, FFI, correctness and performance, saying for each finding whether pomar or a library (Box3D, SDL3, GL, Mesa) causes it (D-ZGDPJIVDXUXGOJBF).

## Steps
- [ ] Step 0: S1 (U-AX4RWFYEIX2RPTSY), B (U-EYDT2WWLGYPPFMZW) and the spike (task U-N7KCLZ2K4L2NWWTC) run side by side. B's PR merges after S1's, because it joins S1's CI job.
- [ ] Wave A, after S1 and B: S2, S3 and W. What draws waits on S1's window.
- [ ] S4, then S5a, S5b and S5c, then S6.

## Children

### Step 0, now

**S1, toolchain, loop, checks and CI** (U-AX4RWFYEIX2RPTSY)
- Pin pomar v0.1.0 (tag, commit, release tarball digest) and fetch it into a cache outside the repo, locally under /scratch and on the runner.
- A fixed-step sim with a stand-in primitive, moved by its own integration (Box3D arrives with B), behind an input-command boundary: devices become commands, and the sim never reads a device.
- A CPU-only test entry (`pomar test`) that never opens a window or polls input, and runs with no display and no GPU.
- Blocking checks (`pomar check --deny-warnings`, `pomar fmt --check`, reuse lint, dp check) in pre-commit and pre-push hooks, and all but dp check in a pomar CI job of its own on every pull request into `pomar`. PILLARS.md links each pillar to what enforces it.
- The window part (render loop interpolating between steps, the shared transform, render and camera contract, keyboard and gamepad) is the slice's last step, on SDL3 3.2.10 or later and GL 3.3 core as the spike proved them; CI builds the graphical program, since only the link catches a binding function the installed SDL3 lacks.

**B, Box3D binding proof** (U-EYDT2WWLGYPPFMZW)
- Box3D at the Goose line's revision, built for darg from a clean checkout and called through pomar's extern, with a thin C adapter only where the ABI needs one.
- A small headless world, body, wheel-joint and step test proves it before anything is built on it.

**Renderer spike** (task U-N7KCLZ2K4L2NWWTC, opened by the lead)
- SDL3 and GL drawing a lit, depth-tested 3D box on this host, with evidence. Its code is not kept. It passed on branch spike/sdl3-gl (Debian's SDL3 3.2.10, Mesa llvmpipe under Xvfb); its finalize and the owner's run on a real display are the task's own. Its open choice, whether vendor/sdl3 (generated from SDL 3.4.2, 29 functions missing in 3.2.10) is regenerated or SDL3 3.4 required, is settled before the renderer calls anything past 3.2.

Why B is a slice of its own and the spike is not part of S1: the three share nothing but the toolchain pin. B carries the milestone's main FFI risk and an owner question if it fails, and W, S3 and S4 rest on it; inside S1 it would hold up the checks and CI everything else needs. The spike is diagnostic and throwaway, so it is a task; only S1's window step depends on it, so S1 starts now and takes the window last.

### Wave A, after S1 and B
Opened in initialize with their designs: S2 is U-GO4FAHXPAJENBQ6G, S3 is U-4I7722ARMW3ULA7G, W is U-OMJTIPX336RZR5EK. The three run in parallel; what they share has one owner each, so no two slices write it and none waits on a guess:

| shared piece | owner | who waits on it |
|---|---|---|
| The physics import boundary: S1's import check extended so the sim may import B's binding and nothing that reaches a device, the renderer or the filesystem, with negative tests for each forbidden root, direct and transitive | W, first PR | S3's build stage, S2's mass test |
| The world settings module and the friction callback (the rule below), installed by every world darg creates | W, first PR | S3's build stage |
| The handbrake on S1's command (field, clamp, equality and `IDLE` tests); S1's steering sign is kept (positive steers right) and converted to Box3D's angle at the joint | W, first PR | S4 |
| The first production Box3D world in the sim: its lifetime (create, step, destroy, `world_is_valid`), per-body poses with full rotation replacing S1's yaw-only stand-in, and interpolation across them | S3 | S4; W's harness builds its own worlds through W's settings and does not use the sim's |
| The render contract's extension: per-part colour, mirrored transforms (negative determinant, winding flipped) and blending | S2 | S3's drawing |

Why these owners: W's first PR is the first that imports B from the sim, so it is where the boundary is first crossed; S3 is the first slice whose bodies the sim runs and the window draws; S2 is the first drawer of a multi-coloured, mirrored, blended mesh, and S3's course needs only colour from it. S2's mass test uses no world settings because it never steps a world: it creates a body, adds shapes and reads mass data.

Content readers take bytes, or a source interface for a document that names others; nothing under `src/content/` touches the filesystem. The cache and course files are read by a loader outside content and handed in, as S1's `Reader.open` already takes text.

- **S2, 4x4 assembly import** (U-GO4FAHXPAJENBQ6G): pin the release's manifest and pack archive and skelly's vehicle content by digest, and fetch them into a cache, never into the repo. Load the vehicle from its placements through a GLB reader limited to the exporter's subset, with malformed-input tests. Assemble mass, centre and inertia by skelly's rule against a golden from skelly's own code. Derive wheel radius; read the driving values into a typed vehicle. Then draw the assembled 4x4 in an orbit view, with a software-GL render smoke test in CI. Owns the render contract's extension (colour, mirroring, blending). Needs S1 (and S1's window for the drawing).
- **S3, proving ground** (U-4I7722ARMW3ULA7G): course content in JSON, collidable and drawn, with a free camera and a scripted target. Run-up and braking space, slopes, bumps, kerbs, edges, grip patches and repeatable start points. Owns the sim's first Box3D world, its lifetime and per-body poses. Needs S1, B, W's first PR (boundary, settings, friction) for the build stage, S2's render extension for colour, and S1's window for the drawing.
- **W, wheel-joint fixture** (U-OMJTIPX336RZR5EK): a bounded box car on Box3D wheel joints, exercising joint frames, steering, braking, suspension travel, grip changes and a landing. The tests and findings are kept; the box car is not. Its first PR lands the import boundary, the world settings, the friction callback and the handbrake. Needs S1 and B, headless only.

### S4: the drivable 4x4, first owner drive
- The assembled body from S2, with road wheels mapped by site in typed content (spare excluded) on wheel joints, plus a basic drivetrain.
- Input with gamepad deadzones and disconnect handling, keyboard steering assistance, and default bindings.
- Reset to a safe spawn that clears velocities and interpolation history. A toggleable overlay: speed, commands, wheel contact and travel, and active tuning.
- Tuning JSON with typed partial overrides, a reload key and explicit reload errors (D-DZYKDUKDU4SMWJHG). A chase camera.
- A documented Linux build-and-run. The owner's feel notes come back on a dert sheet that records the build and tuning identity.

### S5: the envelope, in three slices
- **S5a, road and surfaces:** acceleration, braking and cornering at road speed; progressive lean, grip and slide; grip patches.
- **S5b, rough ground and air:** slopes, bumps and kerbs, jumps and landings, rollover and recovery.
- **S5c, moving contact:** loose dynamic props, and a second 4x4 on scripted input to hit and be hit by.
- A wheel-joint failure is reproduced in a test before a superseding decision plans cast-based wheels (D-RVOUF5ERZNJVVNK6).

### S6: sign-off and close
- Tune on the full route, with both inputs, until the owner signs off "weighty and forgiving".
- Then close: the pomar evaluation, drawn from the slices' learnings and set against the Goose line's, goes to the owner (project U-FICPOEGLQKZ4SZ6R); cornerstones (B-5CH27PXD6MLYRGBK) and the owner's go/no-go on the pomar line are recorded as separate decisions, as the Goose plan had them for Goose.

## Carried from the retired Goose units
Read each with `dp dig <id>`: the retired snapshot is the authority, not main, which keeps moving on the Goose line. Take the transferable part when the slice opens, adapted into its DESIGN.md; do not copy it wholesale. S2, S3 and W are open now and carry their part in their DESIGN.md; the lists below are what they were checked against.

**S2 from U-5JUORIEVP4L6RN6Z** (`dp dig U-5JUORIEVP4L6RN6Z`)
- Keep: the pins (skelly-assets v0.19.0 at c371682c with the manifest and pack digests; skelly 2fef84e1 with the digests of vehicles.json and release.json, and the refusal of a skelly commit built on another release); the GLB subset and its refusal list; skelly's aggregation rule and the golden figures (1687.0 kg whole, chassis 1580.6 kg, inertia 3068/3206/655 and 2879/2972/582); the wheel radius rule (0.375 m, 7 mm sag); the driving-value table and what skelly still lacks; the load-time parity checks; the owner's calls (spare kept as chassis kit, skelly's dry build, driving values from skelly, its spike constants as cited tuning).
- Keep its harvest: the decisions on the pin, the assembly set and the inertia rule (D-VI6GHHVTED4CSCEW already holds the source pin); the learnings on the export (placements key `part`, the -90 degree body-node turn, no `finish`, wheels overlap axle boxes), reading upstream through `git fetch` and `origin/main`, and Box3D dropping a mass override when a shape is added (so mass data goes on last; recheck through B's binding); the backlog asks to skelly (lock, spring and inertia into content) and the ~750-box body measurement.
- Drop or redo: "Goose has no hash, gunzip or spawn, so the fetch runs outside Goose". pomar's std has gzip, process, http and json; whether fetch, verify and extract run in pomar is S2's call, and a sha256 in pomar must be checked first. The lavapipe Vulkan smoke test becomes a GL smoke test under Mesa's software driver, as the spike shows it. Goose API names (`set_mass_data`, `create_box_shape`) become Box3D's through B.

**S3 from U-QF2JELBWUYJK2ZYU** (`dp dig U-QF2JELBWUYJK2ZYU`)
- Keep: the course format (root plus named parts, five arrays, box, hull and profile shapes, `repeat`, ids, the whole-file refusal messages and rules table, the constants with their reasons); the layout to scale with the owner's calls (road speed 100 km/h, separate zones off one straight) and the lead's (every feature stays, realistic grip with ice 0.12); the two flat layers; the camera and target design (view state with its own command boundary; a target as a pure function of the step count); the tests (fixtures, refusals, build tests, census, seam, dropped box, friction, camera and target); the risks.
- Keep its harvest backlog: the course format needs a `props` array and a dynamic body kind for S5c's loose props, so S3 leaves room for them; and if butt-joined box tops bump a wheel in the seam test, the fallback is one hull per paved region with per-shape materials.
- Drop: the Goose-specific harvest learning (`return ... from` across modules), the `exception::throw` refactor, Goose file names and the mise check task; S1's forward-axis conflict is gone if S1 starts with +z forward. Physics calls become Box3D's through B.
- Was open across S3 and W: friction mixing is multiply in both, but S3 set the tyre's friction to 1.0 (a surface's value is the grip) and W set 0.78 (the 4x4's tyre). Now one rule, proposed below (Tyre friction rule), with W's predictions recomputed under it. Multiply is not a Box3D setting: on this line it is a friction callback written once in pomar and shared by S3 and W (B's DESIGN.md).

**W from U-I4HYVZ3DFSQPMYEO** (`dp dig U-I4HYVZ3DFSQPMYEO`)
- Keep almost all: what Box3D's solver says (axes, the spring on the joint's reduced mass, rest point, spin clamp and `allowFastRotation`, motor torque, `collideConnected`, friction mixing, travel and load from transforms and manifolds); the box car; the wheel seam (build, apply, read); the harness; scenarios W0 to W12 with their pass bounds and reasons; the settings table; the risks and the cast-based switch evidence; the lead's calls (skelly is the source of driving values, steering lock from skelly, gravity 9.81, the box car's spec deleted after S4 and its tests rerun on the 4x4's).
- Recompute, do not copy: every numerical prediction and pass bound derived from the 35 degree lock, gravity 10 or the 1785 kg car is recomputed for skelly's 0.5 radian lock, 9.81 m/s2 and the vehicle specification the fixture actually builds; the formulas carry, the figures do not.
- Keep its harvest: the axis, reduced-mass, fast-rotation and stale `b3GetWheelJointForce` learnings (each to confirm here), the friction and `collideConnected` decisions, the backlog items (slip-angle sweep, tilted landings and rollover, the upstream bug report).
- Adapt: the comparison with Goose's `WheelJointDef` comment, Goose's default gravity and "the wrapper has no translation getter" are Goose's; check what Box3D itself exposes through B. Workers: Box3D builds its own scheduler when the count exceeds 1, as Goose relied on, so W9 compares 1 and 4 workers directly. Box3D's contact filters and pre-solve callbacks are reachable from pomar, but stay unused for parity unless a new decision says otherwise (D-RVOUF5ERZNJVVNK6); the friction callback is not one of them.

**S4 from U-G5LR22KCG5ZHPFIS** (`dp dig U-G5LR22KCG5ZHPFIS`; its last state is at af26120^ on main). It ran on main after the retirement above, so the authority is main's accepted records and that state, and only figures they state are cited.
- Keep, as the prediction S4 measures against: one source per figure derived from the assembly; the car standing at its placement offset on skelly's static load shares; the engine curve through an automatic gearbox (D-FPHPJDPBSYO2GXX2); the capped constant drive for W's theory (D-ONPBCD7BAKR2L2P6); the partial override laid over the base (D-XNEH4PPE6B2WOPZU); the chase camera's turn conventions (D-76YBHRUV3EERDRE6); the step-rate measurements (D-WLIIH7NBQGAYV46D).
- Ask, do not assume: the owner's rulings on sheet s4-feel, the W gates by rate (D-2DG5BJ2GEKOAFV5T) and W7's patch at 0.35 against this plan's 0.4 among them; F5's restart (D-D27DHMNKZT2EEBU4), which differs from D-DZYKDUKDU4SMWJHG's reload at reset. S4's DESIGN.md lists them as owner questions.
- Carry to S5 as evidence, not as commitments: the owner's first-drive notes (gearing, coasting drag, understeer), the off-centre drift (B-5OBP6ABKE24XUF6S), gear holding in the air (B-DTCOKS3Q6YYFOX7M), axle beams (B-6HQ4DFTH67RYX6NT).
- Drop: Goose file names, Nuklear's font, mise tasks.

**S1 from U-76UT6GGOXOEKRJB3**: carried into S1's DESIGN.md already.

## Tyre friction rule (shared by S3 and W)
The one statement of the rule; S3's and W's designs point here and copy none of it. The owner took the dry figure below, the tyre's own 0.775 (drive-calls/pomar-m1-wave-a, 2026-12-16); recorded as a decision once W3.4 and W7 have measured it.

**Rule.** Box3D's world calls one friction callback written in pomar, installed for every world darg creates: the effective coefficient of a contact is the product of the two shapes' frictions. The tyre carries the vehicle's grip, and a surface carries a grip factor relative to dry asphalt, whose factor is 1.0. So the 4x4 on dry asphalt grips at its own tyre's figure, and any other tyre scales across all surfaces in the same ratios.

Why multiply and not Box3D's default: the geometric mean takes the square root of every contrast (ice under the mean grips at 0.35 against 0.12 meant), and the Goose run measured it on the same Box3D revision (a 0.4 patch under a 0.78 tyre gave 0.49 g under the mean and 0.32 g under multiply, against 0.31 g predicted). Why the tyre carries the vehicle's figure and not 1.0 (S3's earlier rule): the tyre's grip is skelly's driving value (D-VI6GHHVTED4CSCEW), so it is read, not replaced. Why surfaces are factors calibrated against the 4x4: it is milestone 1's only vehicle, and the course was sized for the effective grips below, ice at 0.12 above all.

**The tyre.** Box3D friction is isotropic, so the tyre's figure is the mean of skelly's `wheel_205r16` peaks, lateral 0.75 and longitudinal 0.80: 0.775, derived in code from skelly's content, not typed (the retired W rounded it to 0.78). The gap between the two peaks is a W3 and W5 finding, not a setting.

**Surfaces**, the course's materials (S3), with what the 4x4 gets on each:

| material | factor (content) | effective for the 4x4 | from 100 km/h | holds a slope to |
|---|---|---|---|---|
| `asphalt_dry` | 1.0 | 0.775 | 50.7 m | 37.8 deg |
| `asphalt_wet` | 0.710 | 0.5503 | 71.5 m | 28.8 deg |
| `loose_gravel` | 0.516 | 0.3999 | 98.3 m | 21.8 deg |
| `ice` | 0.155 | 0.1201 | 327.4 m (from 50 km/h: 81.8 m) | 6.8 deg |
| `dirt` | 0.839 | 0.6502 | 60.5 m | 33.0 deg |
| `concrete` | 1.0 | 0.775 | | |
| `rubble_rock` | 0.968 | 0.7502 | | |
| `target_orange` | 1.0 | 0.775 | | |

Distances are v²/(2μg) at g 9.81. Factors are stored to three decimals, so wet, loose, ice, dirt and rubble give the effective grip the retired S3 meant to within 0.0003. Dry asphalt changes from 0.90 to 0.775 (stopping from 100 km/h in 50.7 m, not 43.7 m), and concrete and the targets from 0.80 to 0.775: under this rule nothing grips better than the tyre does on the reference road. The 200 m braking zone still holds twice the dry stop.

**Tests.** S3 checks the factors with a reference box of friction 1.0, so its tests hold whatever the tyre is; W checks the product with its tyre on a ground of 1.0 and a patch of 0.4 (effective 0.310), the patch the Goose run used.

**Open to the owner:** the dry figure. Alternatives: keep dry asphalt at an effective 0.90 (factor 1.161, a road that grips better than skelly's tyre rating), or let the factors carry S3's numbers as they stand with the tyre's 0.775 on top (ice falls to 0.093, which the lead's call rules out).

**Not carried: task U-3G55MK4JJQXQBAJU (goosew shadow run).** It studied a Goose-to-wasm compiler; nothing in it applies to pomar, whose own web target is what a browser build would use (B-6FX6H4Z5KAKNEGJ6).

## Settled
- The box-car fixture is in, as W: diagnostic only.
- Pre-commit checks block from S1, as the pillars decision requires.
- Assets are fetched by digest and never committed (D-JO7PNQYUUANSDMVD).
- The renderer spike is task U-N7KCLZ2K4L2NWWTC; this plan opens no other.

## Verification
- Both criteria are shown at S6: the owner's sign-off on a dert sheet that records the build and tuning identity and the route driven, with keyboard and with gamepad.
- The second criterion's envelope is covered slice by slice: road speed and grip in S5a, rough ground and air in S5b, moving contact in S5c, each with its headless tests and the owner's drive notes.
