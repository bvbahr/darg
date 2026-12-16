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
DESIGN.md is reworked from skelly origin/main. Implementation waits on the lead recording the two pin decisions and the owner's answer on the dry 1687.0 kg mass (DESIGN, open question 1). The success criteria above still speak of an upstream mass tool and of listing missing driving values; the lead updates them to skelly's `assembledVehicle` golden and to DESIGN's table.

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
- [ ] decision: pin skelly's vehicle content beside the release, amending D-QK4BZOW25UVCVYZ7 (which names only the skelly-assets release) to "pinned skelly-assets release and the skelly content built on it": a darg pin file adds `roobie/skelly` commit 2fef84e1f1f1b199e4f4ebc94c8db9ffcfde8fa5 with the sha256 of `packages/mods/skelly.ground-vehicles/vehicles.json` (4a29863b...) and of `tools/skelly-assets/release.json` (5cdfec31...), both fetched by raw URL at that commit outside Goose into the digest-keyed cache and never committed; the fetch step refuses a skelly commit whose `release.json` tag, commit or archive digests differ from darg's skelly-assets pin, and the loader refuses a part whose `vehicles.json` model parts or blueprint `at`/`part`/`mirror` differ from the release's sidecar and placements (all equal today); licence: skelly is EUPL-1.2 like darg, the numbers inside derive from CC-BY-NC-SA-4.0 assets, so published builds carry the release credits (D-JO7PNQYUUANSDMVD)
- [ ] decision: the assembly is skelly's: the blueprint's 71 fittings plus the stowed spare as rigid chassis kit (owner), four road wheels separate; it weighs skelly's 1687.0 kg dry (the six liquid sites, 98.0 kg, are vessel contents), not the 1785.0 kg kerb weight of the release's tool (owner to confirm)
- [ ] decision: darg takes mass, centre and inertia by skelly's `assembledVehicle` rule (each part's mass spread over its boxes by volume, cuboid plus parallel-axis about the build centre, diagonal only), 3068 / 3206 / 655 kg m2 whole and 2879 / 2972 / 582 for the chassis without road wheels; it is 2 to 6 % above darg's earlier re-centred box method and the mesh integral, which is within the method's few-percent limit, and is golden-tested against skelly's own code at the pin
- [ ] decision: S4's driving values are read from skelly's part `vehicle` blocks (roles, ratios, torques, brakes, tyre grip, suspension kind), and only the steering lock (0.5 rad), spring (2 Hz, ratio 0.7) and drag, which skelly keeps as drive-spike constants, are darg tuning that cites them
- [ ] learning: the export is an assembly: 77 placements sites (key `part`, not `model`), 62 models in one pack, sidecar parts hold massKg, centreOfMass and axis-aligned boxes (no inertia, no hull); every GLB body node carries a -90 degree y rotation that must be applied to match the sidecar frame
- [ ] learning: the release's classic 4x4 has no site `finish`; sites carry `swing` (animation) and `rides`, which a static import ignores or refuses by name
- [ ] learning: deadvox's rolling radius is the axle height minus the lowest collision box, 0.375 m for wheel_205r16, with the wheel centre 7 mm below that, so the assembled pose sags 7 mm into level ground
- [ ] learning: tyres and rims overlap the axle and brake boxes by design, so the wheel bodies must not collide with the chassis body
- [ ] learning: Goose's Box3D discards a mass override when a shape is added or removed, so MassData goes on last; MassData.inertia is about the centre of mass
- [ ] learning: research must read skelly's and skelly-assets' latest main through git (`git fetch`, then `git show origin/main:<path>`, `git grep … origin/main`), because the local checkouts lag by weeks; the first pass of this slice read stale ones and wrongly concluded the driving values and inertia did not exist
- [ ] learning: skelly's `vehicles.json` is generated from `vehicles.jsonnet` and embeds the release's sidecar parts and the blueprint; for the classic 4x4 it equals the release (56 parts, 71 fittings), skelly's gitlink and `tools/skelly-assets/release.json` both say v0.19.0, and the driving values sit on the part items (`vehicle.engine`, `gearbox`, `finalDrive`, `split`, `lowRange`, `brake`, `suspension`, `antiRoll`, `tyre`, capability `steered`)
- [ ] learning: skelly keeps the steering lock, spring rate and damping and body drag as drive-spike constants (`MAX_STEER_RADIANS`, `RAYCAST_TUNING`, `RESISTANCE`), not as content, and models solid axles with a slip-based tyre, which Box3D wheel joints do not map to one to one
- [ ] backlog: ask skelly to move the steering lock, spring rate, damping and rest length into part content, and the inertia into its export if it wants darg to read rather than recompute them
- [ ] backlog: measure about 750 box shapes on one dynamic body (cost, thin-slab tunnelling at road speed) and merge boxes if needed, without changing MassData

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 research: v0.19.0 fetched under /scratch, 62 GLBs surveyed, mass and inertia aggregated against upstream's tool, DESIGN.md filled
- 2026-12-16 Owner (s2-import sheet): spare keeps its mass and collision on the chassis, only four wheels roll; inertia and driving values come from skelly, whose main has them (vehicles.json in skelly.ground-vehicles, items schema, driveSpike carModel's assembled inertia), so the gap list and the inertia method are to be redone from there.
- 2026-12-16 redesign: read skelly origin/main 2fef84e1 and skelly-assets origin/main through git; DESIGN.md now takes the driving values and inertia from skelly's vehicles.json and `assembledVehicle` (skelly figure 3068 / 3206 / 655 whole, 2879 / 2972 / 582 chassis, 1687.0 kg dry), adds the skelly content pin, and lists what skelly still lacks
