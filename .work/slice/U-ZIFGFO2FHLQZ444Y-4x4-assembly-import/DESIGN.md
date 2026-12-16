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
| JSON | `std::encoding::json` | no: it keeps the last of two equal keys silently; darg's `content` reader refuses them, and is reused |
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
- Cue: `darg::app::sources` (new, src/app or the shared GL tree below) locates and reads; the readers take text and
  bytes.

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
- **GL shared by every entry** (src/gl, listed in each windowed target, never in `tests`): the window and context
  request, the framebuffer check, mesh upload and the draw list. src/app keeps the game's loop; src/showroom the
  showroom's; `render-check` is a third small entry (as Goose's src/render_check.goose).
- **Tests**: `tests` stays file-free with fixtures embedded (`$embed`, src/tests/fixtures.c3); a second test
  target, `sources-tests` (`mise run test-sources`, depending on the fetch), holds every test that reads the pinned
  cache, so `mise run test` still runs anywhere the compiler does. CI already has the network the fetch needs (the
  check runs `vehicle-sources-test`).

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
- **Arithmetic**: every offset, length and count is held inside what contains it before it is added or multiplied,
  as Goose's reader learnt; C3 integers wrap rather than trap, so the order of checks is what holds the bound. JSON
  numbers arrive as doubles from `content`, so an integer key is refused unless it is whole and within a double's
  exact range (`content::MAX_EXACT_INTEGER`) before it becomes an index.
- **Whole or nothing**: a model is read aside and handed over complete, so a refusal leaves nothing half-read.
- **Mirroring** happens at draw (the placement's reflection and the per-draw front face), not by copying a
  reflected twin: one upload per model and primitive serves both sides.
- Fixture: fixtures/triangle.gltf.json (already here) assembled into GLB bytes by the test; the refusal list is
  Goose's glb_tests (24 malformed variants and 19 bound and shape refusals) plus pomar's three.

## Assembly, skelly's rule and the golden
Kept as the Goose line built it (D-S67DLKNZNYBBPKGY, D-VI6GHHVTED4CSCEW, L-H2CW5SSIRP6KKUPV): the blueprint's
71 fittings plus the stowed spare on one chassis, four road wheels apart; sites the blueprint does not fit dropped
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
The chassis body gets the 742 boxes as offset box hulls (`b3MakeOffsetBoxHull`, one extern added to B's
src/physics/calls.c3; B's layout tests already cover the hull struct), each created with the shape def's
`updateBodyMass` off, then `body_set_mass_data` with the assembly's figures. Read back through
`body_get_mass_data`, they equal what was set; a control adds one shape with the update on after the override and
shows the figures replaced (pomar L-TZDGHK2MIBRSVCAG). Why: Box3D recomputes from shapes whenever a shape is added
with the update on, so the order and the flag together decide what the body weighs (L-6JJLEMEGT4QHZDLX).
- This test needs the pinned cache and B's library, so it runs in `sources-tests`; a hand-made two-box body in
  `tests` covers the flag and order without the cache.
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

## The framebuffer that encodes once
**Decision, with its evidence still to take**: the window's default framebuffer, requested sRGB-capable
(`SDL_GL_FRAMEBUFFER_SRGB_CAPABLE`), with `GL_FRAMEBUFFER_SRGB` enabled; the shader writes linear light and GL
encodes on write and blends in linear. At start the renderer reads the back buffer's
`GL_FRAMEBUFFER_ATTACHMENT_COLOR_ENCODING` and refuses to start unless it is `GL_SRGB`, logging it beside
GL_VERSION. There is no fallback path, so no untested one.
- **Why not pomar's half-float frame** (D-PLQFWLXNSOCVDPO6): pomar chose it because its binding had no query to
  confirm the grant. C3's vendored GL binding has `getFramebufferAttachmentParameteriv` and `checkFramebufferStatus`,
  so the grant can be checked, and the sRGB frame needs no second target, no resize handling and no full-screen
  pass, which costs a measurable share of a frame under llvmpipe (L-TT4KOVHUOS4ALAVL).
- **The evidence the record needs** (first PR): the encoding the query returns under Xvfb on Mesa llvmpipe, on
  this host and in CI, and on the owner's GPU; and the render check's panes at sRGB (188, 0, 137) within 2, which a
  double encode, a missing encode or blending in sRGB all miss ((127, 0, 64) blended in sRGB). If Mesa under Xvfb
  does not grant an sRGB visual, the slice takes the half-float frame instead and the record says so.
- **Capture**: `save_bmp` reads the back buffer with `GL_FRAMEBUFFER_SRGB` off, since whether a read converts is a
  driver's reading of the spec; the panes' bytes are what prove it.
- S1's shader-side encode (`toSrgb` in src/app/render.c3) and its disabled sRGB go, as blending after the shader
  happens in whatever the framebuffer holds.

## GL smoke under Mesa's software driver
`mise run smoke` (S1's, Xvfb and `LIBGL_ALWAYS_SOFTWARE`) grows to run the showroom and `render-check` beside the
game. Each entry prints GL_VERSION and the framebuffer's encoding at start, and the smoke requires both, as Mesa
gives a newer context than asked (L-TT4KOVHUOS4ALAVL). Each capture is a BMP turned to PNG under DARG_OUT, never
uploaded (D-P4AFTHHRZTOZCRY4). The subject check is Goose's: the frame must differ from the same view drawn without
its subject over at least half the share the subject covers, so a flat fill, a missing vehicle or an empty draw
fails. Frame times under llvmpipe are noted only as floors.

## The showroom, its own entry
Kept (D-P4AFTHHRZTOZCRY4): `showroom`, a target with no simulation, reading content/showroom.json (already here;
fixtures/showroom.json for its refusals) through `content`, an orbit camera (`view::orbit`: drag turns the vehicle
with the drag, as D-76YBHRUV3EERDRE6 ties the chase camera to it; wheel zooms; `--yaw`, `--pitch`; the ground left
out from below), the vehicle stood on its lowest road wheel at y = 0. Goose's showroom_tests carry: the orbit's
placement, limits, zoom, and the showroom document's refusals.

**Where the owner's answer lands** (sheet c3-s2-showroom, D-5JO7DWGY6YPT64RZ): one function builds the showroom's
subject, a list of (model id, placement) pairs, which the mesh upload, the draw list and the smoke's subject check
take whatever it holds. Either answer fits:
- the simulated parts: the list is the assembly's 71 fittings and the stowed spare at its seat, the same list the
  mass came from and S4 will draw;
- the release's showcase: the list is the placements' 77 sites (the six fluids included, no spare), placed from
  `at` and `mirror` alone; the assembly still runs for the golden, and S4 draws the simulated list itself.
Nothing upstream of that function changes with the answer; the showroom PR waits on it, no earlier PR does.

## Pull requests
In this order, each with its tests, its STATE.md update and the C3 CI green:
1. **Render contract** (S3's drawing waits on it): src/gl split out of src/app; meshes, linear colour, mirrored
   placements, blend order; the sRGB framebuffer with its check and decision record; `render-check` with the panes
   and the mirror winding; the smoke reading GL_VERSION and the encoding. Needs no vehicle source.
2. **GLB reader**: src/model/glb.c3 and its fixture tests; the boundary forbids `darg::model` to the simulation.
   Independent of 1.
3. **Sources and assembly**: `darg::app::sources`, the `sources-tests` target and `mise run test-sources` (and its
   CI step), the assembly, skelly's rule in f64, the golden, the parity refusals; every pack GLB the 4x4 uses read
   through 2.
4. **Typed vehicle and cited tuning**: on 3.
5. **Mass through B**: after B merges and W's first PR; the offset box extern, `darg::sim::chassis`, the read-back
   and the control.
6. **Showroom**: after 1 to 3 and the owner's answer; the orbit, the subject, the smoke's showroom run, shots on
   dert for the owner.
The slice's five-dimension learning closes it.

## Alternatives considered
- Read the gzip archive in C3 (std's gzip plus a tar reader of ours), as pomar did: lost; std has no tar, and the
  fetch's tree check already gives the trust the archive would.
- Verify each read file's sha256 in C3 at load: lost; a second verifier of one rule, cheap but not needed while
  every reading task depends on the fetch. Recorded as what C3 made possible.
- std's JSON reader: lost; it keeps a duplicated key's last value silently.
- Pomar's half-float frame and encode pass: the fallback if the sRGB grant is not given (above).
- One test target reading the cache: lost; the plain tests would stop running without the network.
- A reflected copy of each mirrored model (Goose's twin): lost; the per-draw front face draws both from one upload.

## Risks & open questions
- **The owner's showroom question** is open; only PR 6 waits on it.
- **Mesa's sRGB visual under Xvfb** is unconfirmed until PR 1 runs the query; the half-float frame is the named
  fallback.
- **The JSON reader at 4.6 MB** (manifest.json): `content` keeps every node in the temporary allocator; the
  manifest is the largest document it will have read, and its cost is measured in PR 3. Nesting is 9 deep at most
  in vehicles.json, inside `content::MAX_DEPTH` (16).
- **Resolving the entry link once** needs a realpath from the app side; whether std's path module gives it or
  libc's is used is PR 3's to settle.
- **742 boxes on one body**: their contact cost is S4's to measure (the Goose line's B-VVJ5FONJFQAM35TB); S2 only
  builds and weighs the body.
- **W and S3 are in flight**: S2's PR 5 rebases onto W's boundary, and S3 rebases its drawing onto PR 1 rather
  than writing its own mesh path.
