# Design

The C3 port of the Goose S2. What the Goose line found about the two sources (its DESIGN at `f390935^`, the pins,
the subset, skelly's rule, the driving table) holds and is not repeated here: this design says what changes on
this line and why, and where the pieces live. Goose tests read at `d4e4fb3` (src/tests/assembly_tests.goose,
glb_tests.goose, vehicle_tests.goose, showroom_tests.goose) supply the scenarios, bounds and reasons; pomar's S2
records (PLAN.md, Sources) supply what that line learnt doing the same thing.

## Problem
S4 needs the classic 4x4 as a chassis body and four wheel bodies with skelly's mass data, the export's wheel
radius and skelly's driving values; S3 needs a render contract that draws meshes of many colours, mirrored and
see-through; the owner needs to look at the car before it drives. The C3 line has S1's window, a lit-cube renderer
and its own strict JSON reader (src/sim/content.c3), B's Box3D binding (src/physics on `c3-b-box3d-binding`), and
the verified cache (mise-tasks/vehicle-sources). It has no glTF reader, no tar reader and no mesh drawing.

## What C3's standard library offers (c3c v0.8.7, lib/std)
| need | in std | used |
|---|---|---|
| gzip / inflate | `std::compression::gzip`, `inflate` | no: the game reads the extracted tree (below) |
| tar | none (zip only) | no reader written |
| sha256 | `std::hash::sha256`, streaming | no: the fetch is the one verifier (below) |
| JSON | `std::encoding::json` | no: it keeps the last of two equal keys silently; darg's `content` reader keeps every member and refuses a repeated key where a reader asks it to (below), and is reused |
| file reads, mmap | `std::io::file` | yes, app side only (src/app/files.c3) |
| spawn | `std::os::process` | no |

So C3 could do what Goose could not (hash, gunzip, spawn); the only gap is tar, which pomar wrote for itself. That
the language could verify is evidence for the evaluation, not a reason to verify twice.

## What the game reads from the cache
The game and the tests read the **extracted tree** of each pack entry and the cached documents by name, and do
not hash them again.
- The fetch already compares the tree with the archive byte for byte on every run, under the digest's lock, and
  every task that reads the sources depends on it (D-HPCNBJNQ2VAZGZYY). A second verifier in C3 would be a second
  copy of one rule; reading the archive instead would mean writing a tar reader (std has none) to gain no trust the
  fetch does not already give.
- Paths come from the pin file, never from a search: `<DARG_CACHE>/by-sha256/<digest>/<name>` for vehicles.json,
  release.json and manifest.json, and `<digest>/<pack>/…` for the pack. Each entry is a link swapped whole by
  rename; the reader resolves each entry's link once at start and reads every file through what it resolved, so a
  repair during a load cannot mix two versions (the replaced one survives until an explicit prune).
- The pack's layout is the packer's convention, enforced: a model's sidecar is `things/<id>.model.json`, its GLB
  the path the sidecar's `file` names, which must agree with the manifest's path (pomar D-TYZO6KTWMNTXDHV7).
- Where the cache is comes in as arguments (`--pins`, `--cache`) from the mise task for the showroom, and from
  `DARG_CACHE` for the sources tests; the windowed game reads no vehicle source until S4.
- Cue: `darg::sources` (src/sources, below) locates and reads; the readers take text and bytes.

## Where the pieces live
- **Pure readers on the simulation's side** (src/sim/vehicle/): `assembly` (placements, blueprint, sidecars,
  manifest, and the parity between them), `mass` (skelly's rule), `vehicle` (the typed vehicle), `vehicle_tuning`
  (cited stand-ins). S4's simulation consumes them, so they live where the boundary already holds them: text in,
  values out, no file.
- **The GLB reader** (src/model/glb.c3, `darg::model::glb`, a new shared source root): bytes in, meshes out. The
  simulation needs no mesh (physics uses the sidecar boxes), so the boundary list gains `darg::model` as forbidden
  to `src/sim`.
- **The chassis hand-off** (`darg::sim::chassis`, after W's boundary PR lets `src/sim` import `darg::physics`):
  attaches the assembly's boxes to a body it is given and sets the mass data; the world's lifetime is S3's.
- **The view side** (src/view): `colour` (sRGB to linear, exact transfer), `transform` (placements with mirror,
  normal matrix, front face), `scene` (the draw order), `orbit` (the showroom camera). Pure and tested headless.
- **Reading the cache** (src/sources, `darg::sources`, a non-GL root): the pin file, the entries' links resolved
  once, and the files read into memory. It is listed in the showroom's target and in `sources-tests`, never in
  `tests` and never in `src/sim`; it links no SDL or GL, so the cache tests need no window. The boundary already
  refuses the filesystem to the simulation, so nothing more is needed there.
- **GL shared by every windowed entry** (src/gl, listed in each windowed target, never in a test target): the window
  and context request, the encode check, mesh upload and the draw list. src/app keeps only the game's loop and its
  devices; src/showroom the showroom's; src/render_check the third small entry (as Goose's src/render_check.goose).
- **Build and checks for the new programs**: three windowed targets in project.json (`darg`, `showroom`,
  `render-check`). `mise-tasks/compile` already typechecks every target; `mise-tasks/build` builds and links all
  three; `mise-tasks/sdl3` builds the objects of each windowed target and checks the union of their undefined `SDL_`
  symbols against the minimum SDL3, and `mise-tasks/sdl3-test` gains a case of a symbol only the showroom calls; CI's
  windowed build links all three against the minimum SDL3. Each lands in the PR that adds the target (1 for
  `render-check`, 6 for `showroom`).
- **Tests**: `tests` stays file-free with fixtures embedded (`$embed`, src/tests/fixtures.c3); a second test
  target, `sources-tests` (`mise run test-sources`, depending on the fetch; sources src/sources and the readers),
  holds every test that reads the pinned cache, so `mise run test` still runs anywhere the compiler does. CI gains
  its step; it already has the network the fetch needs (the check runs `vehicle-sources-test`).

## The GLB subset reader
Goose's subset and refusals carry whole: GLB 2.0 with exactly JSON then BIN, one buffer without a uri, one mesh
of triangles with POSITION and NORMAL as f32 VEC3 and u32 indices, tightly packed views, materials with
`baseColorFactor` and OPAQUE or BLEND, no textures, no `extensionsRequired`, no sparse, skin or morph data, a body
node of translation and unit rotation only (no scale, no matrix), flat normals (each corner carries its triangle's
own unit normal, the export's `MeshBuilder.face`), no triangle wound against its normal. Pomar adds, and this line
takes: the body node is the one the sidecar names, not a constant; accessors aligned to their component size; the
BIN chunk at most three bytes past the buffer; the scene root and the mesh node's ancestors checked, since an
ancestor's transform would move the mesh off the sidecar's boxes.
- **Why strict**: a changed export becomes a named load error rather than a part drawn wrong.
- **Repeated keys**: `content`'s `Reader.member` returns the first of two equal keys, and only `only_keys` refuses a
  repeat, so a reader that skips `only_keys` would take one of two conflicting offsets silently. glTF objects may
  carry keys the reader tolerates and ignores (`extras`, `extensions`, `name`, `asset.generator`), so not every
  object can list its keys exhaustively; every object the GLB reader reads therefore goes through a repeated-key
  check of its own, the tolerated keys included. Tests repeat `byteOffset`, `byteLength`, `count`, `bufferView` and
  `indices` with conflicting values and require each refused by name.
- **Arithmetic**: C3 integers wrap rather than trap, so the order of checks is what holds each bound, as Goose's
  reader learnt. A JSON number arrives as a double from `content`; an integer key is refused unless it is whole,
  not negative, within a double's exact range (`content::MAX_EXACT_INTEGER`) and within the width of the integer it
  is narrowed to (u32 for counts and indices, usz for offsets), all before the narrowing. Each bound is then checked
  by subtraction or division before any sum or product is formed: an offset against the container's length less
  the span (`offset <= length - span`, after `span <= length`), a count against the length divided by the element
  size, an index against the vertex count. Tests hold the largest and smallest value of each key's width, a
  negative, a fraction and a value one past each bound.
- **Whole or nothing**: a model is read aside and handed over complete, so a refusal leaves nothing half-read.
- **Mirroring** happens at draw (the placement's reflection and the per-draw front face), not by copying a
  reflected twin: one upload per model and primitive serves both sides.
- Fixture: fixtures/triangle.gltf.json (already here) assembled into GLB bytes by the test; the refusal list is
  Goose's glb_tests (24 malformed variants and 19 bound and shape refusals) plus pomar's three.

## Assembly, skelly's rule and the golden
Kept as the Goose line built it (D-S67DLKNZNYBBPKGY, D-VI6GHHVTED4CSCEW, L-H2CW5SSIRP6KKUPV). The partitions, as
the golden holds them:

| partition | fittings | stowed | boxes |
|---|---|---|---|
| whole build | 71 | 1 (the spare) | 750 |
| chassis body | 67 (the 71 less the four road wheels) | 1 (the spare, rigid kit) | 742 |
| each road wheel | 1 | 0 | 2 (tyre, rim) |

Sites the blueprint does not fit dropped
only when they name no skelly item; each part's mass spread over its boxes by volume, cuboid plus parallel axis
about the build's centre, diagonal only; parity checked both ways (L-DQOAUKJRYRUWI3BL: each fact both sources
describe is read from both, and ids resolved by are unique at read).
- **Sums in f64**, handed to Box3D as f32. pomar saw f32 drift past 0.5 % over 742 boxes; the Goose line held its
  tolerance in f32, so the two lines disagree on how much f32 costs, and f64 settles it at no cost here.
- **Golden**: fixtures/classic_4x4_golden.json from tools/skelly-golden (skelly's own `assembledBuild` and
  `assembledVehicle` at the pin), embedded; tolerances Goose's (0.001 kg, 0.001 mm, 0.001 % of an inertia entry),
  so a 2 cm change to one box fails.
- **Parity refusals** run on the pinned documents mutated in memory, each anchor taken from the documents' own
  first fitting, its site and its model, as Goose's assembly_tests did, so the cases follow the pin.
- **Wheel radius** is skelly's rule on the placed collision (hub height less the lowest box), 0.375 m; wheel
  inertia is the solid disc (spin m r^2 / 2, transverse m (3 r^2 + w^2) / 12), which skelly does not export.

## The typed vehicle
Kept (D-IY3CWO2YAVLHSFOH): roles, ratios, torques, brakes, grip and suspension kind read from skelly's part
blocks, the drive walked down the blueprint's links as `carModelOf` does, every unknown key refused and the
non-driving ones set aside by name (pomar L-YI4F3AKFEY2U5T3F lists sound, drop and obstruction keys); the stand-ins
for skelly's code constants in content/vehicle_tuning.json (already here) carry `{ commit, file, symbol }`, the
commit held to the pin. The hand-made cart (fixtures/cart.json, already here) covers roles and the 18 refusals;
the 4x4 is checked against the golden's `driving` section. skelly's recursive walks are recursion here: C3 has no
rule against it, unlike Goose.

## Mass through B, set last
The chassis body gets its 742 boxes as offset box hulls, each created with the shape def's `updateBodyMass` off,
then `body_set_mass_data` with the assembly's figures. Why: Box3D recomputes from shapes whenever a shape is added
with the update on, so the order and the flag together decide what the body weighs (L-6JJLEMEGT4QHZDLX, pomar
L-TZDGHK2MIBRSVCAG).

Box3D stores and returns the mass data it is given whatever shapes the body holds (src/body.c at the pin), so a
read-back alone passes with no shape attached. The test therefore proves the shapes separately:
- **Count**: `b3Body_GetShapeCount` is the chassis partition's 742.
- **Placement**: for representative boxes chosen to be asymmetric (a mirrored far-side part, the stowed spare at
  its seat, the box farthest from the centre, a part off the centreline), the hull Box3D holds (`b3Shape_GetHull`,
  its points read through the hull's own offsets) spans the expected minimum and maximum corners. The expected
  corners are computed in the test from the sidecar's box, the site's `at` and its mirror, written out there and not
  through the assembly's placing code.
- **Mass from the shapes, independently**: a second body takes the same 742 hulls with the update on and each
  shape's density set to its part's mass over the part's total box volume, which is skelly's rule (mass by box
  volume, cuboid plus parallel axis) done by Box3D's own arithmetic. Box3D's centre for it is the mass-weighted
  centroid of the hulls, not skelly's centre (skelly averages the parts' exported centres, which a part's boxes need
  not balance on), so the three figures are held to different references:
  - its mass to the golden's chassis mass;
  - its centre to the box-mass centroid the test computes itself (each box's centre from the sidecar and the site,
    weighted by its share of its part's mass), not to the golden's centre;
  - its inertia, moved by the parallel-axis term from its own centre to the golden's centre (adding
    M(|d|²I − d dᵀ), d the offset between the centres), to the golden's diagonal.

  The centre and the inertia are within the golden's own tolerances. Box3D sums 742 shape masses in floats and misses
  the mass by 1.1e-6 of it (0.0017 kg against the golden's 0.001), where the same masses summed in doubles agree to
  4e-12, so the mass is held to the golden's 0.001 kg plus 2e-6 of itself for the float sum, and the doubles' sum to
  0.001 kg alone. A box left out, misplaced or of the wrong size moves these figures.
- **Read-back and order**: the first body, whose mass data was set last, reads back exactly the f32 mass data it was
  given, since Box3D stores what it is handed; those figures agree with the golden's chassis mass, centre and inertia
  within the golden's tolerances (the golden's centre is held here, where it was set); a control then adds one shape with
  the update on and shows the figures replaced.
- **Externs this adds to B's src/physics/calls.c3**, in PR 5: `b3MakeOffsetBoxHull`, `b3Body_GetShapeCount`,
  `b3Body_GetShapes`, `b3Shape_SetDensity`. `b3Shape_GetHull` and the layout test of a hull's point offset (the C header
  reaches the points through an inline function) are S3's, from S3's PR 3, so S2's PR 5 depends on S3's PR 3 for them
  and does not add them.
- The cache-reading parts run in `sources-tests`; a hand-made body of two offset boxes in `tests` covers the count,
  the hull corners, the flag and the order without the cache.
- It waits on W's first PR (the physics import boundary); the rest of S2 does not.

## The render contract's extension (owned here, S3 draws with it)
- **Meshes**: a model's primitives are uploaded once (positions, normals, u32 indices) and drawn per placement;
  the unit cube becomes one such mesh, so the course and the vehicle come to one path.
- **Colour**: one type, linear RGBA. glTF factors are linear already; the look's colours are picked on screen and
  decoded once at load by the exact sRGB transfer (`view::colour`), not in the shader, so no colour is decoded in
  two places. Alpha counts only for BLEND (pomar L-JFYXUXVXGNJUWVD2).
- **Placements with a mirror**: a placement is a pose, a scale and an optional reflection across the part's x.
  Normals go through the inverse transpose of the model matrix, computed on the CPU; the front face is set per draw
  from the sign of the determinant, so a far-side part is not drawn inside out. Tested on the screen, by a projected
  triangle's signed area, so the test agrees with GL's rule and not with the code under test.
- **Blending**: opaque draws first; see-through ones after, without writing depth, farthest first by the mesh's
  placed centre (its bounds' centre through the placement), ties broken by draw order so the sort is stable. A
  model's primitives share one placement, so sorting by placement origin cannot order its panes
  (D-YWWE2DED6BWR7HIY).

## One verified sRGB encode
**What is held, whatever does it** (criterion 6): light and blending are linear, the frame is encoded to sRGB
exactly once, the renderer verifies at start that the path it draws through does that encode and refuses to start
otherwise, and the render check's two overlapping half-opaque panes read sRGB (188, 0, 137) within 2. A double
encode, a missing encode or blending in sRGB all miss that ((127, 0, 64) blended in sRGB). Which GL path does the
encode is the slice's decision record (D-YWWE2DED6BWR7HIY asks for it); the criterion does not change with it.

**The path proposed**: the window's default framebuffer, requested sRGB-capable
(`SDL_GL_FRAMEBUFFER_SRGB_CAPABLE`), with `GL_FRAMEBUFFER_SRGB` enabled; the shader writes linear light, GL encodes
on write and blends in linear. Its start check reads the back buffer's `GL_FRAMEBUFFER_ATTACHMENT_COLOR_ENCODING`
and requires `GL_SRGB`, logging it beside GL_VERSION.
- **Why not pomar's half-float frame** (D-PLQFWLXNSOCVDPO6): pomar chose it because its binding had no query to
  confirm the grant. C3's vendored GL binding has `getFramebufferAttachmentParameteriv` and `checkFramebufferStatus`,
  so the grant can be checked, and the sRGB frame needs no second target, no resize handling and no full-screen
  pass, which costs a measurable share of a frame under llvmpipe (L-TT4KOVHUOS4ALAVL).
- **The other path**, if the grant fails: pomar's linear half-float target and one encode pass into a plain window
  framebuffer, its start check `checkFramebufferStatus` complete on an `RGBA16F` attachment and the window's encoding
  `GL_LINEAR` with `GL_FRAMEBUFFER_SRGB` off. It meets the same criterion. The renderer carries one path, never both,
  so neither is an untested fallback.
- **Evidence, and what it gates**:
  - Mesa llvmpipe under Xvfb, on this host and in CI: the start check's line and the panes. This gates PR 1, which
    merges on whichever path these grant; if Mesa under Xvfb refuses the sRGB grant, PR 1 takes the half-float
    path.
  - The owner's own GPU and display: **the owner's to give**, from `render-check` run natively there, without
    `LIBGL_ALWAYS_SOFTWARE` or Xvfb: its start line naming GL_VERSION and the encoding, and its pane result (the
    panes' bytes and pass or fail against (188, 0, 137) within 2). The encoding line alone shows the framebuffer's
    format, not the pixels or the blending, so the pane result is what meets the criterion. Asked on a later dert
    sheet beside PR 6's showroom shots, not on c3-s2-showroom. It does not gate PR 1; it gates the slice's close and
    the decision record. If the owner's GPU refuses the grant, render-check and the game refuse to start there with
    the reason; before the slice closes the renderer moves to the half-float path, a change inside src/gl that CI then
    exercises, and the owner reruns render-check natively on that final path, whose passing result is the evidence;
    the record states the refusal as its reason.
- **Capture**: `save_bmp` reads the back buffer with `GL_FRAMEBUFFER_SRGB` off, since whether a read converts is a
  driver's reading of the spec; the panes' bytes are what prove it.
- S1's shader-side encode (`toSrgb` in src/app/render.c3) and its disabled sRGB go, as blending after the shader
  happens in whatever the framebuffer holds.

## GL smoke under Mesa's software driver
`mise run smoke` (S1's, Xvfb and `LIBGL_ALWAYS_SOFTWARE`) grows to run the showroom and `render-check` beside the
game. Each entry prints GL_VERSION and the framebuffer's encoding at start, and the smoke requires both, as Mesa
gives a newer context than asked (L-TT4KOVHUOS4ALAVL). Each capture is a BMP turned to PNG under DARG_OUT, never
uploaded (D-P4AFTHHRZTOZCRY4). Frame times under llvmpipe are noted only as floors.

**The showroom's subject check**, with its bounds fixed beforehand, never taken from the frame it judges:
- **Camera**: content/showroom.json's start (distance 7 m, yaw 35, pitch 15, fov 45), the Goose line's file
  unchanged, so the view's framing is the Goose reference's.
- **Rule**: the showroom frame and the same view drawn without its subject (ground and sky alone) are compared
  pixel by pixel at 1280x720; a pixel counts as changed when any channel differs by more than 2. The changed share
  is judged.
- **Floor**: 0.06, a fixed number, the Goose line's own `VEHICLE_SHARE` (src/render_check.goose at d4e4fb3), set
  there at half the 0.12 it measured for the vehicle. The conditions differ, and are stated rather than taken as
  one measurement:

  | | Goose reference | C3 check |
  |---|---|---|
  | view | content/showroom.json's start | the same |
  | frame | 640x360 | 1280x720 |
  | a pixel changed when | any RGB channel differs | a channel differs by more than 2 |
  | measured coverage | 0.12 | taken in PR 6 and reported beside the floor |
  | floor | 0.06 | 0.06 |

  A share is a fraction of the frame, so the size changes it only at the subject's edges; the tolerance of 2 drops
  pixels the subject only shades faintly. Half of Goose's measurement leaves room for both and for this renderer's
  differences, while a vehicle missing most of its parts falls below it (Goose saw 0.004 with the fittings
  dropped).
- **Ceiling**: the share of the frame inside the projection of the selected subject's bounds, computed on the CPU
  through `view::orbit`'s matrices from each (model, placement) pair of the subject list: each model's mesh bounds
  from its GLB, transformed by its placement (mirror included), and their union projected. It follows the subject
  list and owes nothing to the captured pixels. A changed share above it means something other than the subject
  changed (the ground or sky drawn differently), and is refused too.
- **Where it runs**: in the showroom, as `showroom --check` (accepted 0, refused 3, failed 1), with the floor, the
  tolerance and the ceiling in `src/view/coverage.c3`. It draws through the showroom's own path and renders no
  frame of its own making, and render-check stays free of the vehicle sources. The smoke requires the 1280x720 frame
  on each run and that giving the start view's yaw or pitch alone judges the same frame as giving neither.
- **Shown refusing**: the smoke runs the same comparison with the subject removed (changed share 0) and with only
  the four road wheels drawn, and requires both refused; with either accepted the check proves nothing.
- The subject is the simulated parts, as Goose's figure is, so the floor stays; the changed share measured is reported
  beside it, and a share below 0.06 goes to the owner with the frame rather than to a new floor.

## The showroom, its own entry
Kept (D-P4AFTHHRZTOZCRY4): `showroom`, a target with no simulation, reading content/showroom.json (already here;
fixtures/showroom.json for its refusals) through `content`, an orbit camera (`view::orbit`: drag turns the vehicle
with the drag, as D-76YBHRUV3EERDRE6 ties the chase camera to it; wheel zooms; `--yaw`, `--pitch`; the ground left
out from below), the vehicle stood on its lowest road wheel at y = 0. Goose's showroom_tests carry: the orbit's
placement, limits, zoom, and the showroom document's refusals.

**The showroom's subject** (ruled by the owner on sheet c3-s2-showroom, D-5JO7DWGY6YPT64RZ: the simulated parts): one
function builds the subject, a list of (model id, placement) pairs, which the mesh upload, the draw list and the smoke's
subject check take. The list is the assembly's whole build, its 71 fittings (the chassis' 67 and the four road wheels)
and the stowed spare at its seat, with no fluid sites: the same parts the mass came from and S4 will draw. The fetch
still verifies both skelly documents (the vehicles and the release, mise-tasks/vehicle-sources). Nothing in PRs 1 to 5
waited on the ruling; PR 6 now has everything it needs.

## Pull requests
In this order, each with its tests, its STATE.md update and the C3 CI green:
1. **Render contract** (S3's drawing waits on it): src/gl split out of src/app; meshes, linear colour, mirrored
   placements, blend order; the verified encode on the path Mesa grants; `render-check` (its target, build and SDL3
   symbol check) with the panes and the mirror winding; the smoke reading GL_VERSION and the encoding. Needs no
   vehicle source.
2. **GLB reader**: src/model/glb.c3 and its fixture tests, repeated keys and integer bounds included; the boundary
   forbids `darg::model` to the simulation. Independent of 1.
3. **Sources and assembly**: src/sources, the `sources-tests` target and `mise run test-sources` (and its CI step),
   the assembly, skelly's rule in f64, the golden, the parity refusals; every pack GLB the 4x4 uses read through 2.
4. **Typed vehicle and cited tuning**: on 3.
5. **Mass through B**: after B merges and W's first PR; the four externs, `darg::sim::chassis`, the shape count,
   the hull corners, the mass from the shapes, the read-back and the control.
6. **Showroom**: after 1 to 3; the target with its build and SDL3 symbol check, the orbit,
   the subject, the smoke's showroom run and its subject check, shots on dert for the owner, with the native
   render-check result from the owner's GPU (start line and panes) asked for on the same sheet.
The owner's GPU evidence and, if it moves the path, the change inside src/gl come before the close; the slice's
decision record on the encode and its five-dimension learning close it.

## Alternatives considered
- Read the gzip archive in C3 (std's gzip plus a tar reader of ours), as pomar did: lost; std has no tar, and the
  fetch's tree check already gives the trust the archive would.
- Verify each read file's sha256 in C3 at load: lost; a second verifier of one rule, cheap but not needed while
  every reading task depends on the fetch. Recorded as what C3 made possible.
- std's JSON reader: lost; it keeps a duplicated key's last value silently.
- Pomar's half-float frame and encode pass: not proposed while the sRGB grant can be confirmed, and the path taken
  instead where it is not (above), under the same criterion.
- One test target reading the cache: lost; the plain tests would stop running without the network.
- A reflected copy of each mirrored model (Goose's twin): lost; the per-draw front face draws both from one upload.

## Risks & open questions
- **Mesa's sRGB visual under Xvfb** is unconfirmed until PR 1 runs the query, and the owner's GPU until the owner
  runs render-check natively; either refusal moves the renderer to the half-float path, under the same criterion,
  and the owner's rerun on that path is then the evidence.
- **The JSON reader at 4.6 MB** (manifest.json): `content` keeps every node in the temporary allocator; the
  manifest is the largest document it will have read, and its cost is measured in PR 3. Nesting is 9 deep at most
  in vehicles.json, inside `content::MAX_DEPTH` (16).
- **Resolving the entry link once** needs a realpath from the app side; whether std's path module gives it or
  libc's is used is PR 3's to settle.
- **742 boxes on one body**: their contact cost is S4's to measure (the Goose line's B-VVJ5FONJFQAM35TB); S2 only
  builds and weighs the body.
- **W and S3 are in flight**: S2's PR 5 rebases onto W's boundary, and S3 rebases its drawing onto PR 1 rather
  than writing its own mesh path.
