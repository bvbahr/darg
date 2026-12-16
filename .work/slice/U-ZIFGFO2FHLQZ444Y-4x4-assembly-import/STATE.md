---
phase: execute
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - The game and the tests read the vehicle sources only from the cache entries toolchain/vehicle-sources.json names by digest, after mise run vehicle-sources has verified them, and never from the repo; a skelly commit built on another release stays refused by name (mise run vehicle-sources-test)
  - A headless test reads a hand-made GLB through a reader limited to the exporter's subset, with the body node's turn applied and a mirrored twin that still faces its normals, and refuses each malformed or out-of-subset variant by name, leaving nothing half-read; every GLB the classic 4x4 draws from the pinned pack reads
  - Mass, centre and inertia are assembled by skelly's rule (mirroring handled) and match fixtures/classic_4x4_golden.json within 0.001 kg, 0.001 mm and 0.001 % of an inertia entry for both partitions, the whole build (71 fittings and the stowed spare, 750 boxes) and the chassis (67 fittings and the stowed spare as chassis kit, 742 boxes, the four road wheels apart); each parity refusal between the two sources holds by name on a mutated copy of the pinned documents
  - A chassis body built through B's binding from the assembly's boxes, each added with the mass update off and the mass data set last, holds 742 shapes by Box3D's count, representative asymmetric boxes (a mirrored one, the stowed spare, the farthest from the centre) at the corners the test computes on its own from the sidecar and the site, and the same hulls with the update on give, from Box3D's own arithmetic, the golden's chassis mass, a centre equal to the box-mass centroid the test computes itself, and an inertia that, moved to the golden's centre, matches the golden's; the body whose mass data was set last reads back exactly the f32 mass data supplied to it, which agrees with the golden's chassis mass, centre and inertia within the golden's tolerances, and a shape added afterwards with the update on is shown to replace it
  - Wheel radius (0.375 m) and width come from the export, and the typed vehicle read from skelly's part blocks and blueprint links matches the golden's driving section; content/vehicle_tuning.json's stand-ins each cite the pinned skelly commit, and the typed vehicle and the tuning refuse each bad case by name
  - The render contract draws meshes with per-part linear colour, mirrored placements that face their normals on screen, and see-through parts after the opaque ones, farthest first; light and blending are linear and the frame is encoded to sRGB exactly once, by a path the renderer verifies at start and refuses to start without, and a render check shows two overlapping half-opaque panes at sRGB (188, 0, 137) within 2, under Mesa's software driver in CI and, before the slice closes, natively on the owner's GPU without software rendering, as the owner reports render-check's start line and pane result (rerun on the final path if the sRGB grant is refused there)
  - The showroom, an entry point of its own with no simulation, draws the subject the owner rules on sheet c3-s2-showroom in an orbit view; mise run build and mise run sdl3 build and check every windowed program (the game, the showroom, the render check); mise run smoke runs them under Mesa's software driver in CI, reads GL_VERSION and the encoding, captures through BMP, requires the showroom's frame at its start view to differ from the background alone by more than 2 in a channel over at least 0.06 of a 1280x720 frame (the Goose line's floor, half the 0.12 it measured at that view at 640x360 counting any difference) and over no more than the projection of the selected subject's mesh bounds, as placed, shows that check refusing the frame with the subject removed, and publishes no frame
---

# slice/4x4-assembly-import

## Purpose
Load skelly's classic 4x4 from the pinned vehicle sources, assembled from its placements and skelly's blueprint, with mass, centre, inertia, wheel radius and driving values derived from them, hand its mass to Box3D through B, and draw it in a showroom of its own, extending the render contract S3 draws with; the C3 line's port of the Goose S2 (U-5JUORIEVP4L6RN6Z), whose acceptance it keeps (D-UJCKJY3HR4YHVRY7).

## Scope
In: reading the cached sources; the GLB subset reader; the assembly, skelly's mass rule and the golden; the typed vehicle and its cited tuning; the chassis mass handed to Box3D through B, mass data set last; the render contract's extension (meshes, per-part linear colour, mirrored placements, blending) and the one verified sRGB encode, its path this slice's own decision; reading the cache in a root of its own without GL; the GL smoke under Mesa's software driver; the showroom as its own entry. Six pull requests, in DESIGN.md's order.
Out: the pins and the fetch (already on c3, D-HPCNBJNQ2VAZGZYY); the drivable body, wheel joints, suspension and the box count's cost (S4); the first production world (S3); the physics import boundary (W's first PR).

## Context & constraints
- The acceptance is the Goose S2's (D-UJCKJY3HR4YHVRY7), adapted as the milestone PLAN's S2 section says: Keep, Recompute, Ask, Drop.
- On c3 already: toolchain/vehicle-sources.json and mise-tasks/vehicle-sources (verified, digest-keyed cache), fixtures/classic_4x4_golden.json with tools/skelly-golden, fixtures/triangle.gltf.json, fixtures/cart.json, content/vehicle_tuning.json, content/showroom.json; S1's window, renderer and smoke (src/app, src/view, mise-tasks/smoke); darg's strict JSON reader (src/sim/content.c3).
- B (src/physics) is merged into c3 (#43); PR 5 waits on W's first PR for the simulation's import of the binding.
- S3's drawing waits on PR 1, the render contract; S2 owns that shared piece (PLAN.md, Wave A).
- The showroom's subject is ruled (D-5JO7DWGY6YPT64RZ, sheet c3-s2-showroom): the simulated parts, the 71 fittings and the stowed spare, no fluid sites. PR 6 waits on nothing of the owner's.
- S3 owns `b3Shape_GetHull` and the hull-point layout test (S3's PR 3), so S2's PR 5 depends on S3's PR 3 for them.
- The owner's GPU evidence for the encode is the owner's to give; it gates the slice's close, not PR 1.
- Assets never enter the repo or a published artefact (D-JO7PNQYUUANSDMVD); render checks publish no frame (D-P4AFTHHRZTOZCRY4).

## Next
PR 1 (render contract) is reviewed ready (#45) and merges once CI passes; PR 2 (GLB reader) is coded, reviewed once (six findings, fixed) and awaits a second look, PRs 3 to 5 follow (PR 5 after W's first PR and S3's PR 3), PR 6 after 1 to 3. PR 3 reads every pack GLB the 4x4 draws from through the reader in `sources-tests`. The owner's native render-check result gates the slice's close.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- PR 1, Mesa 25.0.7 llvmpipe under Xvfb on this host: start line 'GL_VERSION 4.5 (Core Profile) Mesa 25.0.7-2+deb13u1; framebuffer encoding SRGB' (a 3.3 core context was asked); render-check overlap of the two half-opaque panes (187, 0, 136) against (188, 0, 137) within 2, red alone (187, 0, 0), blue alone (0, 0, 187), a plain and a mirrored triangle both (0, 255, 0); mise run smoke passes with the game's sky as authored within 1
- PR 1, the checks shown refusing: with GL_FRAMEBUFFER_SRGB off the panes read (128, 0, 64) and render-check fails; with the front face never flipped the mirrored triangle reads (0, 0, 0) and fails; with the draw order unsorted the overlap reads (136, 0, 187) and fails
- PR 1, headless: mise run test 57 passed, 0 failed (new: the sRGB transfer, mirrored normals and winding judged by a projected triangle's signed area, the draw order); mise run check, mise run build, mise run sdl3 and mise run smoke pass
- Criterion 6 not yet whole: the owner's native render-check result (start line and panes) is owed, and the showroom frames wait for PR 6
- PR 1 after review: the encoding is queried on GL_BACK_LEFT and smoke still reads SRGB; render-check gains an opaque linear midtone (0.5 expected at 188, read 187) and with a shader-side encode restored (the old toSrgb before the framebuffer's) it reads (223, 0, 0) and fails; the look's colours are decoded once at load (a loaded midtone is tested); the mirrored-centre test lists the plain draw first and expects [1, 0]; mise run test 78 passed (B's tests included)
- PR 1 CI smoke fix: in a debian:trixie container at the workflow's digest with libsdl3-0 3.2.10, xvfb and Mesa 25.0.7, render-check with the sRGB-capable request failed (createWindow, Invalid window driver data, also with SDL_VIDEO_DRIVER=x11; the XDG_RUNTIME_DIR line is only the Wayland probe); without the request it prints the same start line with encoding SRGB and the six probes pass (187, 0, 136 and the rest as above)
- Criterion 2, the reader's part (PR 2): src/tests/glb_tests.c3 reads the hand-made triangle GLB with the body node's turn and offset applied, shows a mirrored placement facing its normals once the draw reverses the winding, and refuses each out-of-subset or malformed variant by name with no model handed over and no byte left allocated (a tracking allocator); `mise run test` 58 passed, `mise run check` passes. Every sidecar in the pinned pack that names a body node (1757 of 1768; the other 11 have no `parts.body`) was also read through it once by a throwaway probe under scratch, none refused; the 4x4's own set is PR 3's `sources-tests`.
- PR 2 after review (astra, six findings): an unnamed node no longer dereferences null; the file holds exactly one mesh and no node but the body carries one; an accessor's own offset is aligned apart from its view's, a compensated offset refused; both chunks' lengths are multiples of four and the BIN padding is zero (85 bytes in 88 reads, a nonzero padding byte and an 87-byte chunk are refused); unit normals and flat agreement are judged as written, before the placement, and after it only finite corners, a finite positive area and a positive winding agreement are required (a triangle of corners (0,0,0), (1/2048,0,1/32768), (0,1/2048,0) put 1024 up still reads, an offset of 3e38 on each axis rounds the corners together and is refused); a name must be text to be the body's and an empty requested name is refused.
- PR 2 after the second review: `mise run test` 97 passed; a throwaway probe over the pinned pack's final reader read 1757 body GLBs of 1768 sidecars with none refused (the other 11 have no `parts.body`), and was deleted.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: the path that encodes sRGB once, recorded as D-U5HTVHZ7CQKPLU7G with PR 1's evidence under Mesa (D-YWWE2DED6BWR7HIY asks for it); the owner's GPU result is still to be added to it before the slice closes
- [ ] decision: the game reads the fetch's extracted tree by pinned digest and does not verify again, though C3's std could hash and gunzip (D-HPCNBJNQ2VAZGZYY leaves it to the line)
- [ ] decision: the showroom draws exactly the simulated parts, by the owner's ruling (D-5JO7DWGY6YPT64RZ)
- [ ] learning: in debian:trixie with libSDL3 3.2.10 and Mesa 25.0.7 under Xvfb, asking SDL for SDL_GL_FRAMEBUFFER_SRGB_CAPABLE makes createWindow fail with "Invalid window driver data" (it passed on this host); without the request the default visual is granted sRGB, so the start check, not the request, is what decides
- [ ] learning: Mesa 25.0.7 llvmpipe under Xvfb grants an sRGB window framebuffer by default and reports GL_SRGB for the back buffer's colour encoding; a half-opaque blend lands one step under the ideal (187, 136 for 188, 137), inside the check's 2
- [ ] learning: C3 0.8.7 traps for the render code: foreach over an initializer list needs a typed array, Quat has no ==, List len() is sz not usz, and a usz index into a List needs a cast
- [ ] backlog: mise run sdl3-test probes explicit objects, so it does not show the default run refusing a symbol only render-check calls; give it a case once a second windowed target has a call of its own (PR 6's showroom)
- [ ] process: the pre-commit hook's check rebuilds the format tool and every vehicle-sources scenario, so a commit takes minutes
- [ ] decision: the GLB reader takes the body node's name from the sidecar and refuses any other mesh node, any transform on the root, a body that is a child of anything but the root, and a file of more than one mesh, a chunk whose length is not a multiple of four, a BIN chunk more than three bytes past its buffer or whose padding is not zero, and a placed mesh whose corners are not finite or are rounded together (pomar's additions to Goose's subset), and hands over a model of per-primitive vertices and u32 indices whole, copied out of the temporary allocator only once read
- [ ] learning: C3's `foreach` index and `List.len()` are signed (`sz`), so a narrowing check on a JSON number is made with `usz` loops and explicit casts after the bound; `content::Reader.unsigned` holds whole, non-negative, exact and within a width in one place
- [ ] learning: a reader that tests an optional member and then reads its text must treat the absent member as absent, not as empty (an unnamed node crashed it); and an alignment is held on each offset that adds into a position as well as on their sum, since a view's offset can hide an accessor's
- [ ] learning: a mesh is judged twice: its shading as written, where the numbers are exact, and after its placement only for what a translation can break (finite corners, an area, a winding); an f32 tolerance on agreement after a translation depends on the scale and rejects valid meshes
- [ ] learning: a content `Node` of a JSON `true` or `false` held no value before PR 2 (`flag` added), so a reader needing a boolean could not have told them apart

## Log
- 2026-12-16 initialized
- 2026-12-16 designed: what the game reads from the cache, the GLB reader, the assembly, mass through B, the render contract, the sRGB framebuffer, the smoke and the showroom, in six PRs; the showroom question put to the owner (sheet c3-s2-showroom)
- 2026-12-16 revised after review: the shapes proven by count, hull corners and mass from the hulls; one verified encode whatever path, the owner's GPU gating the close; the smoke's floor from the Goose figure with a refusal shown; build and SDL checks on every windowed program and the cache read in src/sources; repeated keys and narrowing bounds in the GLB reader; the partitions stated; only PR 6 waits on the sheet
- 2026-12-16 revised after re-review: the independent body's centre held to the box-mass centroid and the golden's centre to the overridden body; the owner's evidence a native render-check result; the smoke ceiling from the subject's placed mesh bounds; the Goose reference's conditions stated
- 2026-12-16 Design reviewed ready after three astra rounds (darg.s2-design-review, -rereview, -rereview2); the read-back is held to the f32 data supplied
- 2026-12-16 phase initialize → execute
- 2026-12-16 owner ruled showroom-subject = simulated-parts (c3-s2-showroom sheet); DESIGN's subject spot resolved to it; PR 5's `b3Shape_GetHull` and hull-point layout test come from S3's PR 3
- 2026-12-16 CI smoke failed on PR 1 (run 49868414361): the window asked SDL for an sRGB-capable visual, which SDL 3.2.10's X11 window cannot create in the CI container; the request is dropped and the start check still reads the grant
- 2026-12-16 PR 1 review (astra, five findings) fixed: GL_BACK_LEFT, midtone probe, colours decoded at load, mirrored-centre test, tolerance comment; rebased onto c3 at 4e51480 (B merged)
- 2026-12-16 PR 2 coded: src/model/glb.c3 (`darg::model::glb`), the boundary forbidding `darg::model` to the simulation, `content` gaining `unsigned`, `unique_keys`, `optional` and a flag's value; src/tests/glb_tests.c3
- 2026-12-16 PR 2 review (astra, six findings) fixed: null-safe node names, exactly one mesh, the accessor's own alignment, aligned chunks and zero padding, geometry judged after placement; rebased onto origin/c3-s2-render-contract; Next brought to the execute phase
- 2026-12-16 PR 2 re-review (two findings) fixed: flat agreement judged before the placement and only finiteness, area and winding after it; a present text name and a non-empty requested name; the pack's 1757 body GLBs read by the final reader
