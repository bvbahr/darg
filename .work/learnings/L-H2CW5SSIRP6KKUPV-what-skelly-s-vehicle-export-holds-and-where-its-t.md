---
date: 2026-12-16
read_if:
  - you read skelly's or skelly-assets' content or code
  - you place, pose or weigh a part from the release
refs:
  - src/assembly.goose#model
  - src/assembly.goose#rolling_radius
  - src/glb.goose
---

# L-H2CW5SSIRP6KKUPV What skelly's vehicle export holds and where its traps are

## Observation
- The release's export is an assembly: placements sites keyed `part` (not `model`), 62 models in one pack, sidecar parts holding massKg, centreOfMass and axis-aligned boxes, with no inertia and no hull.
- Every GLB body node carries a -90 degree y rotation that must be applied to match the sidecar frame.
- The classic 4x4's sites have no `finish`; they carry `swing` (animation) and `rides`, which a static import ignores or refuses by name.
- deadvox's rolling radius is the axle height minus the lowest collision box, 0.375 m for wheel_205r16, the wheel centre 7 mm below it, so the assembled pose sinks 7 mm into level ground.
- skelly's `vehicles.json` is generated from `vehicles.jsonnet` and embeds the release's sidecar parts and the blueprint; the driving values sit on the part items (`vehicle.engine`, `gearbox`, `finalDrive`, `split`, `lowRange`, `brake`, `suspension`, `antiRoll`, `tyre`, capability `steered`).
- skelly keeps the steering lock, spring and damping and body drag as drive-spike constants (`MAX_STEER_RADIANS`, `RAYCAST_TUNING`, `RESISTANCE`), and models solid axles with a slip-based tyre, which Box3D wheel joints do not map to one to one.
- Goose's Box3D binding discards a mass override when a shape is added or removed, so MassData goes on last; its inertia is about the centre of mass.
- The local skelly and skelly-assets checkouts lag their main by weeks; a first pass that read them concluded wrongly that the driving values and inertia did not exist.

## Why it matters
Each cost a wrong turn in the import. Read skelly and skelly-assets through git (`git fetch`, then `git show origin/main:<path>`), never from a checkout's working tree.
