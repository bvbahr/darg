# Milestone 1 (physics and vehicles), pomar line: slice plan

Adapted from the Goose line's owner-approved plan (milestone U-CYOKJ7DQOPD7RTFN, retired here: `dp dig U-CYOKJ7DQOPD7RTFN`, or `.work/milestone/U-CYOKJ7DQOPD7RTFN-physics-and-vehicles/PLAN.md` on main). The slices and their acceptance are the Goose line's (D-ZGDPJIVDXUXGOJBF); what changes is the toolchain, the binding to Box3D and the renderer.

Order: S1, B and the renderer spike side by side; then wave A (S2, S3 and W in parallel); then S4; then S5a, S5b and S5c; then S6.

Every slice ends with a pull request into `pomar`, the pomar CI job green, an astra review, and a learning that records the slice's evidence on toolchain, development friction, FFI, correctness and performance, saying for each finding whether pomar or a library (Box3D, SDL3, GL, Mesa) causes it (D-ZGDPJIVDXUXGOJBF).

## Steps
- [ ] Step 0: S1 (U-AX4RWFYEIX2RPTSY), B (U-EYDT2WWLGYPPFMZW) and the spike (task U-N7KCLZ2K4L2NWWTC) run side by side. B's PR merges after S1's, because it joins S1's CI job.
- [ ] Wave A, after S1 and B: S2, S3 and W. What draws waits on S1's window, which waits on the spike.
- [ ] S4, then S5a, S5b and S5c, then S6.

## Children

### Step 0, now

**S1, toolchain, loop, checks and CI** (U-AX4RWFYEIX2RPTSY)
- Pin pomar v0.1.0 (tag, commit, release tarball digest) and fetch it into a cache outside the repo, locally under /scratch and on the runner.
- A fixed-step sim with a stand-in primitive, moved by its own integration (Box3D arrives with B), behind an input-command boundary: devices become commands, and the sim never reads a device.
- A CPU-only test entry (`pomar test`) that never opens a window or polls input, and runs with no display and no GPU.
- Blocking checks (`pomar check --deny-warnings`, `pomar fmt --check`, reuse lint, dp check) in a pre-commit hook and in a pomar CI job of its own on every pull request into `pomar`. PILLARS.md links each pillar to what enforces it.
- The window part (render loop interpolating between steps, the shared transform, render and camera contract, keyboard and gamepad) waits on the spike and is the slice's last step.

**B, Box3D binding proof** (U-EYDT2WWLGYPPFMZW)
- Box3D at the Goose line's revision, built for darg from a clean checkout and called through pomar's extern, with a thin C adapter only where the ABI needs one.
- A small headless world, body, wheel-joint and step test proves it before anything is built on it.

**Renderer spike** (task U-N7KCLZ2K4L2NWWTC, opened by the lead)
- SDL3 and GL drawing a lit, depth-tested 3D box on this host, with evidence. Its code is not kept. If it fails, the renderer goes back to the owner (D-L2CXEDKE2I65SMW6), and S1's window part, S2's drawing and S3's drawing wait.

Why B is a slice of its own and the spike is not part of S1: the three share nothing but the toolchain pin. B carries the milestone's main FFI risk and an owner question if it fails, and W, S3 and S4 rest on it; inside S1 it would hold up the checks and CI everything else needs. The spike is diagnostic and throwaway, so it is a task; only S1's window step depends on it, so S1 starts now and takes the window last.

### Wave A, after S1 and B
- **S2, 4x4 assembly import:** pin the release's manifest and pack archive and skelly's vehicle content by digest, and fetch them into a cache, never into the repo. Load the vehicle from its placements through a GLB reader limited to the exporter's subset, with malformed-input tests. Assemble mass, centre and inertia by skelly's rule against a golden from skelly's own code. Derive wheel radius; read the driving values into a typed vehicle. Then draw the assembled 4x4 in an orbit view, with a software-GL render smoke test in CI. Needs S1 (and S1's window for the drawing).
- **S3, proving ground:** course content in JSON, collidable and drawn, with a free camera and a scripted target. Run-up and braking space, slopes, bumps, kerbs, edges, grip patches and repeatable start points. Needs S1, B (the course builds into a Box3D world) and S1's window for the drawing.
- **W, wheel-joint fixture:** a bounded box car on Box3D wheel joints, exercising joint frames, steering, braking, suspension travel, grip changes and a landing. The tests and findings are kept; the box car is not. Needs S1 and B, headless only.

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
- Then close: the pomar evaluation, drawn from the slices' learnings and set against the Goose line's, goes to the owner (project U-FICPOEGLQKZ4SZ6R); cornerstones (B-5CH27PXD6MLYRGBK) are recorded as separate decisions.

## Carried from the retired Goose units, for the slices not opened yet
Read each with `dp dig <id>` on this branch, or the file on main. Take the transferable part when the slice opens, adapted into its DESIGN.md; do not copy it wholesale.

**S2 from U-5JUORIEVP4L6RN6Z** (`.work/slice/U-5JUORIEVP4L6RN6Z-4x4-assembly-import/DESIGN.md` on main)
- Keep: the pins (skelly-assets v0.19.0 at c371682c with the manifest and pack digests; skelly 2fef84e1 with the digests of vehicles.json and release.json, and the refusal of a skelly commit built on another release); the GLB subset and its refusal list; skelly's aggregation rule and the golden figures (1687.0 kg whole, chassis 1580.6 kg, inertia 3068/3206/655 and 2879/2972/582); the wheel radius rule (0.375 m, 7 mm sag); the driving-value table and what skelly still lacks; the load-time parity checks; the owner's calls (spare kept as chassis kit, skelly's dry build, driving values from skelly, its spike constants as cited tuning).
- Keep its harvest: the decisions on the pin, the assembly set and the inertia rule (D-VI6GHHVTED4CSCEW already holds the source pin); the learnings on the export (placements key `part`, the -90 degree body-node turn, no `finish`, wheels overlap axle boxes), reading upstream through `git fetch` and `origin/main`, and Box3D dropping a mass override when a shape is added (so mass data goes on last; recheck through B's binding); the backlog asks to skelly (lock, spring and inertia into content) and the ~750-box body measurement.
- Drop or redo: "Goose has no hash, gunzip or spawn, so the fetch runs outside Goose". pomar's std has gzip, process, http and json; whether fetch, verify and extract run in pomar is S2's call, and a sha256 in pomar must be checked first. The lavapipe Vulkan smoke test becomes a GL smoke test under Mesa's software driver, as the spike shows it. Goose API names (`set_mass_data`, `create_box_shape`) become Box3D's through B.

**S3 from U-QF2JELBWUYJK2ZYU** (`.work/slice/U-QF2JELBWUYJK2ZYU-proving-ground/DESIGN.md` on main)
- Keep: the course format (root plus named parts, five arrays, box, hull and profile shapes, `repeat`, ids, the whole-file refusal messages and rules table, the constants with their reasons); the layout to scale with the owner's calls (road speed 100 km/h, separate zones off one straight) and the lead's (every feature stays, realistic grip with ice 0.12); the two flat layers; the camera and target design (view state with its own command boundary; a target as a pure function of the step count); the tests (fixtures, refusals, build tests, census, seam, dropped box, friction, camera and target); the risks.
- Drop: the Goose-specific harvest learning (`return ... from` across modules), the `exception::throw` refactor, Goose file names and the mise check task; S1's forward-axis conflict is gone if S1 starts with +z forward. Physics calls become Box3D's through B.
- Open across S3 and W: friction mixing is multiply in both, but S3 sets the tyre's friction to 1.0 (a surface's value is the grip) and W sets 0.78 (the 4x4's tyre); one rule must hold before either merges.

**W from U-I4HYVZ3DFSQPMYEO** (`.work/slice/U-I4HYVZ3DFSQPMYEO-wheel-joint-fixture/DESIGN.md` on main)
- Keep almost all: what Box3D's solver says (axes, the spring on the joint's reduced mass, rest point, spin clamp and `allowFastRotation`, motor torque, `collideConnected`, friction mixing, travel and load from transforms and manifolds); the box car; the wheel seam (build, apply, read); the harness; scenarios W0 to W12 with their pass bounds and reasons; the settings table; the risks and the cast-based switch evidence; the lead's calls (skelly is the source of driving values, steering lock from skelly, gravity 9.81, the box car's spec deleted after S4 and its tests rerun on the 4x4's).
- Keep its harvest: the axis, reduced-mass, fast-rotation and stale `b3GetWheelJointForce` learnings (each to confirm here), the friction and `collideConnected` decisions, the backlog items (slip-angle sweep, tilted landings and rollover, the upstream bug report).
- Adapt: the comparison with Goose's `WheelJointDef` comment, Goose's default gravity and "the wrapper has no translation getter" are Goose's; check what Box3D itself exposes through B. Box3D's contact filters and pre-solve callbacks are reachable from pomar, but using them is a new decision (D-75UCGDI4NJ6HMGKU).

**S1 from U-76UT6GGOXOEKRJB3**: carried into S1's DESIGN.md already.

**Not carried: task U-3G55MK4JJQXQBAJU (goosew shadow run).** It studied a Goose-to-wasm compiler; nothing in it applies to pomar, whose own web target is what a browser build would use (B-6FX6H4Z5KAKNEGJ6).

## Settled
- The box-car fixture is in, as W: diagnostic only.
- Pre-commit checks block from S1, as the pillars decision requires.
- Assets are fetched by digest and never committed (D-JO7PNQYUUANSDMVD).
- The renderer spike is task U-N7KCLZ2K4L2NWWTC; this plan opens no other.

## Verification
- Both criteria are shown at S6: the owner's sign-off on a dert sheet that records the build and tuning identity and the route driven, with keyboard and with gamepad.
- The second criterion's envelope is covered slice by slice: road speed and grip in S5a, rough ground and air in S5b, moving contact in S5c, each with its headless tests and the owner's drive notes.
