---
status: accepted
date: 2026-12-16
read_if:
  - you read another model or vehicle from the pack
  - a pin bump changes the pack's layout
refs:
  - src/content/assembly.pmr#model_path
  - src/content/sidecar.pmr#Sidecar.parse
  - src/assets/vehicle_load.pmr#Loaded.load
---

# D-TYZO6KTWMNTXDHV7 The pack's layout is a convention the loader enforces: the sidecar names the body node, a model's GLB is assets/models/<id>.glb, placements are vehicles/<id>.placements.json

## Context
Skelly-assets' export is mostly uniform but not wholly: the body node is body:compound for most models, not all, and the manifest (4.6 MB) lists paths the packer derives from ids.

## Decision
The GLB reader takes the body node's name from the sidecar, not a constant. A model's GLB path is assets/models/<id>.glb. The placements path is vehicles/<id>.placements.json by the packer's convention, not read from the manifest. One assembly path loads the vehicle for the physics and the drawing, and it enforces the convention: the sidecar's file and the manifest's path must agree with the derived one.

## Why
A constant node name fails on the models that differ. In the assembly, a path the sidecar or manifest can contradict would let one pack file be read as another. Deriving the placements path avoids parsing the manifest for what the packer fixes.

## Consequences
- A later release that moves a file is a load error, so the drawing and the physics never read different files; a consistent rename of a node is followed through the sidecar and is not an error. Revisit with the pin bump.
