# Design

Research against real releases, no Goose code. Figures come from throwaway node scripts, never darg code:
- `/scratch/agent2/darg/s2-research/scripts/` on the fetched release `/scratch/agent2/darg/s2-research/v0.19.0/`, with
  skelly-assets' own `tools/vehicle-mass.mjs` (tag `v0.19.0`) as the reference for the export;
- `/scratch/agent2/darg/U-5JUORIEVP4L6RN6Z-skelly/` (`inertia.mjs`, `inertia2.mjs`) on skelly's `origin/main`
  (`2fef84e1f1f1b199e4f4ebc94c8db9ffcfde8fa5`, 2026-12-16), read through git.

Two sources, one car. skelly-assets' release holds the shape: models, collision, mass, centre and the placements.
skelly holds the driving: which part steers, drives and brakes, and every rating (`packages/mods/skelly.ground-vehicles`).
An earlier pass read only the release and wrongly found the driving values missing; skelly's weeks-old local checkout
had hidden them.

## Problem
The classic 4x4 is not one model: it is a placements file naming 77 sites, each a part with its own GLB and
`.model.json` sidecar. S4 needs, for a Box3D chassis body with four road-wheel bodies: shapes, one `MassData`
(mass, centre, inertia), a wheel radius, and the driving values, all from the pinned sources (D-QK4BZOW25UVCVYZ7). S2
must also draw the assembly. Goose has `binary` and `json` readers and gfx buffers, but no glTF loader, no hashing, no
gunzip and no process spawning.

## The pins

### skelly-assets release (shape)

| | |
|---|---|
| release | `roobie/skelly-assets` tag `v0.19.0` (an annotated tag, object `d7c9e42d1b57590347dcf2a9ce21bc90b056d2e6`) |
| commit | `c371682caf56293d8bbe6c313b83dcf63e338826` ("Merge pull request #521 from roobie/release/v0.19.0") |
| released | 2026-12-12; `edge` is a moving pre-release and is never pinned |

`v0.19.0` is still the newest tag. skelly-assets' `main` is 233 commits past it (opening contracts, wheel kits); the
release is what skelly pins, so main is not a source.

Files fetched, sha256 verified against the digests GitHub lists for the assets (they agree):

| file | bytes | sha256 | role |
|---|---|---|---|
| `manifest.json` | 4597965 | `bf36ab058de4776528a20c3be7720a5a090bad9de0639c151ee3e92a79cd6a77` | file authority: vehicle id to placements path, model id to pack, path and `massKg`, pack `dependsOn` |
| `skelly.ground-vehicles.tar.gz` | 6682292 | `b0572dd8a4a54a39e848a8435aa22146c5ab4a5620f0090f51d74c8185ef181f` | the one pack holding every part of the classic 4x4 |
| `skelly.ground-vehicles.smooth.tar.gz` | 3454385 | `902a02af9ea5af489686874ca0d818c48bafb6873fe2bd92a423c26c95fce3d5` | optional: same ids drawn as authored meshes; GLBs only, no sidecars |
| `finishes.json` | 160588 | `fa9551409d5c92873ddf4d1eb7569283dd6d92028b08dbd5afffad42f04c9d54` | only needed when a site has a `finish`; the classic 4x4 has none, so not pinned |

Facts that shape the fetch step:
- The manifest holds no per-file hashes, and archive digests are not in the manifest. The only integrity anchors are
  the archive digests, so darg's pin file carries `tag`, `commit` and the sha256 of the manifest and of each archive.
- The pack `skelly.ground-vehicles` declares `dependsOn` seven packs (containers, hand-tools, household, machinery,
  medicine, melee, structures), but none of the 62 models the classic 4x4 names lives in them. A generic loader
  resolves the closure from the placements' model ids through the manifest, not from `dependsOn`; for this vehicle
  the closure is the one pack. Fetching the declared dependencies would cost megabytes for nothing.
- Needed from the archive: 1 placements file, 62 GLBs (877,348 bytes) and 62 sidecars (165,989 bytes). The archive
  holds 3649 files (1770 GLBs, 1770 sidecars, 113 placements).
- Goose cannot hash, gunzip or run processes (`os` has file reads, `env` and `args`, no spawn). Fetch, verify and
  extract is a script step outside Goose, into a cache keyed by the archive digest, extracted under
  `<cache>/<digest>/<packId>/`; the loader then reads plain files. The archive's tar entries all start with
  `<packId>/`, so extracting side by side gives the tree every manifest path is relative to.

### skelly vehicle content (driving)

skelly's classic 4x4 is authored in `packages/mods/skelly.ground-vehicles/vehicles.jsonnet` (with `vehicles.libsonnet`)
and compiled to the checked-in `vehicles.json` (`tools/jsonnet/outputs.json` maps the one to the other; a zero-drift
check keeps them equal). The jsonnet imports the release's placements and sidecars from its submodule
`packages/skelly-assets`, whose gitlink is `c371682c`, the same `v0.19.0`. skelly's own pin file
`tools/skelly-assets/release.json` carries the tag, commit and the same sha256 for every asset, and its
`assertGitlinkMatchesRelease` refuses a submodule that disagrees. So skelly already ties its content to one release, and
at its current main that release is darg's.

`vehicles.json` (1,105,389 bytes, sha256 `4a29863bb6f3a999d5f379dcb423fe4c6734a28b8665519bd082cb7d210d8080`, last
changed at skelly commit `16e2389d`, 2026-12-13) holds four things: `items` (every vehicle part's `vehicle` block: the
ratings below), `models` (each part's `parts`: massKg, centreOfMass, collision), `vehicleBlueprints` (the 12 builds,
with `classic_4x4` at 71 fittings) and `finishes`. Checked against the release: for all 56 parts of the 4x4 that
`vehicles.json` carries, `parts` equals the sidecar's exactly (compared canonically; only key order differs), and every
blueprint fitting's `part`, `at` and `mirror` equals its placements site. The 6 sites missing are the liquids
(fuel, engine oil, gear oil, two axle oils, coolant, 98.0 kg), which skelly leaves to vessel contents.

The proposal is in Harvest (decision line on the source pin); in short: pin skelly by commit and the sha256 of
`vehicles.json` and of `release.json` at that commit, fetch both by raw URL at the commit, and refuse a fetch whose
`release.json` names a release other than darg's.

## What the release holds for the classic 4x4

`manifest.vehicles[id=classic_4x4]` gives `path: vehicles/classic_4x4.placements.json` (sha256
`93c4b60c9d376eb1fc67769be6b1caca55d617ad0cac0eed19b20efffd4fb2d5`, 11,732 bytes) and credits (CC-BY-NC-SA-4.0).
The built file is `{ "sites": [...] }` only. The source's `forward`, `overlaps`, `tags` and `title` do not survive to
the release; the frame is already +z forward, +y up, +x the model's left (-x its right), so no axis turn
(`skelly-assets docs/decisions/0002-model-frame.md`).

A site is `{ id, part, at: [x,y,z], mirror?, rides?, stowed?, swing? }`. The site's model key is `part`, not `model`.
Counts: 77 sites, 62 distinct models, 14 mirrored far-side twins, 5 `rides`, 12 `swing`, 1 `stowed`, 0 `finish`,
0 `behind`, 32 non-zero `at` (the other 45 sit at the origin because their model is already drawn in the vehicle frame).

- `mirror: true`: the far-side twin of a near-side site, reflected across x. The site's `at` is already on the far
  side (`front_wheel_far` at x=+0.743, near at -0.743); the model's centre and boxes are reflected in x and added to
  `at` (skelly's `place`: `mirror ? at[0] - x : at[0] + x`). The reflection flips triangle winding, so a drawn mirror
  needs the winding reversed and normal x negated.
- `stowed: { slot: item }`: kit seated in a slot of the part's sidecar `stowage.slots`. The classic 4x4 has one:
  `spare_wheel` (part `spare_wheel_wall_carrier_205r16`) holds `wheel_205r16`. skelly's `seatedPose` mates the item's
  seat frame to the slot frame: for this wheel a half turn about up with the translation equal to the slot position, so
  the spare's centre is `at + (0.28125, 0, 0)`; its boxes are symmetric about their origin, so the turn does not move
  them. skelly's blueprint repeats the load-out as `stowed: { spare_wheel: { wheel: 'wheel_205r16' } }`.
- `rides`: the site moves with another site's motion (seat backs on seats, mirrors on doors); static pose ignores it.
- `swing: { clear: 1 }` and the sidecar `motion` (bonnet, doors, tailgates, seats, steering wheel: hinge, slide,
  turn) are animation facts. S2 draws the rest pose and ignores both; a site key outside the known set is an
  error, so a later release adding one is seen rather than dropped (`swing` is known and ignored on purpose).
- `finish`, `behind`: absent in the release's sites (skelly's blueprint adds `finish: paint-sand` to each fitting as its
  own authoring). The loader refuses a placements site that has one, with a clear error, until a vehicle needs it.

Sidecar `things/<id>.model.json`: `{ id, file, parts, anchors, motion?, paintable?, stowage? }`. `parts` is a map;
all 62 models here have exactly one part, `body`: `{ node: "body:compound", massKg, centreOfMass: [x,y,z],
collision: [ { min, max }... ], voxelGrain, ballast? }`. Everything is in the model frame, metres, and equals the
GLB's frame after the body node's transform (below): the union of each model's collision boxes and its mesh bounds
agree to under 1 mm for all 62 models. `ballast: { kg, weighedKg, decision }` appears on the two axles
(169.1 kg each, `D-3GWOZFJJJO4ZJNNQ` upstream: kerb weight less what parts weigh, half per axle); `massKg` already
includes it. Collision is one axis-aligned box per authored solid, snapped to the voxel grain (0.03125 m, finer for
a few small parts); there is no hull, no cylinder and no per-solid mass. Boxes are thin slabs and posts, not solid
blocks (the shell is 184 boxes), so the shape fidelity is good but the count is large (below).

## The GLB subset to support

Surveyed over all 62 voxel GLBs and the 62 smooth GLBs (`inspect.mjs`); both are the same subset.

- Container: glTF 2.0, magic `glTF`, version 2, header length equal to file length, exactly two chunks `JSON` then
  `BIN\0`, one buffer with no `uri` (the BIN chunk). JSON chunk is UTF-8 text.
- Top-level keys used: `asset` (`version`, `generator`), `extensionsUsed` (7 files), `scene`, `scenes` (one, with
  root node 0), `nodes`, `meshes`, `materials`, `accessors`, `bufferViews`, `buffers`. None of: textures, images,
  samplers, animations, skins, cameras, lights, sparse accessors, normalized integers, KHR_texture_transform,
  `extensionsRequired`.
- Nodes: a root (identity, `extras.thing`: `assembly`, `unit: "u"`, `metresPerUnit: 1`, `portFrameUnit`,
  `materialCount`), one `body:compound` node with `translation` (always 0,0,0) and `rotation` and no scale or matrix,
  and, in two models only, an empty `<part>.stow` port child with `extras.port` (ignored: the sidecar's `stowage`
  is the authority). The body node's rotation is the same in all 62: quaternion `(0, -0.7071, 0, 0.7071)`, a -90
  degree turn about y. The mesh is authored along x and this turn puts it in the model frame, so it must be applied
  or every part lies 90 degrees off its sidecar.
- Meshes: one mesh per file, 1 to 8 primitives, all `mode: 4` (triangles), attributes exactly `POSITION` and
  `NORMAL`, `indices` present. Primitive `extras`: `voxelGrain` (voxel files only), `solids`, `material`, `slot`.
- Accessors: only `VEC3` float (5126) for position and normal, `SCALAR` unsigned int (5125) for indices. Indices are
  always 32-bit. `min`/`max` only on positions. Buffer views have `target` 34962 or 34963 and no `byteStride`
  (tightly packed). Normals are flat per face; vertices are not shared across faces (verts = 2 x triangles).
- Materials: `pbrMetallicRoughness` with `baseColorFactor` (linear RGBA), `metallicFactor`, `roughnessFactor`;
  `alphaMode` is absent (OPAQUE) or `BLEND` (glass, alpha 0.35); `doubleSided` never; no textures. Extension
  `KHR_materials_sheen` on 7 files (`sheenColorFactor`, `sheenRoughnessFactor`; cloth and rubber). `extras`:
  `materialId`, `colourMultiplier`, `paintable` (6 files, paint areas), `fabric` (7). All may be ignored by a
  base-colour renderer; sheen is an optional extension and is not in `extensionsRequired`.
- Whole vehicle, instanced per site: 62 models, 146 primitives, 23,240 vertices and 11,620 triangles in the file
  total across the 62 distinct files (the biggest model: 4,280 vertices), 877 kB of GLB.
- Not seen and refused with a named error: any extension in `extensionsRequired`, sparse accessors, `byteStride`,
  16-bit or 8-bit indices, non-triangle modes, a `matrix` or `scale` on a node, more than one buffer or a buffer
  `uri`, skin or morph attributes (`JOINTS_0`, `targets`; present in skelly-assets for mobs, not vehicles).
  Malformed input to test: bad magic or version, length mismatch, chunk past end of file, missing BIN, accessor or
  bufferView beyond its buffer, an index at or past the vertex count, a triangle count that is not a multiple of 3,
  a non-finite float, a missing required attribute.

## Aggregation: mass, centre and inertia

darg follows skelly's own rule, which is the physical authority for the build (`vehicleBlueprint.ts`,
`assembledVehicle`, reached through `vehicleProjection.ts`, `assembledBuild`). Inputs per placed part: `massKg`,
`centreOfMass` and boxes (the sidecar, equal to skelly's `models`), placed by `at` and `mirror`.

**The set.** skelly's 4x4 is the blueprint's 71 fittings plus the spare wheel stowed in its carrier. The six liquid sites
are out: a tank leaves the factory empty and its fuel is vessel contents, not part mass. So skelly's classic 4x4 weighs
**1687.0 kg**, centre `(-0.023, 0.641, 0.083)`, not the 1785.0 kg kerb weight the release's own tool prints with all 77
sites (that figure is 98.0 kg of fluids heavier, front share 48.7 %). With four road wheels separate, as S4 builds it:

| body | mass | centre (x, y, z) m | inertia diag (Ixx pitch, Iyy yaw, Izz roll) kg m2 |
|---|---|---|---|
| each road wheel | 26.6 kg | its site's `at` (centre of mass at the hub origin) | see below |
| four wheels together | 106.4 kg | (0, 0.368, 0.070) | |
| chassis, spare kept as rigid kit | 1580.6 kg | (-0.025, 0.659, 0.084) | 2879, 2972, 582 |
| whole build, wheels rigid (skelly's `inertiaDiagonal`) | 1687.0 kg | (-0.023, 0.641, 0.083) | 3068, 3206, 655 |

The owner's answer fixes the spare: it keeps its mass and collision on the chassis and only four wheels roll. (Dropping
it would give 1660.4 kg whole and 2973, 3117, 639; not used.)

**How skelly computes inertia.** Each body (a fitting, or a stowed item) spreads its `massKg` over its own collision
boxes in proportion to box volume. Each box then adds its cuboid inertia `m/12 (b^2 + c^2)` about its own centre plus the
parallel-axis term `m (d_b^2 + d_c^2)` for the box centre's offset `d` from the build's centre of mass. A body with no
boxes counts as a point mass at its centre. The result is the diagonal only, about the centre of mass, in vehicle axes
(x lateral, y up, z forward). The build's centre of mass is the mass-weighted mean of the parts' exported centres. skelly
documents it as `inertiaDiagonal` ("stowed kit included") and the drive spike hands it straight to the rigid body.
`assembledVehicle(id, fittings, stowed)` takes any subset of fittings, so the chassis-only figure above is the same
function with the wheels taken off. `massProperties.ts` is the voxel path of actors and is not used for vehicles.

**The comparison**, on the set DESIGN used before (all 77 sites, spare kept, no road wheels, 1678.6 kg), diagonal in kg m2:

| method | Ixx | Iyy | Izz |
|---|---|---|---|
| boxes, re-centred on each part's exported centre (this design, before) | 2994 | 3101 | 581 |
| boxes, skelly's rule | 3161 | 3254 | 592 |
| GLB mesh, uniform density, same re-centring | 3015 | 3107 | 557 |
| point masses at part centres | 2471 | 2382 | 234 |

skelly's figure is 5.6, 4.9 and 1.9 % above the re-centred boxes and 4.8, 4.7 and 6.3 % above the mesh integral. The
difference is that skelly puts each box's share at the box's own centre rather than shifting the part's distribution
onto the exported centre of mass, so a part whose boxes are not balanced on its centre of mass adds a little extra
spread. Neither variant is clearly the more right: the three methods agree to a few percent, which is the limit of
uniform-by-box-volume (boxes of one part overlap, box volume exceeds true volume by up to 5.6 x for some parts, the two
axles carry 169.1 kg of ballast with no geometry). The off-diagonals the earlier method kept (xy -3.8, xz 25.3, yz 11.9
kg m2) are under 1 % of the diagonal, so skelly's diagonal-only tensor loses nothing that matters.

**Recommendation: darg uses skelly's rule and its figure.** It is the default under D-QK4BZOW25UVCVYZ7 (one physical
authority, no second copy), it is not clearly worse, and matching it means the 4x4 in darg weighs and turns like the car
its owner already drives in skelly, so tuning carries over. The point-mass and mesh methods stay rejected. The rule is
about thirty lines, so darg implements it in Goose (a pure function over the placed parts) and tests it against a golden:
the figures above, produced by running skelly's real `assembledBuild` at the pinned commit once, regenerated only when
a pin moves.

**Wheel inertia.** skelly's contact model does not read the export for it: a wheel is a solid disc, `m r^2 / 2`
= 26.6 x 0.375^2 / 2 = 1.870 kg m2 about the axle (`raycastModel.ts`, `wheelInertias`). darg uses that for the spin axis
and the disc's transverse inertia `m (3 r^2 + w^2) / 12` = 1.013 kg m2 (r 0.375 m, w 0.1875 m, both from the tyre box) for the other two.
The export's boxes would give 2.19 and the mesh 1.96; the spread is in the noise next to the engine's drive.

**Goose side.** The loader produces for S4: per body a list of box shapes (centre, half extents, no rotation: boxes
are axis-aligned in the body frame) created with `update_body_mass = false`, then `set_mass_data(body, MassData)`
last, because Box3D discards a mass override when a shape is added or removed. `MassData.inertia` is about the centre of
mass. A box shape takes a `frame: Transform` (`create_box_shape(b, def, half_extents, frame)`). The chassis carries
742 boxes (740 on the 67 fittings that are not road wheels, plus the spare wheel's 2; the four road wheels carry 8
more). Whether that many shapes is affordable or boxes should merge is a measurement for S4. A mirrored part reflects
its boxes, which stay axis-aligned.

**Checks to test.** A golden per pin from skelly's code: whole 1687.0 kg, centre `(-0.023, 0.641, 0.083)`, inertia
3068 / 3206 / 655; chassis 1580.6 kg, centre `(-0.025, 0.659, 0.084)`, inertia 2879 / 2972 / 582; each within 0.1 kg,
1 mm and 0.5 %. Per-site masses equal the manifest `massKg`, and the pin parity checks below.

## Wheel radius and road wheels

skelly derives a spinning part's radius as `rollingRadius = at.y - min(collision box min.y)`
(`packages/engine/src/core/vehicleBlueprint.ts`), refusing a wheel whose collision does not reach below its axle. For
`wheel_205r16`: tyre box `x +-0.09375`, `y,z +-0.375` (width 0.1875 m, diameter 0.75 m), rim box `x
+-0.0625`, `y,z +-0.21875`; hub (origin of the model) is the centre of mass and the `hub` anchor. Sites sit at
y = 0.368, so the lowest point is 0.368 - 0.375 = -0.007 and the radius is **0.375 m**. The wheel centre is 7 mm
below the radius's height above the ground (0.375): the placements encode the loaded ride height, so at the assembled
pose the tyre sags 7 mm into level ground, and a Box3D spawn at those coordinates starts with the tyre penetrating by
7 mm unless the suspension rest position takes it up. The true voxel tyre reaches 0.3865 m at its corners and the smooth tyre
0.371 m; the box-derived 0.375 is the export's own and is used for the wheel shape and for rolling speed.

Road-wheel sites: `front_wheel_near`, `front_wheel_far`, `rear_wheel_near`, `rear_wheel_far`, all `wheel_205r16`.
Near is x = -0.743 (right-hand side), far +0.743 (left); front axle z = +1.34, rear z = -1.2: wheelbase 2.54 m, track
1.486 m. Their role is not guessed from part ids and not authored in darg: skelly's blueprint marks them `spin: true`,
rests them on `front_axle` and `rear_axle`, and the axle parts' capabilities and links carry steered, driven and
braked (next section). The fifth wheel is the stowed spare (`spare_wheel/wheel`, derived from `stowed`), carrying no
`spin`, so it is not a road wheel.

Collision between wheels and chassis: the tyre and rim boxes of each wheel overlap chassis boxes of `front_axle` (8
in all), `rear_axle` (2) and `brakes` (2), by design (the hub sits in the axle end). The chassis must be
excluded from wheel contacts (shape filter or joint `collide_connected = false` and a group), or the wheels lock up at
spawn. skelly does the same (`jointedModel.ts`: wheels in a collision group of their own, joint contacts off). Lowest
chassis box: y = 0.185 (front axle casing), the ground clearance; chassis box extents x +-1.056 (with mirrors), y 0.185
to 1.844, z -2.544 to 2.094.

## Driving values: where skelly holds each, and what is still missing

All values are in `vehicles.json` (part `vehicle` blocks, schema `packages/engine/src/core/schema/items.ts` lines 830
to 1220) unless the source column names code. "Part" is the skelly item id. A role follows the support chain: a wheel
is steered if a part with capability `steered` is on its chain, braked by the `brake` of the part it rests on, driven
if drive links reach it from the engine through a part with a `finalDrive`.

| value | skelly source | classic 4x4 value | how skelly derives anything from it |
|---|---|---|---|
| steered wheels | capability `steered` on `classic_4x4_front_axle`; the wheels rest on `front_axle` (`carModel.ts`, `resting`) | `front_wheel_near`, `front_wheel_far` | wheel takes the role down its chain |
| spinning wheels | blueprint fitting `spin: true` | the four road wheels (not the stowed spare) | |
| driven wheels | blueprint `drive` links: engine, gearbox, transfer case, `prop_shaft` (rear output) and `front_prop_shaft` (front output), axles | all four; transfer case `split` 0.5 front / 0.5 rear, `coupled: true` (no centre diff, front and rear turn together) | `drivePlanOf`: one leg per part with a `finalDrive`, each leg's share of the gearbox output |
| steering lock | not content: `MAX_STEER_RADIANS = 0.5` in the debug spike's `contactModel.ts`, a constant for every car | 0.5 rad (28.6 deg) on the centreline wheel at full lock | `steeringOf` (`vehicleSteering.ts`): Ackermann about a turn centre on the line of the unsteered axle, so the inner wheel turns more; the lock applies to the tangent of the centre-line wheel |
| suspension kind, travel | `suspension` on both axles: `{ kind: 'solid', articulationMetres: 0.4, springTrackMetres: 1 }` | live axle both ends: one beam, its ends may differ by 0.4 m, springs 1 m apart (wheels 1.486 m) | `suspensionOf`: beam, `twistShare` from the spring and wheel spacing squared |
| anti-roll | `antiRoll` on both axles: 20000 N/m, damping 1000 N s/m | same both axles | stiffness per metre of difference in spring compression; scaled per unit mass in the model |
| spring rate, damping, rest length | not content: `RAYCAST_TUNING` in the spike's `raycastModel.ts`: `suspensionHz: 2`, `dampingRatio: 0.7`, `parkedLengthMetres: 0.15` | 2 Hz, ratio 0.7; sag `g / (2 pi 2)^2` = 0.062 m; rest length 0.212 m | spring stiffness per wheel = (2 pi f)^2 x its resting load share x the build's mass (about 67 kN/m a corner); shares from `staticLoadShares` (lever rule, floor 2 %) |
| engine | `classic_4x4_engine.vehicle.engine` | idle 700, redline 5200 rpm; torque curve (rpm, N m): (700, 280), (1800, 360), (3000, 400), (4200, 370), (5200, 290); closed-throttle braking 70 N m at redline, falling to nothing at idle; start 0.8 s; fuel gasoline | `curveAt` (held to its ends); peak at 3000 rpm is the launch rev |
| gearbox | `classic_4x4_gearbox.vehicle.gearbox` (the shared `gearboxInline`) | manual, ratios 2.9, 1.9, 1.4, 1.0, 0.8; reverse 2.6; shift leaves the drive open 0.25 s; the clutch may slip 1.5 s before stalling | the clutch works itself (`Powertrain`) |
| transfer case | `classic_4x4_transfer_case.vehicle` | `lowRange: 2.7213` (the LT230's 3.32 / 1.22; high range is direct), split and `coupled` as above | low range multiplies every leg's gearing |
| final drive | `finalDrive` on each axle | 3.5 front and rear | overall first gear, high range: 2.9 x 3.5 = 10.15; low range 27.6 |
| brake torque | `brake` on each axle | front 1800 N m at the pedal, no handbrake; rear 1700 N m at the pedal and 3400 N m handbrake, each shared evenly between the axle's two wheels: 900 front, 850 and 1700 rear | `brakesOf` (`vehicleBrakes.ts`): pedal fraction x torque, or the handbrake's, whichever holds harder |
| tyre and grip | `tyre` on `wheel_205r16`, the shared `allTerrain` family | longitudinal: friction 0.80, peak slip 0.14, relaxation 0.35 m; lateral: friction 0.75, peak slip 0.18, relaxation 0.35 m | a brush-style force growing with slip to the peak, friction as a multiple of load, combined in an ellipse (`vehicleTyres.ts`, `tyreForce`) |
| wheel radius, width, mass | the export: `rollingRadius` 0.375 m, width 0.1875 m, 26.6 kg | | |
| body drag and rolling resistance | not content: `RESISTANCE` in the spike's `driveline.ts`: Cd 0.45, air 1.2 kg/m3, rolling 0.015, frontal area from the boxes' span | | `dragDecel`, `rollingDecel` |

**What skelly still lacks** (decisions for S4 and W, tuning in darg until skelly adds it):
- A per-car steering lock; one spike constant stands for all cars. The release's comments state 35 degrees inner lock
  and an 11.3 m turning circle for this car, which are not content.
- Spring rate, damping and rest length per car: one spike constant set for all cars. The beam's travel
  (`articulationMetres`) is content; the spring is not, and no bump or droop stop for an independent corner.
- Engine and shaft inertia, flywheel, drivetrain loss, clutch torque capacity: "the engine's and the shafts' own inertia
  are not modelled" (`raycastModel.ts`). Wheel inertia is derived as a disc (above), not exported.
- Vertical tyre stiffness and restitution; the tyre model is a slip model, not Box3D's Coulomb friction.
- Body drag per car: one shared drag shape.

**What does not map one to one to Box3D wheel joints** (D-RVOUF5ERZNJVVNK6), a modelling choice rather than a data gap:
skelly's 4x4 has solid axles whose two wheels share a beam and an anti-roll bar, and a slip-based tyre. A wheel joint per
corner is independent. S4 starts with independent corners using the spring above and Coulomb friction 0.8 (the
tyre's longitudinal peak), and adds the anti-roll bar as a spring between the two corner joints if roll needs it. The
values to carry over are the ratios, torques, brakes, grip peaks and masses; the beam's articulation of 0.4 m is a
sanity bound on wheel travel.

## Approach

1. A script outside Goose (the fetch step) downloads the pinned files (release manifest and archives; skelly's
   `vehicles.json` and `release.json` at the pinned commit), verifies sha256 against the pin file in the repo, checks the
   two pins agree, and extracts into a cache keyed by digest. It never writes into the repo.
2. A Goose assembly loader reads `manifest.json` and `vehicles.json` (json parse tree), resolves the blueprint's fittings
   and the release placements for the same ids, reads each needed sidecar and GLB through a reader limited to the subset
   above, and returns, per fitting, a placed part: model id, transform (at, mirror, node rotation), mesh primitives with
   colours, mass, centre, boxes, and the role and rating fields from the part's `vehicle` block. Refusals name the file
   and the offending field. `vehicles.json` is read by a strict schema over the fields above; a field it does not know
   is an error, as with a site key.
3. A pure aggregation function returns, for a chosen fitting partition, mass, centre, inertia and the box list. It is
   CPU-only and tested headless against the golden figures.
4. A parity check at load: every part's `parts` in `vehicles.json` equals its sidecar (mass, centre, boxes), and every
   blueprint fitting's `part`, `at` and `mirror` equals the placements site of the same id. Disagreement refuses the load
   and names the part.
5. Drawing: for each site, upload positions and normals once per distinct model and primitive, draw per site with the
   site's transform; mirrored sites reverse winding. `baseColorFactor` is linear; `BLEND` primitives are drawn after
   opaque ones. The orbit view and lavapipe smoke test follow the S1 render contract.

Asset facts come from the export; role and rating content is skelly's; only what skelly lacks is darg's tuning.

## Alternatives considered
- Hand-write stand-in values (LT95 ratios, a 35 degree lock) in darg: rejected. skelly has the values; hand-written
  copies would drift from it (D-QK4BZOW25UVCVYZ7), and its generic gearbox (2.9, 1.9, 1.4, 1.0, 0.8) is not the LT95 anyway.
- Read only `vehicles.json`, dropping the sidecars: it carries the same masses, centres and boxes, but the GLBs still
  need the release, and the loader checking one against the other is what catches drift. Kept as two reads.
- Aggregate with the 77-site kerb weight of 1785.0 kg and re-centred box inertia (the earlier design): rejected for
  skelly's 71 fittings and its rule, so darg and skelly agree on the car.
- Point masses or GLB meshes for inertia: rejected (18 to 60 % low; the meshes omit buried faces, volume off by up to
  25 %, and put the GLB reader in the physics path). The mesh stays as the independent cross-check.
- Use the smooth pack: same GLB subset and same sidecars, half the size, true round tyre; rejected for now because
  sidecar collision and mass are keyed to the voxel files, so using it adds a second pack to pin for no physical gain.
- Pin `edge`, or skelly-assets or skelly `main`: rejected, they move.
- Ignore the node rotation because "the frame is already +z": rejected, the rotation is in every body node and the
  sidecar is in the rotated frame.

## Risks & open questions
- Open question 1 (owner): the 4x4 weighs 1687.0 kg dry in skelly (fluids are vessel contents), against the 1785.0 kg
  kerb weight with fluids. Recommended: skelly's figure, fuel a game rule if it is ever wanted. Answer wanted before the
  golden is written.
- Open question 2 (owner): `vehicles.json` embeds the sidecars' numbers (mass, centres, boxes) of CC-BY-NC-SA-4.0 assets
  inside a file skelly annotates EUPL-1.2. darg fetches it and never commits it, so nothing in this repo changes either
  way, but a published build that bundles it carries the release's credits (D-JO7PNQYUUANSDMVD). Say if the owner reads
  skelly's file as EUPL-only.
- The first drive needs a steering lock and a spring that skelly does not carry per car; S4 takes skelly's spike
  constants (0.5 rad, 2 Hz, 0.7) and cites them, and the owner may ask skelly to move them into content.
- About 750 box shapes on one dynamic body, thin slabs among them: contact cost and tunnelling of thin boxes at road speed
  are unmeasured. S4 or the wheel-joint fixture W must measure, and may need merging or pruning, which would not
  change mass data.
- The tag is annotated and the release's `targetCommitish` says `main`; the commit is therefore pinned explicitly, and
  the digest is the real identity.
- Licence: skelly is EUPL-1.2 (`REUSE.toml`, `LICENSES/EUPL-1.2.txt`, public repository); the assets are
  CC-BY-NC-SA-4.0. The fetch cache and any CI artifact stay out of the repo and carry the manifest credits when
  published (D-JO7PNQYUUANSDMVD). CI needs network to GitHub Releases and raw.githubusercontent.com, or a cached
  download by digest.
- skelly moves: its `main` carries the content at the pin only while `release.json` and the gitlink say `v0.19.0`. A
  skelly pin bump is a deliberate step checked by the fetch step's agreement test and the parity check.
- A later release can change `at`, the node rotation or the box convention; the golden per pin catches it.
