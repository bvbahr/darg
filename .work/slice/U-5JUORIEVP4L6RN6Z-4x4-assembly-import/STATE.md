---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A skelly-assets release and skelly's vehicle content are pinned by tag or commit and digest, fetched into a digest-keyed cache outside the repo, and a skelly commit built on another release is refused
  - A headless test loads the classic 4x4 from its placements through a GLB reader limited to the exporter's subset, and malformed input is refused with a clear error
  - Mass, centre and inertia are assembled by skelly's rule (mirroring handled, spare kept as chassis kit, road wheels separate) and match a golden taken from skelly's own `assembledVehicle` at the pin within a stated tolerance
  - Wheel radius is derived from the export, and the driving values are read from skelly's content into a typed vehicle; the values skelly keeps only as code constants are darg tuning content that cites them
  - The assembled 4x4 is drawn in an orbit view, and a software-Vulkan render smoke test runs in CI
---

# slice/4x4-assembly-import

## Purpose
Load skelly-assets' classic 4x4 from a pinned release, assembled from its placements, with mass, centre, inertia and wheel radius derived from the export, and draw it, so S4 can build a drivable body from it.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
Rebased onto main after S1 merged. Every criterion has its evidence; next is the owner's look at the showroom shots and review, then finalize.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- Criterion 1: `toolchain/vehicle-sources.json` pins skelly-assets v0.19.0 (c371682c, sha256 of manifest.json and the skelly.ground-vehicles pack) and skelly 2fef84e1 (sha256 of vehicles.json and release.json); `mise run vehicle-sources` fetches, verifies and extracts them into `$DARG_CACHE/sha256/<digest>/` (`/scratch/agent2/darg/cache` here, an actions/cache-keyed folder in CI); `mise run vehicle-sources-test` (in `mise run check`) shows a pin pair whose tag, commit, manifest or pack digest disagree with skelly's release.json refused, naming the field.
- Criterion 2 (reader half): `src/glb.goose` reads the exporter's subset; `glb_tests` (in `mise run test`) reads a hand-made one-triangle GLB with the body node's quarter turn and offset applied, mirrors it into a twin that still faces its normals, and refuses 24 malformed variants (16-bit indices, texture coordinates, lines, textures, MASK, double-sided, a scaled node, a non-unit rotation, extensionsRequired, an external buffer, out-of-range views, accessors and indices, a NaN, an inside-out triangle, a bad magic, version or length, a missing BIN chunk) by name, leaving nothing half-read. A throwaway run over all 1768 GLBs of the pinned pack read every one (4057 primitives, 1.8 M corners, 1.3 s) and found no triangle wound against its normal.
- Criterion 2 (load half) and 3: `assembly_tests` (in `mise run test`) loads the classic 4x4 from the pinned cache: skelly's blueprint fittings checked against the release's placements (part, at, mirror, stowed), each model's vehicles.json entry against its sidecar (parts, stowage, file) and the manifest (path, massKg), its 62 GLBs through the reader, mirrored fittings drawn from reflected twins, and the spare seated by skelly's `seatedPose`. Against `src/tests/fixtures/classic_4x4_golden.json` (skelly's `assembledBuild` and `assembledVehicle` run at 2fef84e1 by `tools/skelly-golden/classic_4x4.test.ts`): whole 1686.9998 kg, centre (-0.0229977, 0.6407943, 0.0826706), inertia 3068.38 / 3206.42 / 654.64 against skelly's 1687.0, (-0.0229977, 0.6407941, 0.0826706), 3068.38 / 3206.42 / 654.64; chassis 1580.60 kg, 2878.91 / 2971.52 / 581.96 against 1580.6, 2878.91 / 2971.52 / 581.96; four road wheels 26.6 kg at their sites rolling on 0.375 m; the stowed wheel at (-0.44875, 1.25, -1.73625); 71 fittings, 1 stowed, 750 boxes. Tolerances 0.1 kg, 1 mm, 0.5 %; the agreement is to f32 rounding.
- Criterion 4: `src/vehicle.goose` reads the typed vehicle from skelly's part `vehicle` blocks and the blueprint's `supportedBy` and `drive` links as skelly's `carModelOf` does (steered down the support chain, `drivePlanOf` legs and couplings, `brakesOf`), with each wheel's radius (0.375 m) and width (0.1875 m) from the export's boxes. `vehicle_tests` (in `mise run test`) matches the classic 4x4 against the golden's `driving` section, taken from skelly's `carModelOf` at 2fef84e1: front wheels steered on leg 1 (front_axle, share 0.5, final drive 3.5) with 900 N m each, rear on leg 0 (rear_axle) with 850 and a 1700 N m handbrake each, one coupling of the two outputs, low range 2.7213, the engine's curve and the manual 2.9 / 1.9 / 1.4 / 1.0 / 0.8 box, both tyre axes. A hand-made cart fixture checks the roles and a 0.6 / 0.4 split, and 16 refusals by name (a loop, an unknown source, an output the split lacks or a part without a split, shares not summing to 1, a low range one axle bypasses, rising ratios, a curve short of idle, unknown rating keys, a track, non-spinning wheels, a tyre-less wheel, an unknown suspension, no engine, no road wheel). `content/vehicle_tuning.json` holds the steering lock 0.5 rad, spring 2 Hz, damping ratio 0.7, parked length 0.15 m, drag 0.45, air 1.2 kg/m3 and rolling resistance 0.015, each entry requiring a `skelly` citation of file and symbol at 2fef84e1; its loader refuses a missing or empty citation.
- Criterion 5: `src/showroom.goose` (`mise run showroom`, a third entry point, checked and pinned with the others) assembles the vehicle `content/showroom.json` names and draws every fitting's GLB primitives at its place (mirrored fittings from the reflected twin, the stowed spare by its seat's rotation), standing its lowest road wheel on y = 0, through an orbit camera (`src/orbit.goose`: drag to turn, wheel to zoom, `--yaw`/`--pitch` to start, the ground left out from below). `showroom_tests` (in `mise run test`) checks the orbit's placement, limits and zoom and 7 refusals of the showroom document. `mise run render-smoke` runs the game and the showroom headless on gfx's GPU device for 3 frames each and checks each frame is 1280x720 with the colours of what it draws (97 and 322 colours on lavapipe, against floors of 64 and 192; a flat fill is refused); CI runs it after the windowed build on the runner's lavapipe, uploading no frame. Shots under `xvfb-run -a` from the front three-quarter, side, top, underneath, rear three-quarter and front are in /scratch/agent2/darg/U-5JUORIEVP4L6RN6Z/shots/ for the owner to judge.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: pin skelly-assets by tag, commit and the sha256 of manifest.json and each pack archive in a darg pin file (the manifest holds no file hashes); v0.19.0 / c371682c; fetch, verify and extract run outside Goose (no hash, gunzip or spawn in its stdlib) into a digest-keyed cache under /scratch locally
- [x] decision (D-VI6GHHVTED4CSCEW): pin skelly's vehicle content beside the release, amending D-QK4BZOW25UVCVYZ7 (which names only the skelly-assets release) to "pinned skelly-assets release and the skelly content built on it": a darg pin file adds `roobie/skelly` commit 2fef84e1f1f1b199e4f4ebc94c8db9ffcfde8fa5 with the sha256 of `packages/mods/skelly.ground-vehicles/vehicles.json` (4a29863b...) and of `tools/skelly-assets/release.json` (5cdfec31...), both fetched by raw URL at that commit outside Goose into the digest-keyed cache and never committed; the fetch step refuses a skelly commit whose `release.json` tag, commit or archive digests differ from darg's skelly-assets pin, and the loader refuses a part whose `vehicles.json` model parts or blueprint `at`/`part`/`mirror` differ from the release's sidecar and placements (all equal today); licence: skelly is EUPL-1.2 like darg, the numbers inside derive from CC-BY-NC-SA-4.0 assets, so published builds carry the release credits (D-JO7PNQYUUANSDMVD)
- [ ] decision: the assembly is skelly's: the blueprint's 71 fittings plus the stowed spare as rigid chassis kit (owner), four road wheels separate; it weighs skelly's 1687.0 kg dry (the six liquid sites, 98.0 kg, are vessel contents), not the 1785.0 kg kerb weight of the release's tool (D-VI6GHHVTED4CSCEW follows skelly's dry build)
- [ ] decision: darg takes mass, centre and inertia by skelly's `assembledVehicle` rule (each part's mass spread over its boxes by volume, cuboid plus parallel-axis about the build centre, diagonal only), 3068 / 3206 / 655 kg m2 whole and 2879 / 2972 / 582 for the chassis without road wheels; it is 2 to 6 % above darg's earlier re-centred box method and the mesh integral, which is within the method's few-percent limit, and is golden-tested against skelly's own code at the pin
- [ ] decision: S4's driving values are read from skelly's part `vehicle` blocks (roles, ratios, torques, brakes, tyre grip, suspension kind), and only the steering lock (0.5 rad), spring (2 Hz, ratio 0.7) and drag, which skelly keeps as drive-spike constants, are darg tuning that cites them
- [ ] learning: the export is an assembly: 77 placements sites (key `part`, not `model`), 62 models in one pack, sidecar parts hold massKg, centreOfMass and axis-aligned boxes (no inertia, no hull); every GLB body node carries a -90 degree y rotation that must be applied to match the sidecar frame
- [ ] learning: the release's classic 4x4 has no site `finish`; sites carry `swing` (animation) and `rides`, which a static import ignores or refuses by name
- [ ] learning: deadvox's rolling radius is the axle height minus the lowest collision box, 0.375 m for wheel_205r16, with the wheel centre 7 mm below that, so the assembled pose sags 7 mm into level ground
- [ ] learning: tyres and rims overlap the axle and brake boxes by design, so the wheel bodies must not collide with the chassis body
- [ ] learning: Goose's Box3D discards a mass override when a shape is added or removed, so MassData goes on last; MassData.inertia is about the centre of mass
- [ ] learning: research must read skelly's and skelly-assets' latest main through git (`git fetch`, then `git show origin/main:<path>`, `git grep … origin/main`), because the local checkouts lag by weeks; the first pass of this slice read stale ones and wrongly concluded the driving values and inertia did not exist
- [ ] learning: skelly's `vehicles.json` is generated from `vehicles.jsonnet` and embeds the release's sidecar parts and the blueprint; for the classic 4x4 it equals the release (56 parts, 71 fittings), skelly's gitlink and `tools/skelly-assets/release.json` both say v0.19.0, and the driving values sit on the part items (`vehicle.engine`, `gearbox`, `finalDrive`, `split`, `lowRange`, `brake`, `suspension`, `antiRoll`, `tyre`, capability `steered`)
- [ ] learning: skelly keeps the steering lock, spring rate and damping and body drag as drive-spike constants (`MAX_STEER_RADIANS`, `RAYCAST_TUNING`, `RESISTANCE`), not as content, and models solid axles with a slip-based tyre, which Box3D wheel joints do not map to one to one
- [ ] backlog: ask skelly to move the steering lock, spring rate, damping and rest length into part content, and the inertia into its export if it wants darg to read rather than recompute them
- [ ] learning: in Goose a `return` inside a block passed to a function (`each`, `each_split`) returns from the enclosing function, and a non-generic function that can throw must be reachable only under an `exception::try`, or the whole module fails to check even if it is never called
- [ ] learning: the worktree's shared git config sets `core.hooksPath` to an absolute path in the main checkout that does not exist, so a commit there runs no hook at all; commit with `git -c core.hooksPath=.githooks commit`
- [ ] decision: the release's sites that skelly's blueprint does not fit are left out only when they name no skelly item (the six fluids); one that names an item is refused as drift between the two sources
- [ ] learning: Goose refuses a shrink of a growable array while a struct holding views of other arrays is live (it cannot tell they are other arrays), and references may not be stored inside a recursive cycle; the GLB reader reads each model aside and appends it whole, and JSON equality walks arrays by index
- [ ] backlog: test the assembly loader's parity refusals (blueprint against placements, vehicles.json against sidecar, an unfitted skelly part) on a mutated copy of the cache; today they are exercised only by the real sources agreeing
- [ ] decision: the typed vehicle refuses what darg cannot drive rather than reading it partly: a tracked part, a wheel the blueprint does not spin (or a spinning non-wheel), a wheel without a tyre, and a build whose engine reaches no final drive through a gearbox; the vehicle blocks' sound, drop, obstruction and opening keys are named as ignored, any other key refused
- [ ] decision: each darg stand-in for a skelly code constant carries its citation in the content (`{ "value", "skelly": "<commit> <file> <symbol>" }`), and the loader requires it, so a stand-in cannot lose where it came from
- [ ] learning: Goose forbids a recursive call while a growable local is in scope, so skelly's recursive drive walk is an explicit depth-first stack; and a throwing non-generic helper added to a module every entry point imports (content.goose) breaks the check of an entry that never calls it, so such helpers live with their only caller
- [ ] backlog: S4 derives the axle beams (skelly's `suspensionOf`: pivot, twist share) and static load shares from the typed vehicle's hangers and wheels; this slice reads the ratings but does not derive them
- [ ] decision: the renderer adds light up in linear colour and encodes sRGB in its fragment shader, as glTF base colours are linear; the look's colours stay as picked on screen (sRGB) and are decoded at draw, so S1's game keeps its look but for midtones a little lighter; see-through (BLEND) surfaces are drawn after the opaque ones, farthest item first, without writing depth
- [ ] decision: the orbit view is a separate entry point (`showroom`), not a mode of the game, so the game never needs the vehicle sources to start and the showroom has no simulation; the render smoke test runs on gfx's headless device (GOOSE_GFX_HEADLESS), which needs no Xvfb, and its frames are never uploaded, as they show the release's models (D-JO7PNQYUUANSDMVD)
- [ ] learning: the pre-commit hook refuses a commit while mise.toml has unstaged edits, so a commit that leaves out an entry-point change must hold mise.toml aside
- [ ] backlog: the showroom places the vehicle by its lowest road wheel, not by the suspension's settled pose; S4's body will sit lower or higher by the springs' sag
- [ ] backlog: measure about 750 box shapes on one dynamic body (cost, thin-slab tunnelling at road speed) and merge boxes if needed, without changing MassData

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 research: v0.19.0 fetched under /scratch, 62 GLBs surveyed, mass and inertia aggregated against upstream's tool, DESIGN.md filled
- 2026-12-16 Owner (s2-import sheet): spare keeps its mass and collision on the chassis, only four wheels roll; inertia and driving values come from skelly, whose main has them (vehicles.json in skelly.ground-vehicles, items schema, driveSpike carModel's assembled inertia), so the gap list and the inertia method are to be redone from there.
- 2026-12-16 redesign: read skelly origin/main 2fef84e1 and skelly-assets origin/main through git; DESIGN.md now takes the driving values and inertia from skelly's vehicles.json and `assembledVehicle` (skelly figure 3068 / 3206 / 655 whole, 2879 / 2972 / 582 chassis, 1687.0 kg dry), adds the skelly content pin, and lists what skelly still lacks
- 2026-12-16 lead: recorded D-VI6GHHVTED4CSCEW (skelly-assets release plus skelly content, superseding D-QK4BZOW25UVCVYZ7); criteria now name skelly's assembledVehicle golden and the typed driving values; the 4x4 weighs skelly's dry 1687.0 kg
- 2026-12-16 vehicle sources pinned and fetched by digest outside the repo; a skelly commit built on another release is refused
- 2026-12-16 GLB reader for the exporter's subset, with hand-made fixture tests
- 2026-12-16 classic 4x4 assembled from the pinned sources by skelly's rule, matching skelly's own golden
- 2026-12-16 rebased onto main (S1 merged)
- 2026-12-16 typed vehicle read from skelly's content, matching skelly's drive spike; the code constants are cited tuning content
- 2026-12-16 renderer lights in linear colour and draws see-through surfaces, ready for the release's models
- 2026-12-16 showroom draws the assembled 4x4 in an orbit view; render smoke test on lavapipe in CI; review shots taken, skelly worktree removed
