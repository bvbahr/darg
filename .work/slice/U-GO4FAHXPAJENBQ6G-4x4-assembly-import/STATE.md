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
First PR (branch pomar-s2-reader): pins and fetch, the GLB reader, the typed vehicle from the export's driving values. Waiting on the owner: the tar reader (archive files are unpacked by a temporary system-tar helper meanwhile), the golden fixture, the Box3D hand-off (B), the render extension.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 criteria and DESIGN.md carried from the Goose line's S2 (U-5JUORIEVP4L6RN6Z) and its run on branch slice/4x4-assembly-import, adapted to pomar: S1's fetch step, the archive read in pomar, the hand-off checked through B's binding
- 2026-12-16 design review (astra): GNU tar subset tested on the real archive, readers take bytes, mass-flag controls, framebuffer assertion, owner of the render extension; the golden committed minimal with generator and provenance
- 2026-12-16 phase initialize → execute
- 2026-12-16 execute: tools/fetch is the one digest-verified download (pomar uses it too); toolchain/vehicle-sources.json pins the four files
- 2026-12-16 execute: GLB subset reader (bytes in, node named by the sidecar), one test per refusal; std/bin joins the reviewed list
- 2026-12-16 execute: pin file reader and the release.json agreement check, with the cache of fetched files
