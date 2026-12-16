---
status: accepted
date: 2026-12-16
read_if:
  - you read another model or vehicle from the pack
  - a pin bump changes the pack's layout
refs:
  - src/content/assembly.pmr#model_path
  - src/content/sidecar.pmr#Sidecar.parse
  - src/assets/vehicle_look.pmr#VehicleLook.load
---

# D-TYZO6KTWMNTXDHV7 The pack's layout is a convention the loader enforces: the sidecar names the body node, a model's GLB is assets/models/<id>.glb, placements are vehicles/<id>.placements.json

## Context
Skelly-assets' export is mostly uniform but not wholly: the body node is body:compound for most models, not all, and the manifest (4.6 MB) lists paths the packer derives from ids.

## Decision
The GLB reader takes the body node's name from the sidecar, not a constant. A model's GLB path is assets/models/<id>.glb and its sidecar must say so. The placements path is vehicles/<id>.placements.json by the packer's convention, not read from the manifest.

## Why
A constant node name fails on the models that differ, and a path the sidecar can contradict would let one pack file be read as another. Deriving the placements path avoids parsing the manifest for what the packer fixes.

## Consequences
- A later release that moves a file or renames a node is a load error naming the file, to be revisited with the pin bump.
