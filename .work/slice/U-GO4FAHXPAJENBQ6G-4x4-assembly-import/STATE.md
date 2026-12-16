---
phase: execute
parent: U-OTZ33ADLNWQZB23E
owner:
  - claude
created: 2026-12-16
success_criteria:
  - skelly-assets v0.19.0 and skelly's vehicle content at 2fef84e1 are pinned by tag or commit and sha256 in one pin file, fetched through S1's digest-verified fetch into a digest-keyed cache outside the repo (under /scratch locally, a digest-keyed cache in CI), and a skelly commit whose release.json names another release is refused with the disagreeing field named
  - A headless pomar test indexes the real pinned pack archive through a GNU tar reader limited to what skelly-assets' packer writes, and loads the classic 4x4 from its placements through a GLB reader limited to the exporter's subset; every malformed or out-of-subset input on DESIGN.md's lists is refused with a message naming the file and the field, and no reader under src/content touches the filesystem
  - Mass, centre and inertia are assembled by skelly's rule (mirroring handled, spare kept as chassis kit, road wheels separate) and match a golden taken from skelly's own assembledVehicle at the pin within 0.1 kg, 1 mm and 0.5 %, and a chassis body built through B's binding with its shapes added without mass update and its mass data set last reads the golden back, while controls show a shape added with mass update replaces an override and one added without keeps it
  - Wheel radius is derived from the export, and the driving values are read from skelly's content into a typed vehicle; the values skelly keeps only as code constants are darg tuning content that cites them
  - The assembled 4x4 is drawn in an orbit view through S1's render contract as S2 extends it for colour, mirroring and blending, and the pomar CI job runs a smoke test that draws it under Xvfb with Mesa's software GL and reads back a framebuffer whose centre differs from the clear colour and whose corner equals it
  - The pull request into pomar is merged after an astra review, and a learning records the slice's evidence on toolchain, development friction, FFI, correctness and performance, separating pomar from its libraries
---

# slice/4x4-assembly-import

## Purpose
Load skelly-assets' classic 4x4 and skelly's driving content from pinned sources, assembled from its placements with mass, centre, inertia and wheel radius derived by skelly's rule, into a typed vehicle S4 builds a drivable body from, and draw it.

## Scope
In: the pin file and the fetch of the four pinned files through S1's fetch step; reading the pack archive (GNU tar subset), sidecars, placements and skelly's content in pomar, readers taking bytes; the render contract's extension for colour, mirroring and blending (its one owner); the GLB reader for the exporter's subset; the assembly loader with its parity checks; skelly's mass, centre and inertia rule against a golden; wheel radius and the typed driving values, with skelly's code-only constants as cited tuning; the mass-data hand-off through B's binding; the orbit view and its CI smoke run.
Out: the drivable body, wheel joints and drivetrain (S4), box merging or the shape-count measurement (S4), other vehicles, finishes and animation (`swing`, `rides`, `motion`), the smooth pack.

## Context & constraints
- Adapted from the Goose line's S2 (U-5JUORIEVP4L6RN6Z, retired here; `dp dig U-5JUORIEVP4L6RN6Z`); DESIGN.md says what carries, what changes and what the Goose run on branch `slice/4x4-assembly-import` added.
- Binding: D-VI6GHHVTED4CSCEW (two pinned sources that must agree, skelly's rule, cited tuning), D-JO7PNQYUUANSDMVD (assets fetched by digest, never committed), D-ZGDPJIVDXUXGOJBF (parity: the same pins, car and golden as the Goose line), D-VYHUNOROGJHUMLAJ (bad content an error at load).
- Needs S1 (U-AX4RWFYEIX2RPTSY: fetch step, content module, render contract, CI job, window), B (U-EYDT2WWLGYPPFMZW: the binding, for the mass-data hand-off test) and W's first PR (U-OMJTIPX336RZR5EK: the import boundary); DESIGN.md lists each seam.
- Sources to read: skelly at /home/agent2/devel/local/skelly and skelly-assets at /home/agent2/devel/local/skelly-assets, through `git fetch` and the pinned commits, never the working tree; pomar's std at /home/agent2/devel/pomarlang (v0.1.0).


## Next
This PR (branch pomar-s2-render): astra's review fixes (linear blending done; part ids checked before paths, the load budget's stated scope, the windscreen test), then one placements module with the assembly PR's after it merges. Then, for criterion 5: the orbit view (after S3's camera rig lands, so it is one rig, not two) and the CI smoke run that reads back the framebuffer's centre and corner. In parallel, another PR: the assembly rule, which turns the typed vehicle and the GLB models into the vehicle's bodies, masses and wheels in the pomar frame, with the headless tests on the real 4x4. The Box3D mass hand-off is a later PR, after B's binding.

Waits on the owner: the tar reader (a temporary system-tar helper and CI step unpack the pack until then), the golden fixture (no derivative of the CC-BY-NC-SA assets is committed, so the owner says what the golden may hold), and whether the temporary unpack stays until B lands.

## Evidence
First PR (branch pomar-s2-reader), 170 headless tests pass in debug and release (`tools/pomar test src`, `--release`); `tools/check`, `tools/test-check-imports`, `tools/test-hooks` clean:
- Criterion 1: toolchain/vehicle-sources.json pins the four files; tools/fetch-vehicle fetches them through tools/fetch (digest-verified, keyed by digest under DARG_BUILD/downloads; pomar's own bootstrap uses the same fetch now). src/content/sources_test.pmr: a release.json whose repository, tag, commit, manifest digest or pack digest differs is refused with the field named, and a missing pack entry too; src/assets/pack_test.pmr checks the real pinned release.json agrees.
- Criterion 2, reader half: src/content/glb_test.pmr, one test per refusal on DESIGN's list (container, chunks, buffers, nodes, primitives, accessors, materials, numbers); all 56 models of classic_4x4 parse in pack_test. The tar reader is not in this PR.
- Criterion 4: Vehicle (src/content/vehicle.pmr) reads engine, gearbox, transfer case, axles, tyre and wheels from the pinned vehicles.json; the wheel radius, 0.375 m, comes from the export's sidecar; pack_test asserts the real values; content/vehicle_tuning.json holds skelly's code-only constants, each group citing file and constant.

Render PR (branch pomar-s2-render):
- Criterion 5, contract half: src/render takes a frame as a DrawList of mesh, transform and Colour; Colour is linear RGBA made from sRGB content (exact sRGB decode) or glTF's linear factors. A frame is drawn and blended in linear light into a half-float LinearFrame and encoded to sRGB once by a full-window pass; blend_test reads back half white over black as 188 (128 when the shader encodes before blending, checked by mutation), run by tools/smoke on Xvfb and skipped where there is no display. colour_test: decode, encode round trip, linear pass-through, translucency. transform_test: a mirror turns the winding over and two turn it back, a mirrored triangle runs clockwise on the screen as winding() says, normals stay square through an uneven scale and point out of a mirrored face. draw_list_test: opaque draws keep their order before translucent ones, which go farthest first by their centres (behind the camera last). Indexed meshes (Mesh.upload_indexed) and a front face per draw from the transform's determinant; blending on for the translucent tail with depth writes off.
- Criterion 5, drawing half: content/scene.json's `showcase` stands classic_4x4 beside the stand-in; src/assets/vehicle_look reads its placements (src/content/placements, refusals tested), sidecars and GLBs from the fetched pack, 62 parts at 77 sites, 14 mirrored, in 4.4 MB of a 16 MB arena (vehicle_look_test, on the real pack); the stage uploads each primitive once and draws it at every site (showcase_test: pieces per site, the showcase pose, glTF alpha only when blended, arena sizes). `tools/smoke` and `tools/capture` pass under Xvfb and Mesa llvmpipe; frames from eight sides and the capture run are on the shelf at /opt/coding/share/darg/pomar-s2-render/: far-side wheels and springs are solid (no inside-out faces), glass shows the cab, nothing clipped. Not yet: the orbit view and the framebuffer read-back in CI.

## Harvest
- [ ] learning: pomar toolchain: std/bin (byte-buffer numbers, pure) joins the reviewed list; the file-per-test filter is `tools/pomar test src --run <name>`; names are package-wide, so a constant in one file collides with the same name in another of the folder
- [ ] learning: pomar friction: a local allocator is passed as `&mut allocator` and a `*mut` parameter as `mut allocator`; `fn Type.make` is for constructors only, value functions are plain; interpolated Str needs `fmt(allocator, ...)` even in an expected message; the first error batch stops further checks, so fixes arrive in waves
- [ ] learning: pomar FFI: not reached in this PR (no Box3D); the mass round-trip waits on B
- [ ] learning: pomar correctness: a mutation test that first asserts the mutation applied once found a wrong expectation twice; the strict whole-document Reader needed `skip`, `has`, `flag`, `floats`, `pairs`, `objects` for documents that are skelly's, where only some keys are ours
- [ ] learning: pomar performance: parsing the 1.1 MB vehicles.json and the 56 GLBs takes tens of milliseconds in a debug test build, in a 256 MB test arena
- [ ] learning: glTF/skelly: DESIGN's "every body node is body:compound with a rotation" holds for most of the pack but not all (body:block, spare_tire_carrier:compound; 11 models have no rotation), so the sidecar's `node` names the node; classic_4x4 has 56 distinct models in 71 fittings, not 62
- [ ] learning: glTF/skelly: skelly's rolling radius is taken on the placed collision, so for an upright wheel it is the depth of the lowest sidecar box below the hub, 0.375 m
- [ ] learning: glTF/skelly: skelly's driving blocks carry non-driving keys beside the driving ones (drops, obstruction, engineVoice, tyreVoice); they are set aside by name so a new driving key is still refused
- [ ] learning: glTF/skelly: the drivetrain is wired in the blueprint's `drive` links (engine, gearbox, transfer case, a front and a rear shaft on the transfer case's outputs, an axle per shaft), not in the parts, so a typed vehicle that ignores them is the same vehicle for any wiring
- [ ] learning: pomar toolchain: a file named by its digest proves nothing about its contents, so a cache is verified on every hit, under the lock; the cached copy a CI cache restores is no more trusted
- [ ] learning: pomar friction: an id the resolver looks fittings up by must be unique at read, or a renamed fitting resolves to another; and "absent" and "wrong kind" are different outcomes of a path check, only the first may skip a test
- [ ] learning: glTF: the container wants chunks of four bytes, accessors at their component size both in their view and in the buffer, and a BIN chunk at most three bytes past the buffer; scene, root and the node that holds the mesh are checked, as an ancestor's transform would move the mesh off the sidecar's boxes
- [ ] decision: the GLB reader takes the body node's name from the sidecar, not a constant
- [ ] backlog: load content/vehicle_tuning.json in Content.load once S4 consumes it (the density tests then cover it)
- [ ] backlog: replace tools/unpack-vehicle-pack with the tar reader after the owner's call; drop the temporary unpack step in CI
- [ ] learning: pomar toolchain (render PR): a fixed-capacity Array of plain values plus `try_push` makes a per-frame list with no allocation after start; `sort_by` (heapsort, no allocation) orders it, with the order of adding as the tie-break, since it is not stable
- [ ] learning: pomar friction (render PR): a test fake of an own GPU handle needs `#unsafe forget`; an own Array is consumed with `for x in consume(own xs)`; float array literals need a typed binding (`let xs: [6]f32 = [...]`) to be a []f32; an `if a == { ... }` match wants the enum named on each case
- [ ] learning: SDL/GL FFI (render PR): a mirroring transform needs glFrontFace per draw, not a global cull setting; the normal matrix moves from the vertex shader (inverse per vertex) to one 3x3 uniform per draw, worked out on the CPU and tested headless; glDrawElements with an element buffer bound in the vertex array takes a null offset (`none`)
- [ ] learning: correctness (render PR): winding is tested on what the screen shows (a projected triangle's signed area), not only on the determinant, so the test agrees with GL's rule rather than with the code; glTF's alpha counts only for alphaMode BLEND
- [ ] learning: performance (render PR): classic_4x4 loads in 4.4 MB and 17,600 allocations in a debug build (placements, 62 sidecars and GLBs), uploads 146 meshes, and draws them as 172 indexed draws a frame on llvmpipe at the capture's 144 Hz fixed clock without trouble; the depth sort is per frame over the whole list
- [ ] decision: a frame is drawn into a linear half-float framebuffer and encoded to sRGB in one full-window pass, rather than asking the window for an sRGB-capable framebuffer: one path that every GL 3.3 driver must support and that CI exercises, where the sRGB window holds only where it is granted (and the gl binding has no query to confirm the grant), so its fallback would go untested; the linear frame is also where tone mapping lands
- [ ] learning: pomar toolchain (render PR): `pomar test --run` with no match passes with "0 passed", so a test run by name prefix (tools/smoke's test_gl_) passes silently if renamed; a test folder below src cannot be tested alone, as imports resolve from the root
- [ ] decision: the render contract's colours are linear RGBA (Colour), made from sRGB content by sRGB's exact transfer function and encoded by it on the way to the window, where S1 used a 2.2 power; S1's scene shifts slightly in tone
- [ ] decision: the placements path is `vehicles/<id>.placements.json` by the packer's convention, not read from the 4.6 MB manifest; revisit if the pack ever moves them
- [ ] backlog: draw what a site stows (the spare wheel on its carrier), seated by the carrier sidecar's stowage slot, once the assembly rule reads stowage
- [ ] backlog: the orbit view of criterion 5 on S3's camera rig, and the CI smoke that reads back the framebuffer's centre (not the clear colour) and corner (the clear colour)

## Log
- 2026-12-16 initialized
- 2026-12-16 criteria and DESIGN.md carried from the Goose line's S2 (U-5JUORIEVP4L6RN6Z) and its run on branch slice/4x4-assembly-import, adapted to pomar: S1's fetch step, the archive read in pomar, the hand-off checked through B's binding
- 2026-12-16 design review (astra): GNU tar subset tested on the real archive, readers take bytes, mass-flag controls, framebuffer assertion, owner of the render extension; the golden committed minimal with generator and provenance
- 2026-12-16 phase initialize → execute
- 2026-12-16 execute: tools/fetch is the one digest-verified download (pomar uses it too); toolchain/vehicle-sources.json pins the four files
- 2026-12-16 execute: GLB subset reader (bytes in, node named by the sidecar), one test per refusal; std/bin joins the reviewed list
- 2026-12-16 execute: pin file reader and the release.json agreement check, with the cache of fetched files
- 2026-12-16 execute: typed vehicle, sidecar reader, vehicle tuning with citations, tests on the real fetched sources (skipping where unfetched, failing in CI)
- 2026-12-16 execute: CI fetches and unpacks the vehicle sources and requires them in the tests
- 2026-12-16 review (astra) 1+6: tools/fetch verifies a cache hit under the lock and replaces a mismatch (tools/test-fetch); CI caches downloads keyed by the pins
- 2026-12-16 review (astra) 7: offline skip only on NotFetched; a bad pin or an I/O failure fails
- 2026-12-16 review (astra) 3+4: GLB reader checks chunk/accessor alignment, BIN padding, asset.version 2.x, one mesh, one scene root with the body below it and nothing above it moving it
- 2026-12-16 review (astra) 2+5: drive links read and resolved to driven axles and wheels (tests on a fixture and on the real 4x4); ascending torque curve, transfer shares and box corners checked
- 2026-12-16 re-review (astra): axle links refuse an output, fitting ids are unique, the glTF version is 2.<digits>, the offline skip is for absent paths only (wrong-kind paths fail)
- 2026-12-16 execute: render contract takes a DrawList of mesh, transform and Colour: per-draw linear RGBA colour, front face from the determinant, normal matrix from the CPU, indexed meshes, translucent draws blended farthest first
- 2026-12-16 execute: classic_4x4 stands in the stage as content/scene.json's showcase: placements reader, vehicle look loaded from the fetched pack, each primitive uploaded once and drawn at every site; frames on the shelf
- 2026-12-16 review (astra) 1: frames blend in linear light (a half-float LinearFrame encoded once to the window); tools/smoke reads back half white over black
- 2026-12-16 review (astra) 2-4: part and vehicle ids held to the pack's id grammar (Reader.pack_id) before any path is made; LOAD_BYTES stated as measured for the shipped showcase, whose test finds the pack in the same arena as main; the windscreen test checks the windscreen's own pane
