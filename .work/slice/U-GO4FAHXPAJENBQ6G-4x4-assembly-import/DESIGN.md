# Design

Adapted for pomar from the Goose line's S2 design (U-5JUORIEVP4L6RN6Z, retired here; `dp dig U-5JUORIEVP4L6RN6Z`), which is the authority for every figure below unless a line says otherwise. Its research (the fetched release, the 62 GLBs surveyed, skelly's `assembledVehicle` run at the pin) is language-free and is not redone. The Goose line has since implemented it on its branch `slice/4x4-assembly-import` (commits 62b3900, 8be055e, 0789ece); where that run found something the design lacked, it is added here and marked "Goose run". Parity (D-ZGDPJIVDXUXGOJBF): the same pins, the same car and the same golden, so the two lines import one vehicle.

## Problem
The classic 4x4 is not one model: it is a placements file naming 77 sites, each a part with its own GLB and `.model.json` sidecar, plus skelly's content that says which part steers, drives and brakes and with what ratings (D-VI6GHHVTED4CSCEW). S4 needs, for a Box3D chassis body and four road-wheel bodies: box shapes, one mass data (mass, centre, inertia) per body, a wheel radius and the driving values, all from the pinned sources, and S2 must draw the assembly. pomar's std has `json`, `gzip`, `http` (with TLS), `bin` (little-endian reads), `os` and `process`; it has no sha256, no tar reader and no glTF loader.

## The pins (unchanged from the retired design)

| source | identity | files and sha256 |
|---|---|---|
| skelly-assets release (shape) | `roobie/skelly-assets` tag `v0.19.0`, commit `c371682caf56293d8bbe6c313b83dcf63e338826` (annotated tag; `edge` and `main` are never pinned) | `manifest.json` `bf36ab058de4776528a20c3be7720a5a090bad9de0639c151ee3e92a79cd6a77`; `skelly.ground-vehicles.tar.gz` `b0572dd8a4a54a39e848a8435aa22146c5ab4a5620f0090f51d74c8185ef181f` |
| skelly vehicle content (driving) | `roobie/skelly` commit `2fef84e1f1f1b199e4f4ebc94c8db9ffcfde8fa5` | `packages/mods/skelly.ground-vehicles/vehicles.json` `4a29863bb6f3a999d5f379dcb423fe4c6734a28b8665519bd082cb7d210d8080`; `tools/skelly-assets/release.json` `5cdfec312cd4de7810a18064e151e6c5bfadc6fd7334b28bf76c4f5a16940573` |

- One pin file in the repo holds both (the Goose run's `toolchain/vehicle-sources.json` shape: repository, tag, commit, the manifest digest, one digest per pack, and for skelly the two paths with their digests). It is the only place these are written.
- The manifest holds no per-file hashes, so the archive digests are the integrity anchors. The pack's declared `dependsOn` (seven packs) holds none of the 62 models the 4x4 names; the closure is resolved from the placements' model ids through the manifest, which for this vehicle is the one pack. `skelly.ground-vehicles.smooth.tar.gz` and `finishes.json` are not pinned (alternatives, below).
- skelly's `release.json` must name darg's release: its tag, commit and archive digests equal the skelly-assets pin, or the load is refused naming the field. skelly's own `assertGitlinkMatchesRelease` ties its content to the same release; this check is darg's half of that tie.
- A pin bump is a change of its own; the golden (below) is regenerated with it.

## Fetch, verify and read: what runs where
- **Download and verify: S1's fetch step.** S1 already downloads pomar's release archive by digest into a digest-keyed cache (`/scratch/$USER/darg/...` locally, the runner's temp in CI) and verifies before use; it runs before pomar is installed, so it cannot be pomar. S2 calls the same step for its four files (two release assets by GitHub release URL, two skelly files by raw URL at the commit), so the repo has one verifier. If S1's step is written for the toolchain alone, S2's first commit generalises it (URL, digest, cache name in; verified path out) rather than adding a second.
- **Read: pomar, from the verified archive.** The loader reads the pack archive itself: `std/gzip` decompresses it and a tar reader indexes it in memory; the 125 needed entries are read from that index. The cache then holds only files whose names are their verified digests, with no extracted tree beside them that could drift from its archive. The Goose line extracted with `tar` outside the language because Goose had no gunzip; reading in pomar is the evidence this line can add. The owner chose it (2026-12-16).
- **The tar subset is what skelly-assets' packer writes**, read from its `tools/pack-release.mjs` at the pin: GNU tar, `--format=gnu --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner`. The pinned archive (55,449,600 bytes unpacked) holds 3649 regular files and 5 directory entries, all under `skelly.ground-vehicles/`, the longest name 87 bytes, magic `ustar␠␠\0`. Accepted: GNU magic; typeflag `0` (and the old `\0`) as a file; typeflag `5` as a directory, validated (size 0, name under the pack folder, ending `/`) and skipped; typeflag `L` (GNU long name) applied to the next entry, because a later release with a deeper path would emit it from the same packer. Refused naming the entry: any other typeflag (links, `K`, sparse, pax `x`/`g`), a header checksum mismatch, a name outside the pack folder or with a `..` segment, a size reaching past the archive, a non-octal field, and a missing two-block end. The reader is tested on the real pinned archive (entry counts, a known entry's digest) before the GLB reader is built on it.
- **No filesystem inside content.** The cache lookup and file reads are a loader outside `src/content/` (with the fetch step's cache layout, beside the other device-and-disk code the import check keeps from the sim); the tar, GLB, sidecar, placements and `vehicles.json` readers in `src/content/` take bytes, and the assembly takes a source interface (name in, bytes or a refusal out) that the loader backs with the tar index and the tests back with fixtures in memory.
- **The agreement checks** (skelly's `release.json` against the pin; the parity checks below) run in pomar at load, with tests, not in the fetch script.
- CI caches the downloads by the pin file's digest (the Goose run's arrangement), so a run needs GitHub only when the pin moves.

## What the release holds for the classic 4x4 (facts carried)
- `manifest.vehicles[id=classic_4x4].path` is `vehicles/classic_4x4.placements.json`, `{ "sites": [...] }` only. Frame: +z forward, +y up, +x the model's left; the same frame as S1's (no axis turn).
- A site is `{ id, part, at, mirror?, rides?, stowed?, swing? }`; the model key is `part`. 77 sites, 62 distinct models, 14 mirrored twins, 5 `rides`, 12 `swing`, 1 `stowed`, no `finish`, no `behind`.
- `mirror: true`: the model's centre and boxes are reflected in x and added to `at` (skelly's `place`: `mirror ? at[0] - x : at[0] + x`); a drawn mirror reverses winding and negates normal x.
- `stowed`: the one is `spare_wheel` (`spare_wheel_wall_carrier_205r16`) holding `wheel_205r16`, seated by skelly's `seatedPose` (a half turn about up, translation equal to the slot position): the spare's centre is `at + (0.28125, 0, 0)`; the Goose run placed it at (-0.44875, 1.25, -1.73625).
- `rides` and `swing` (and the sidecar `motion`) are animation facts, ignored for the static pose; a site key outside the known set is refused, so a later release's new key is seen. `finish` and `behind` are refused by name until a vehicle needs them.
- Sidecar `things/<id>.model.json`: `{ id, file, parts, anchors, motion?, paintable?, stowage? }`; all 62 models have one part, `body`: `{ node: "body:compound", massKg, centreOfMass, collision: [{min, max}...], voxelGrain, ballast? }` in the model frame, metres. Collision is axis-aligned boxes only (no hull, no cylinder, no per-box mass); the two axles carry 169.1 kg of ballast each, already in `massKg`.
- skelly's `vehicles.json` carries `items` (the parts' `vehicle` blocks), `models` (each part's `parts`, equal to the sidecar), `vehicleBlueprints` (`classic_4x4` at 71 fittings) and `finishes`. The six release sites the blueprint does not fit are the liquids (98.0 kg), which skelly leaves to vessel contents. Goose run: a release site the blueprint does not fit is left out only when it names no skelly item; one that names an item is refused as drift between the sources.

## The GLB subset (carried, with the Goose run's additions)
Accepted: glTF 2.0, magic `glTF`, version 2, header length equal to file length, exactly a `JSON` chunk then a `BIN\0` chunk, one buffer with no `uri`. A root node plus one `body:compound` node with `translation` (0,0,0) and `rotation`, no `scale` or `matrix`; an optional empty `<part>.stow` child (ignored). Every body node carries the rotation `(0, -0.7071, 0, 0.7071)`, a -90 degree turn about y, which must be applied or every part lies 90 degrees off its sidecar. One mesh, 1 to 8 primitives, `mode` 4, attributes exactly `POSITION` and `NORMAL` (`VEC3`, float 5126), `indices` `SCALAR` unsigned int 5125, tightly packed views (no `byteStride`). Materials: `pbrMetallicRoughness.baseColorFactor` (linear RGBA), `alphaMode` absent (opaque) or `BLEND` (glass, alpha 0.35); `KHR_materials_sheen` and the `extras` ignored. Whole vehicle: 62 models, 146 primitives, 23,240 vertices, 11,620 triangles, 877 kB.

Refused with a message naming the file and the field, each by a test:
- container: bad magic, bad version, length mismatch, a chunk past the end, a missing BIN chunk, more than one buffer, a buffer `uri`;
- anything outside the subset: an extension in `extensionsRequired`, sparse accessors, `byteStride`, 8- or 16-bit indices, a mode other than triangles, a `matrix` or `scale` on a node, a rotation that is not unit length, skin or morph attributes (`JOINTS_0`, `targets`), texture coordinates, textures, `alphaMode` `MASK`, `doubleSided` (the last five from the Goose run);
- malformed data: an accessor or view beyond its buffer, an index at or past the vertex count, an index count not a multiple of 3, a non-finite float, a missing required attribute, a triangle wound against its normal (Goose run).
A refused file leaves nothing half-read. A one-off run over all 1768 GLBs of the pinned pack (the Goose run read every one, 4057 primitives, in 1.3 s) is worth repeating as a throwaway measurement for the learning; it is not a test.

## Mass, centre and inertia: skelly's rule (carried)
darg follows skelly's `assembledVehicle` (reached through `assembledBuild`) and authors no second copy (D-VI6GHHVTED4CSCEW).
- **The set:** the blueprint's 71 fittings plus the stowed spare as rigid chassis kit (owner); the four road wheels are separate bodies; the liquids are out. skelly's 4x4 weighs 1687.0 kg dry.
- **The rule:** each body (a fitting or a stowed item) spreads its `massKg` over its own collision boxes in proportion to box volume; each box adds its cuboid inertia `m/12 (b^2 + c^2)` about its centre plus the parallel-axis term to the build's centre of mass, which is the mass-weighted mean of the parts' exported centres. A body with no boxes is a point mass. Result: the diagonal about the centre of mass, in vehicle axes (x pitch, y yaw, z roll); skelly's off-diagonals are dropped, and the retired comparison put them under 1 % of the diagonal.
- **Golden** (skelly's own code at the pin):

| body | mass | centre (x, y, z) m | inertia Ixx, Iyy, Izz kg m2 |
|---|---|---|---|
| whole build, wheels rigid | 1687.0 kg | (-0.023, 0.641, 0.083) | 3068, 3206, 655 |
| chassis, spare kept as kit | 1580.6 kg | (-0.025, 0.659, 0.084) | 2879, 2972, 582 |
| each road wheel | 26.6 kg | its site's `at` (hub) | spin 1.870, transverse 1.013 |

  Tolerances 0.1 kg, 1 mm and 0.5 %. The golden is a minimal JSON fixture (the three rows above and nothing else) produced by running skelly's `assembledBuild` and `assembledVehicle` at the pinned commit; its generator (the Goose run's `tools/skelly-golden/classic_4x4.test.ts`, a TypeScript test run in skelly's checkout, which this line may take as it is: it is not Goose code) is committed beside it, and the fixture records its provenance (both pins, the generator's path and digest). It is regenerated only when a pin moves. The owner chose to commit it (2026-12-16), annotated in REUSE.toml with the release's licence and credits. The Goose run matched it to f32 rounding (3068.38 / 3206.42 / 654.64), so a pomar result that differs past rounding is a pomar finding.
- **Wheel inertia:** skelly's contact model takes a solid disc, `m r^2 / 2` = 1.870 kg m2 about the axle; the transverse figure is the disc's `m (3 r^2 + w^2) / 12` = 1.013 kg m2 (r 0.375, w 0.1875).
- **Boxes:** 750 in all (740 on the 67 non-wheel fittings, the spare's 2, 8 on the four road wheels). A mirrored part reflects its boxes, which stay axis-aligned. Whether 742 shapes on one dynamic body are affordable is S4's measurement (backlog, below); merging boxes would not change mass data.

## Wheel radius and road wheels (carried)
- Radius is skelly's `rollingRadius = at.y - min(collision box min.y)`, refusing a wheel whose collision does not reach below its axle: **0.375 m** for `wheel_205r16` (tyre box x +-0.09375, y and z +-0.375). Sites sit at y = 0.368, so the assembled pose sags 7 mm into level ground; S4's spawn takes that up in the suspension's rest position.
- Road wheels: `front_wheel_near` / `_far` and `rear_wheel_near` / `_far`, near at x = -0.743, far at +0.743, front z = +1.34, rear z = -1.2 (wheelbase 2.54 m, track 1.486 m). Their roles come from skelly's blueprint (`spin: true`, resting on `front_axle` and `rear_axle`) and the axle parts' capabilities, never from part ids. The spare carries no `spin`, so it is not a road wheel.
- Tyre and rim boxes overlap axle and brake boxes by design, so wheel bodies must not collide with the chassis; on wheel joints `collideConnected = false` does it (W's finding to confirm).
- Ground clearance 0.185 m (front axle casing); chassis box extents x +-1.056, y 0.185 to 1.844, z -2.544 to 2.094.

## Driving values (carried; skelly at the pin)
Read from `vehicles.json` part `vehicle` blocks into a typed vehicle; a field the schema does not know is an error, as with a site key.

| value | classic 4x4 | source |
|---|---|---|
| steered wheels | the two front (capability `steered` on `classic_4x4_front_axle`) | content |
| driven wheels | all four; transfer case split 0.5 / 0.5, `coupled: true` | content (`drive` links) |
| engine | idle 700, redline 5200 rpm; torque (700, 280), (1800, 360), (3000, 400), (4200, 370), (5200, 290) N m; closed-throttle 70 N m at redline | content |
| gearbox | 2.9, 1.9, 1.4, 1.0, 0.8; reverse 2.6; shift 0.25 s; clutch slip 1.5 s | content |
| transfer case | low range 2.7213, high direct | content |
| final drive | 3.5 front and rear | content |
| brakes | pedal 1800 N m front, 1700 rear per axle; handbrake 3400 rear | content |
| suspension | solid axles, `articulationMetres` 0.4, `springTrackMetres` 1; anti-roll 20000 N/m, 1000 N s/m | content |
| tyre | `allTerrain`: longitudinal 0.80 (peak slip 0.14), lateral 0.75 (0.18), relaxation 0.35 m | content |
| radius, width, mass | 0.375 m, 0.1875 m, 26.6 kg | the export |
| steering lock | 0.5 rad on the centreline wheel, Ackermann about the unsteered axle | code: `MAX_STEER_RADIANS` (`contactModel.ts`) |
| spring and damper | 2 Hz, ratio 0.7, parked length 0.15 m | code: `RAYCAST_TUNING` (`raycastModel.ts`) |
| body drag, rolling | Cd 0.45, air 1.2 kg/m3, rolling 0.015 | code: `RESISTANCE` (`driveline.ts`) |

The last three rows are darg tuning content (validated JSON through S1's content module), each value citing the skelly file and constant it came from, until skelly moves them into content (D-VI6GHHVTED4CSCEW). What skelly still lacks and what does not map to wheel joints (solid axles, a slip-curve tyre, the anti-roll bar, engine and shaft inertia) is carried as the retired design states it; it is S4's and W's to work around, not S2's.

## Approach
1. **Pin file and fetch** (needs S1's fetch step): the pin file, the four downloads verified into the digest-keyed cache, CI's cache keyed by the pin file. Nothing is written into the repo.
2. **Sources** (pomar, headless): outside content, a loader reads the pin file and finds the four verified files in the cache by digest, a missing entry naming the fetch to run; inside content, pure readers check skelly's `release.json` against the skelly-assets pin and index the pack archive (gzip, then the tar subset above), first tested on the real archive. Refusals name the file and the field.
3. **GLB reader** (pomar, headless): `std/bin` for the header and chunks, `std/json` for the JSON chunk, the subset rules above as checks, output per primitive: positions and normals in the model frame (body rotation applied), indices, base colour and blend flag. Pure: bytes in, primitives or a refusal out.
4. **Assembly loader**: through the source interface, resolves the blueprint's fittings against the placements and the manifest, reads each needed sidecar and GLB through the reader, and returns per fitting a placed part: model id, transform (at, mirror, node rotation, seat pose for the stowed spare), primitives, mass, centre, boxes, and the part's `vehicle` block typed. The parity checks refuse a load whose `vehicles.json` parts differ from a sidecar (mass, centre, boxes, stowage, file), whose blueprint fitting differs from its placements site (part, at, mirror, stowed), or whose manifest `massKg` or path differs, naming the part.
5. **Aggregation**: a pure function over placed parts and a partition (which fittings form a body) returning mass, centre, inertia diagonal and the box list. Headless golden test.
6. **The hand-off to Box3D** (needs B's binding and W's import boundary): a test builds the chassis as one dynamic body with its boxes as hull shapes (`b3MakeOffsetBoxHull` with each box's half extents and centre), every shape created with `updateBodyMass` false, then sets the mass data last, and reads `b3Body_GetMassData` back equal to the golden. Two controls make it a test of the flag and not of luck: an override followed by one shape added with `updateBodyMass` true reads back the shapes' mass (the Goose line's finding, through pomar's binding), and the same with the flag false reads back the override (Box3D marks the mass dirty and leaves it, shape.c 297 to 305 at the pin). It never steps a world, so it needs no world settings. B already binds `b3Body_GetMassData` and `b3MakeBoxHull`; `b3MakeOffsetBoxHull` is added to B's module with B's layout test pattern.
7. **Drawing** (needs S1's window; S2 owns the render contract's extension, PLAN.md): per-primitive colour, a mirrored transform (negative determinant, winding flipped) and a blended pass after the opaque one, added to the contract in one place. Upload positions, normals and colour once per distinct model and primitive, draw each site with its transform. An orbit camera (yaw, pitch, distance about the assembly's centre; view state on the render side, never in the sim). A smoke run in CI draws a few frames under Xvfb with Mesa's software GL, reads the framebuffer back with `glReadPixels`, and asserts that a pixel at the assembly's projected centre differs from the clear colour and that a pixel in a corner equals it, so a blank or black window fails.

## What S2 needs from S1 and B (stated, so a change there is seen)
- **S1, fetch step:** download by URL into a digest-keyed cache, verified before use, usable from a hook, a developer shell and CI. S2 generalises it if it is toolchain-only.
- **S1, content module:** validated JSON with whole-file refusal naming the key, for the tuning file that holds skelly's code-only constants.
- **S1, render contract:** transform, mesh, camera. S2 extends it for colour, mirroring and blending (the milestone names S2 its one owner; S3 takes colour from it).
- **S1, CI job:** a step that fetches with the cache, and the Xvfb smoke run S2's test joins.
- **S1, layout and import check:** the readers live in `src/content/` and take bytes; the cache loader and the orbit camera live outside it, and the import check keeps both out of the sim.
- **B, binding:** world, body, hull shape, mass data set and get, as B has them; S2 adds `b3MakeOffsetBoxHull`.
- **W, first PR:** the import boundary that lets a test outside content reach B's binding.

## Tests (headless unless marked)
- Pin and sources: a pin pair whose tag, commit, manifest digest or pack digest disagree with skelly's `release.json` is refused naming the field (four mutations of a fixture pin); a missing cache entry is refused naming the fetch.
- Tar: the real pinned archive indexes to 3649 files with its 5 directories skipped, and one named entry's bytes match their digest; small in-memory archives cover a GNU long name applied to the next entry, and one refusal each for a bad checksum, a symlink, a pax header, a name outside the pack folder, a `..` segment, a size past the end and a missing end block.
- GLB: a hand-made one-triangle GLB with the body node's quarter turn and an offset reads back placed and rotated; its mirror faces its normals; one test per refusal in the list above (the Goose run had 24), each on a mutation of a small fixture that first checks the mutation applied.
- Assembly against the real cache: fittings resolved, counts (71 fittings, 1 stowed, 62 models, 750 boxes), the spare's seat, every mirrored fitting reflected, the golden within its tolerances, wheel radius 0.375, the typed driving values equal to `vehicles.json`'s.
- Parity refusals on a mutated copy of the cache files (blueprint against placements, `vehicles.json` against a sidecar, an unfitted site naming a skelly item): the Goose run left these untested (its backlog), so this line tests them from the start.
- Box3D hand-off: the mass data round trip above and its two controls.
- Drawing (CI, Xvfb): the orbit view draws the assembly for a few frames and the framebuffer samples above hold.

## Alternatives considered
- **Hand-written stand-in values in darg** (LT95 ratios, a 35 degree lock): rejected, skelly holds the values (D-VI6GHHVTED4CSCEW).
- **Read only `vehicles.json`, not the sidecars:** rejected; the GLBs need the release anyway, and checking one against the other is what catches drift.
- **The 77-site kerb weight (1785.0 kg) or re-centred box, point-mass or mesh inertia:** rejected for skelly's 71 fittings and rule; the methods agree to a few percent, and matching skelly means the car weighs and turns as in skelly.
- **The smooth pack:** same subset and ids, half the size, a round tyre; rejected because sidecar mass and collision are keyed to the voxel files, so it adds a pin for no physical gain.
- **raylib's model loader** (pomar vendors raylib, whose loader reads glTF): rejected; it loads into raylib's GPU model types, darg draws with SDL3 and GL, and it cannot refuse outside the subset, which is what turns a changed export into a load error.
- **Extract the archive with `tar` into the cache** (the Goose line's way): workable; the pomar reader avoids a second, unverified tree and is evidence on pomar's std (owner question 1). It costs a GNU tar subset, not plain ustar, because that is what the packer writes.
- **Fetch and verify in pomar too** (`std/http` speaks https through its bundled BearSSL; there is no sha256 in std, though BearSSL's is compiled into any program importing `std/tls`): rejected for now, because the toolchain fetch cannot be pomar and two verifiers is one too many (owner question 1).
- **Ignore the node rotation because the frame is already +z:** rejected; the sidecar is in the rotated frame.

## Risks & open questions
- **Licence.** `vehicles.json` carries numbers derived from the CC-BY-NC-SA-4.0 assets inside a file skelly annotates EUPL-1.2. darg fetches it and commits none of it, but the golden fixture holds a handful of derived totals (masses, centres, inertias); the Goose run committed its golden. A published build that bundles assets carries the release's credits (D-JO7PNQYUUANSDMVD). Owner question 2: commit the minimal fixture with its generator and provenance, its REUSE annotation reviewed (recommended), or generate it in CI from the cache on every run.
- **Box count:** 742 shapes on the chassis body, thin slabs among them; cost and thin-slab tunnelling at road speed are S4's measurement.
- **Archive in memory:** the pack decompresses to tens of megabytes; the loader reads it once per load. If load time matters for S4's reset, the index is kept, not the archive re-read.
- **skelly moves:** its content carries this release only while `release.json` and the gitlink say v0.19.0; a skelly bump is a deliberate pin change checked by the agreement test and the parity checks. A later release can change `at`, the node rotation or the box convention; the golden per pin catches it.
- **CI network:** GitHub Releases and raw.githubusercontent.com on a cache miss.

## Carried harvest from the retired unit (to promote at this slice's finalize, each confirmed here first)
- decision: the skelly-assets pin (tag, commit, manifest and pack digests in one pin file); where fetch, verify and read run on this line.
- decision: the assembly is skelly's 71 fittings plus the stowed spare as chassis kit, four road wheels separate, 1687.0 kg dry; an unfitted release site is dropped only when it names no skelly item.
- decision: mass, centre and inertia by skelly's `assembledVehicle` rule, golden-tested at the pin.
- decision: driving values from skelly's part `vehicle` blocks; only the lock, spring and drag are darg tuning that cites skelly's constants.
- learnings, language-free and to confirm: the export is an assembly keyed by `part` with a -90 degree body-node turn; no site `finish`; the 7 mm sag of the rolling radius; wheels overlap axle and brake boxes; Box3D drops a mass override when a shape is added with `updateBodyMass` true and keeps it when false (now through B's binding, with both controls); the pack is GNU tar with directory entries; read skelly and skelly-assets through `git fetch` and `origin/main`, never a stale checkout.
- backlog: ask skelly to move the lock, spring, damping and rest length into content; measure the 742 boxes on the chassis body.
