---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A skelly-assets release is pinned by tag and digest (manifest and every needed pack archive) and fetched into a digest-keyed cache outside the repo
  - A headless test loads the classic 4x4 from its placements through a GLB reader limited to the exporter's subset, and malformed input is refused with a clear error
  - Mass, centre and inertia are aggregated from the placed parts (mirroring handled, spare excluded, wheels separate) and agree with skelly-assets' mass tool within a stated tolerance
  - Wheel radius is derived from the export, and each driving value the export lacks is listed as upstream or darg tuning
  - The assembled 4x4 is drawn in an orbit view, and a software-Vulkan render smoke test runs in CI
---

# slice/4x4-assembly-import

## Purpose
Load skelly-assets' classic 4x4 from a pinned release, assembled from its placements, with mass, centre, inertia and wheel radius derived from the export, and draw it, so S4 can build a drivable body from it.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.


## Next
Rework the design from skelly origin/main: where each driving value and the inertia come from, how darg pins that content beside the skelly-assets release, and darg's inertia figure checked against skelly's assembledBuild. Starts when a slot frees.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: pin skelly-assets by tag, commit and the sha256 of manifest.json and each pack archive in a darg pin file (the manifest holds no file hashes); v0.19.0 / c371682c; fetch, verify and extract run outside Goose (no hash, gunzip or spawn in its stdlib) into a digest-keyed cache under /scratch locally
- [ ] decision: "spare excluded" means the stowed spare is not a wheel body but stays on the chassis as rigid kit, so the 4x4 weighs the upstream kerb 1785.0 kg at 48.7 % front; dropping it gives 1758.4 kg and 49.7 %, outside upstream's range (owner to confirm)
- [ ] decision: the chassis inertia is aggregated from the sidecar collision boxes (each part's mass spread by box volume, re-centred on the exported centre, parallel-axis summed), within 0.2 to 4 % of a mesh integral, while point masses come out 18 to 60 % low
- [ ] learning: the export is an assembly: 77 placements sites (key `part`, not `model`), 62 models in one pack, sidecar parts hold massKg, centreOfMass and axis-aligned boxes (no inertia, no hull); every GLB body node carries a -90 degree y rotation that must be applied to match the sidecar frame
- [ ] learning: the release's classic 4x4 has no site `finish`; sites carry `swing` (animation) and `rides`, which a static import ignores or refuses by name
- [ ] learning: deadvox's rolling radius is the axle height minus the lowest collision box, 0.375 m for wheel_205r16, with the wheel centre 7 mm below that, so the assembled pose sags 7 mm into level ground
- [ ] learning: tyres and rims overlap the axle and brake boxes by design, so the wheel bodies must not collide with the chassis body
- [ ] learning: Goose's Box3D discards a mass override when a shape is added or removed, so MassData goes on last; MassData.inertia is about the centre of mass
- [ ] backlog: ask skelly-assets to export steering lock, suspension travel and rates, engine torque, gearbox and final-drive ratios, brake torque and per-part inertia (today only comments and authoring constants hold them)
- [ ] backlog: measure about 750 box shapes on one dynamic body (cost, thin-slab tunnelling at road speed) and merge boxes if needed, without changing MassData

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 research: v0.19.0 fetched under /scratch, 62 GLBs surveyed, mass and inertia aggregated against upstream's tool, DESIGN.md filled
- 2026-12-16 Owner (s2-import sheet): spare keeps its mass and collision on the chassis, only four wheels roll; inertia and driving values come from skelly, whose main has them (vehicles.json in skelly.ground-vehicles, items schema, driveSpike carModel's assembled inertia), so the gap list and the inertia method are to be redone from there.
