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
  - Mass, centre and inertia are assembled by skelly's rule (mirroring handled, the spare kept as chassis kit, the four road wheels separate) and match fixtures/classic_4x4_golden.json within 0.001 kg, 0.001 mm and 0.001 % of an inertia entry, whole and chassis; each parity refusal between the two sources holds by name on a mutated copy of the pinned documents
  - A chassis body built through B's binding from the assembly's boxes, each added with the mass update off and the mass data set last, reads back the assembly's mass, centre and inertia from Box3D; a shape added afterwards with the update on is shown to replace it
  - Wheel radius (0.375 m) and width come from the export, and the typed vehicle read from skelly's part blocks and blueprint links matches the golden's driving section; content/vehicle_tuning.json's stand-ins each cite the pinned skelly commit, and the typed vehicle and the tuning refuse each bad case by name
  - The render contract draws meshes with per-part linear colour, mirrored placements that face their normals on screen, and see-through parts after the opaque ones, farthest first; light and blending are linear and encoded to sRGB once by the framebuffer the renderer verified at start, and a render check shows two overlapping half-opaque panes at sRGB (188, 0, 137) within 2
  - The showroom, an entry point of its own with no simulation, draws the subject the owner rules on sheet c3-s2-showroom in an orbit view; mise run smoke runs it and the game under Mesa's software driver in CI, reads GL_VERSION, captures through BMP, refuses a frame that does not show its subject, and publishes no frame
---

# slice/4x4-assembly-import

## Purpose
Load skelly's classic 4x4 from the pinned vehicle sources, assembled from its placements and skelly's blueprint, with mass, centre, inertia, wheel radius and driving values derived from them, hand its mass to Box3D through B, and draw it in a showroom of its own, extending the render contract S3 draws with; the C3 line's port of the Goose S2 (U-5JUORIEVP4L6RN6Z), whose acceptance it keeps (D-UJCKJY3HR4YHVRY7).

## Scope
In: reading the cached sources; the GLB subset reader; the assembly, skelly's mass rule and the golden; the typed vehicle and its cited tuning; the chassis mass handed to Box3D through B, mass data set last; the render contract's extension (meshes, per-part linear colour, mirrored placements, blending) and the framebuffer that encodes sRGB once, as this slice's own decision; the GL smoke under Mesa's software driver; the showroom as its own entry. Six pull requests, in DESIGN.md's order.
Out: the pins and the fetch (already on c3, D-HPCNBJNQ2VAZGZYY); the drivable body, wheel joints, suspension and the box count's cost (S4); the first production world (S3); the physics import boundary (W's first PR).

## Context & constraints
- The acceptance is the Goose S2's (D-UJCKJY3HR4YHVRY7), adapted as the milestone PLAN's S2 section says: Keep, Recompute, Ask, Drop.
- On c3 already: toolchain/vehicle-sources.json and mise-tasks/vehicle-sources (verified, digest-keyed cache), fixtures/classic_4x4_golden.json with tools/skelly-golden, fixtures/triangle.gltf.json, fixtures/cart.json, content/vehicle_tuning.json, content/showroom.json; S1's window, renderer and smoke (src/app, src/view, mise-tasks/smoke); darg's strict JSON reader (src/sim/content.c3).
- B (src/physics on origin/c3-b-box3d-binding) is reviewed and about to merge; PR 5 also waits on W's first PR for the simulation's import of the binding.
- S3's drawing waits on PR 1, the render contract; S2 owns that shared piece (PLAN.md, Wave A).
- The showroom's subject is the owner's (D-5JO7DWGY6YPT64RZ, no default): sheet c3-s2-showroom, unblocking this unit. Only PR 6 waits on it.
- Assets never enter the repo or a published artefact (D-JO7PNQYUUANSDMVD); render checks publish no frame (D-P4AFTHHRZTOZCRY4).

## Next
Initialize: the owner answers sheet c3-s2-showroom and the design is reviewed independently; then the gate to execute, and PR 1 (render contract) and PR 2 (GLB reader) start side by side.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the framebuffer that encodes sRGB once, with PR 1's evidence (D-YWWE2DED6BWR7HIY asks for it)
- [ ] decision: the game reads the fetch's extracted tree by pinned digest and does not verify again, though C3's std could hash and gunzip (D-HPCNBJNQ2VAZGZYY leaves it to the line)
- [ ] decision: the showroom's subject, as the owner rules on sheet c3-s2-showroom

## Log
- 2026-12-16 initialized
- 2026-12-16 designed: what the game reads from the cache, the GLB reader, the assembly, mass through B, the render contract, the sRGB framebuffer, the smoke and the showroom, in six PRs; the showroom question put to the owner (sheet c3-s2-showroom)
