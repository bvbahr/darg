---
phase: initialize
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
- B (src/physics on origin/c3-b-box3d-binding) is reviewed and about to merge; PR 5 also waits on W's first PR for the simulation's import of the binding.
- S3's drawing waits on PR 1, the render contract; S2 owns that shared piece (PLAN.md, Wave A).
- The showroom's subject is the owner's (D-5JO7DWGY6YPT64RZ, no default): sheet c3-s2-showroom, unblocking this unit. Only PR 6, the showroom, waits on it; the fetch verifies both skelly documents whichever subject is chosen.
- The owner's GPU evidence for the encode is the owner's to give; it gates the slice's close, not PR 1.
- Assets never enter the repo or a published artefact (D-JO7PNQYUUANSDMVD); render checks publish no frame (D-P4AFTHHRZTOZCRY4).

## Next
Initialize: the revised design is reviewed again independently; then the gate to execute, and PR 1 (render contract) and PR 2 (GLB reader) start side by side, PRs 3 to 5 following. Only PR 6 waits on the owner's answer to sheet c3-s2-showroom.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the path that encodes sRGB once, with PR 1's evidence under Mesa and the owner's from their GPU (D-YWWE2DED6BWR7HIY asks for it)
- [ ] decision: the game reads the fetch's extracted tree by pinned digest and does not verify again, though C3's std could hash and gunzip (D-HPCNBJNQ2VAZGZYY leaves it to the line)
- [ ] decision: the showroom's subject, as the owner rules on sheet c3-s2-showroom

## Log
- 2026-12-16 initialized
- 2026-12-16 designed: what the game reads from the cache, the GLB reader, the assembly, mass through B, the render contract, the sRGB framebuffer, the smoke and the showroom, in six PRs; the showroom question put to the owner (sheet c3-s2-showroom)
- 2026-12-16 revised after review: the shapes proven by count, hull corners and mass from the hulls; one verified encode whatever path, the owner's GPU gating the close; the smoke's floor from the Goose figure with a refusal shown; build and SDL checks on every windowed program and the cache read in src/sources; repeated keys and narrowing bounds in the GLB reader; the partitions stated; only PR 6 waits on the sheet
- 2026-12-16 revised after re-review: the independent body's centre held to the box-mass centroid and the golden's centre to the overridden body; the owner's evidence a native render-check result; the smoke ceiling from the subject's placed mesh bounds; the Goose reference's conditions stated
- 2026-12-16 Design reviewed ready after three astra rounds (darg.s2-design-review, -rereview, -rereview2); the read-back is held to the f32 data supplied
