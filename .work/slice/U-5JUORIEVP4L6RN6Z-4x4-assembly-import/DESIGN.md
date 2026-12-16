# Design

Research against a real release, no Goose code. Figures come from throwaway scripts under
`/scratch/agent2/darg/s2-research/scripts/` (node, not darg code) run on the fetched files in
`/scratch/agent2/darg/s2-research/v0.19.0/`. Upstream's own `tools/vehicle-mass.mjs`, taken from the `v0.19.0` tag, was
run on the same files as the reference.

## Problem
The classic 4x4 is not one model: it is a placements file naming 77 sites, each a part with its own GLB and
`.model.json` sidecar. S4 needs, for a Box3D chassis body with four road-wheel bodies: shapes, one `MassData`
(mass, centre, inertia), and a wheel radius, all from the export (D-QK4BZOW25UVCVYZ7). S2 must also draw the
assembly. Goose has `binary` and `json` readers and gfx buffers, but no glTF loader, no hashing, no gunzip and no
process spawning.

## The pin

| | |
|---|---|
| release | `roobie/skelly-assets` tag `v0.19.0` (an annotated tag, object `d7c9e42d1b57590347dcf2a9ce21bc90b056d2e6`) |
| commit | `c371682caf56293d8bbe6c313b83dcf63e338826` ("Merge pull request #521 from roobie/release/v0.19.0") |
| released | 2026-12-12; `edge` is a moving pre-release and is never pinned |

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
  `at` (`vehicle-mass.mjs`: `at + (axis == x ? -c : c)`). The reflection flips triangle winding, so a drawn mirror
  needs the winding reversed and normal x negated.
- `stowed: { slot: item }`: kit seated in a slot of the part's sidecar `stowage.slots`. The classic 4x4 has one:
  `spare_wheel` (part `spare_wheel_wall_carrier_205r16`) holds `wheel_205r16`. The item's pose is the slot frame
  against the item's `stowage.seats[0]` frame (`tools/stowage.mjs`, `stowedPose`); for this wheel the seat position is
  the origin and the slot position is `[0.28125, 0, 0]`, so the spare's centre is `at + (0.28125, 0, 0)`.
- `rides`: the site moves with another site's motion (seat backs on seats, mirrors on doors); static pose ignores it.
- `swing: { clear: 1 }` and the sidecar `motion` (bonnet, doors, tailgates, seats, steering wheel: hinge, slide,
  turn) are animation facts. S2 draws the rest pose and ignores both; a site key outside the known set is an
  error, so a later release adding one is seen rather than dropped (`swing` is known and ignored on purpose).
- `finish`, `behind`: absent here. The loader refuses a site that has one, with a clear error, until a vehicle needs
  it (finishes map paint areas to `finishes.json` materials).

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

Inputs per placed part: `massKg`, `centreOfMass` and boxes from the sidecar, placed by `at` and `mirror`. Every
number below is from `mass.mjs`.

**Reference check.** Upstream's `vehicle-mass.mjs` (tag v0.19.0) on this release prints, for all sites plus the stowed
spare: total 1785.0 kg (338.2 kg of it declared axle ballast), centre 0.037 m along, front axle 869.0 kg, rear
916.0 kg, front share 48.7 %. The research script, which reimplements the rule (mass-weighted centres, mirrored in
x, axle lines from the axle sites' z, loads from moments about them), matches to the printed precision: 1785.0 kg,
z 0.037, 869.0 / 916.0, 48.7 %. The full 3-D centre is `[-0.016, 0.633, 0.037]`. 1785 kg is also the kerb weight the
upstream spec holds the car to (range 1749.1 to 1820.5 kg, front share 45.2 to 49.2 %), and the 78 weighed items
include the stowed spare wheel (26.6 kg) and its carrier (4.0 kg).

**Bodies for S4.** Four road wheels are separate bodies; everything else is one chassis body.

| body | mass | centre (x, y, z) m | notes |
|---|---|---|---|
| each road wheel | 26.6 kg | its site's `at`, centre of mass at the hub origin | spin inertia about the axle (x) 2.19 kg m2 from boxes (tyre and rim boxes, mass spread by volume), 1.96 from the mesh |
| four wheels together | 106.4 kg | (0, 0.368, 0.070) | |
| chassis, spare kept as rigid kit | 1678.6 kg | (-0.018, 0.650, 0.034) | the recommended body |
| chassis, spare wheel dropped (carrier kept) | 1652.0 kg | (-0.011, 0.640, 0.063) | the other reading of "spare excluded" |

Whole vehicle without the spare wheel (26.6 kg): 1758.4 kg, front 874.6 kg, rear 883.8 kg, front share 49.7 %. That
is above upstream's front-share range (49.2 %), which is a property of dropping the spare, not an error. Keeping the
spare as rigid kit reproduces the upstream 1785.0 kg and 48.7 % exactly, so this design reads "spare excluded" as
"not a wheel body": no joint, no spin, no tyre contact, but its mass and boxes stay on the chassis. This is a plan
reading the owner may want to confirm (open question 1).

**Inertia.** The export carries no inertia. Three methods were run on the same placed parts (diagonal of the tensor
about the body centre, kg m2, body axes x lateral, y up, z forward; chassis with the spare kept):

| method | Ixx (pitch) | Iyy (yaw) | Izz (roll) | off-diagonals (xy, xz, yz) |
|---|---|---|---|---|
| point masses at part centres | 2471 | 2382 | 234 | -2.1, 24.2, 4.8 |
| boxes: each part's mass spread over its collision boxes by box volume, re-centred on the exported part centre | 2994 | 3101 | 581 | -3.8, 25.3, 11.9 |
| GLB mesh: uniform density per part by signed-volume integral, same re-centring | 3015 | 3107 | 557 | -4.0, 24.9, 6.7 |

Point masses are 18 to 60 percent low and are not usable: parts are large relative to the body. The box method needs
only the sidecar, is deterministic and agrees with the independent mesh method to 0.7 %, 0.2 % and 4 % on the
diagonal. The mesh method is not adopted: the voxel meshes omit faces buried between touching solids, so their volume
differs from the manifest `volumeM3` by up to 25 % (battery 0.75, shell 0.83), and it needs the GLB reader in the
mass path. The method for S2:
1. Per part, spread `massKg` over its boxes in proportion to box volume (a box's own inertia is that of a cuboid).
2. Take the distribution's second moment about its own centroid, and keep that as the part's self moment; the part's
   position is the exported `centreOfMass`, so mass and centre stay exactly the export's.
3. Reflect mirrored parts in x (off-diagonals xy and xz change sign), place by `at`.
4. Sum by the parallel-axis rule about the aggregate centre; `MassData.inertia` is the tensor about the centre of
   mass, in body axes (Box3D `b3MassData`: "the inertia tensor about the shape center of mass"). Off-diagonals are
   kept, not dropped.

Known weakness: boxes of one part overlap and box volume exceeds true volume by up to 5.6 x for some parts, and
upstream's per-solid masses (`pieceMassKg`) are not exported, so a part's internal distribution is uniform-by-box. The
two axles carry 169.1 kg of ballast each that has no geometry. These bound the method's accuracy at a few percent on
inertia; this is acceptable for the first drive and is recorded as an approximation, with a backlog item to ask
upstream for per-part inertia in the export.

**Goose side.** The loader produces for S4: per body a list of box shapes (centre, half extents, no rotation: boxes
are axis-aligned in the body frame) created with `update_body_mass = false`, then `set_mass_data(body, MassData)`
last, because Box3D discards a mass override when a shape is added or removed. A box shape takes a `frame: Transform`
(`create_box_shape(b, def, half_extents, frame)`). The sites carry 758 boxes in all: 8 on the road wheels and 750
on the chassis, the spare carrier's 2 among them (752 with the spare wheel's own 2). Whether that many shapes is
affordable, or boxes should merge, is a measurement for S4.
A mirrored part reflects its boxes, which stay axis-aligned.

**Checks to test.** A pinned golden from the upstream tool, regenerated only when the pin moves: total 1785.0 kg,
centre z 0.037 m, axle loads 869.0 / 916.0 kg, front share 48.7 %, each within 0.1 kg and 1 mm; and per-site masses
equal to the manifest `massKg` (the manifest and the sidecars must agree: sum of sidecar `massKg` equals manifest
`massKg` for every model, which the tool also relies on).

## Wheel radius and road wheels

Deadvox derives a spinning part's radius as `rollingRadius = at.y - min(collision box min.y)`
(`skelly packages/engine/src/core/vehicleBlueprint.ts`), refusing a wheel whose collision does not reach below its
axle. For `wheel_205r16`: tyre box `x +-0.09375`, `y,z +-0.375` (width 0.1875 m, diameter 0.75 m), rim box `x
+-0.0625`, `y,z +-0.21875`; hub (origin of the model) is the centre of mass and the `hub` anchor. Sites sit at
y = 0.368, so the lowest point is 0.368 - 0.375 = -0.007 and the radius is **0.375 m**. The wheel centre is 7 mm
the radius's height above the ground (0.375): the placements encode the loaded ride height, so at the assembled
pose the tyre sags 7 mm into level ground, and a Box3D spawn at those coordinates starts with the tyre penetrating by
7 mm unless the suspension rest position takes it up. The true voxel tyre reaches 0.3865 m at its corners and the smooth tyre
0.371 m; the box-derived 0.375 is the export's own and is used for the wheel shape and for rolling speed.

Road-wheel sites: `front_wheel_near`, `front_wheel_far`, `rear_wheel_near`, `rear_wheel_far`, all `wheel_205r16`.
Near is x = -0.743 (right-hand side), far +0.743 (left); front axle z = +1.34, rear z = -1.2: wheelbase 2.54 m, track
1.486 m. The fifth wheel is the stowed spare (`spare_wheel/wheel`, derived from `stowed`), not a road wheel. The
site-to-role map (which are steered, driven, braked) is not in the export, so it is typed content in darg that names
sites; the loader does not guess from the part id.

Collision between wheels and chassis: the tyre and rim boxes of each wheel overlap chassis boxes of `front_axle` (8
in all), `rear_axle` (2) and `brakes` (2), by design (the hub sits in the axle end). The chassis must be
excluded from wheel contacts (shape filter or joint `collide_connected = false` and a group), or the wheels lock up at
spawn. Lowest chassis box: y = 0.185 (front axle casing), the ground clearance; chassis box extents x +-1.056 (with
mirrors), y 0.185 to 1.844, z -2.544 to 2.094.

## Gaps: what a wheel-joint car needs that the export does not carry

Source of each, "upstream" means added to skelly-assets (D-QK4BZOW25UVCVYZ7: a value the export lacks is added to the
export, not hand-written in darg), "tuning" means darg content under typed overrides.

| value | owner | why |
|---|---|---|
| which sites are road wheels, front steered, rear/front driven, braked | tuning (typed site map) | a role of a fitting, and skelly itself keeps `steered`/`driven`/`wheel` in game content, not in assets; the spare is excluded by being a `stowed` item |
| wheel axle direction and which way it spins | derived | x axis, from the sidecar frame and `hub` anchor; no value needed |
| steering lock angle, Ackermann | upstream | upstream's spec states 35 degree inner lock and an 11.3 m turning circle for this car, as comments; not exported. Until then, tuning with that figure cited |
| suspension rest length, travel (lower and upper limits), spring hertz, damping ratio | upstream | a live-axle car with named spring parts (`front_spring`, `rear_spring`, radius arms, panhard rod) has a real rate and travel; the geometry is drawn, the numbers are not exported. Tuning in the meantime, flagged as stand-in |
| suspension axis (frame A of the wheel joint) | derived | +y, straight up in the chassis frame, from the live axle |
| tyre friction, rolling resistance, restitution, contact material | tuning | surface and tyre grip is a game-side property per material pairing; the tyre has `materialId: rubber-black` only |
| wheel shape for contact | derived | a cylinder or round shape of radius 0.375 m and width 0.1875 m from the tyre box (boxes are not a rolling shape) |
| wheel spin inertia | derived | from the export (above); upstream per-part inertia would replace it |
| engine torque and power curve, idle and redline | upstream | the engine is a drawn V8 with a mass; not exported |
| gearbox and transfer ratios, final drive | upstream | exist only as authoring constants (LT95: 4.0691, 2.448, 1.5049, reverse 3.6643, transfer high 1.174, low 3.3206); not in a release |
| driveline layout (which axles driven, centre diff or locked) | upstream | the placed shafts show both axles driven; no declared layout |
| brake torque and balance | upstream | brakes drawn and weighed, no rating |
| maximum motor torque in joint terms, steering torque and stiffness (`maxSpinTorque`, `steeringHertz`, `maxSteeringTorque`) | tuning | solver-facing numbers with no real-world counterpart in the export |
| aerodynamic drag and downforce, body damping | tuning | not in the export, and not a property of the asset |
| centre of mass height change under load, fuel burn | tuning | `fuel` is a separate 59.7 kg site; draining it is a game rule |
| ground spawn height and safe spawn | tuning | from the assembled pose and the 7 mm sag above |

## Approach

1. A script outside Goose (the fetch step) downloads `manifest.json` and the pinned archives from the release, verifies
   sha256 against the pin file in the repo, and extracts into a cache keyed by digest. It never writes into the repo.
2. A Goose assembly loader reads `manifest.json` (json parse tree), resolves the vehicle's placements, reads each
   needed sidecar and GLB through a reader limited to the subset above, and returns, per site, a placed part: model
   id, transform (at, mirror, node rotation), mesh primitives with colours, mass, centre, boxes. Refusals name the
   file and the offending field.
3. A pure aggregation function returns, for a chosen site partition, mass, centre, inertia and the box list. It is
   CPU-only and tested headless against the golden figures.
4. Drawing: for each site, upload positions and normals once per distinct model and primitive, draw per site with the
   site's transform; mirrored sites reverse winding. `baseColorFactor` is linear; `BLEND` primitives are drawn after
   opaque ones. The orbit view and lavapipe smoke test follow the S1 render contract.

Asset facts come from the export; role and tuning content is darg's.

## Alternatives considered
- Aggregate with point masses at part centres: rejected, 18 to 60 percent low on inertia.
- Aggregate inertia from GLB meshes: rejected, the meshes omit buried faces (volume off by up to 25 %) and it puts the
  GLB reader in the physics path. Kept as the independent cross-check, within 0.2 to 4 % of the box method.
- Use the smooth pack: same GLB subset and same sidecars, half the size, true round tyre; rejected for now because
  sidecar collision and mass are keyed to the voxel files (the smooth entry says so), so using it adds a second pack
  to pin for no physical gain. Revisit when drawing quality matters.
- Drop the spare entirely: gives 1758.4 kg and front share 49.7 % (out of upstream's range); kept as rigid kit
  instead (open question 1).
- Pin `edge`: rejected, it moves.
- Ignore the node rotation because "the frame is already +z": rejected, the rotation is in every body node and the
  sidecar is in the rotated frame.

## Risks & open questions
- Open question 1 (owner): confirm "spare excluded" means not a wheel body, with mass and boxes kept on the chassis
  (reproduces upstream's 1785.0 kg and 48.7 %), against removing the spare's mass (1758.4 kg, 49.7 %).
- Open question 2 (owner): inertia from the box distribution is an approximation; accept it for milestone 1, or ask
  upstream for per-part inertia in the export first (D-QK4BZOW25UVCVYZ7 would then read the export, as it does for
  mass and centre).
- Open question 3 (owner): the first drive needs suspension, steering and drive numbers upstream does not export.
  Stand-in tuning content cited to upstream's comments (35 degrees, 11.3 m circle, LT95 ratios), or hold S4 until
  upstream adds them.
- About 750 box shapes on one dynamic body, thin slabs among them: contact cost and tunnelling of thin boxes at road speed
  are unmeasured. S4 or the wheel-joint fixture W must measure, and may need merging or pruning, which would not
  change mass data.
- The tag is annotated and the release's `targetCommitish` says `main`; the commit is therefore pinned explicitly, and
  the digest is the real identity.
- Licence: the assets are CC-BY-NC-SA-4.0; the fetch cache and any CI artifact must stay out of the repo and carry the
  manifest credits when published (D-JO7PNQYUUANSDMVD). CI needs network to GitHub Releases, or a cached archive by digest.
- The review (finding 1) said each site carries a `model`; it is `part`. It also lists finishes as part of the
  classic 4x4; here no site has a `finish`. Finding 2 and 3 hold as stated: the export has no inertia, and the road
  wheels are the four `wheel_205r16` sites, radius derived as above.
- A later release can change `at`, the node rotation or the box convention; a single golden test per pin catches it.
