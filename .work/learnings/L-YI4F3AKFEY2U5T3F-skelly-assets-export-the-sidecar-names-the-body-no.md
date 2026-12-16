---
date: 2026-12-16
read_if:
  - you read another part, model or vehicle from skelly's content
  - a skelly or skelly-assets pin moves
  - you set the 4x4's spawn height or a wheel's suspension rest position
refs:
  - src/content/placements.pmr
  - tools/skelly-golden/classic_4x4_golden.json
  - src/assets/pack_test.pmr
  - src/content/vehicle.pmr
  - src/content/glb.pmr
  - src/content/sidecar.pmr
---

# L-YI4F3AKFEY2U5T3F skelly-assets' export: the sidecar names the body node, blocks carry non-driving keys, the drivetrain is wired in the blueprint, and the rolling radius is the lowest box below the hub

## Observation
- Pack-wide, the body node is body:compound with a rotation for most models, not all (body:block, a carrier named differently; 11 models lack the rotation), so the sidecar's node names it. The current reader goes further than the pack: it requires a unit rotation on the body node (src/content/glb.pmr, read_body), so a pack model without one is refused; classic_4x4's models all load. classic_4x4 has 56 distinct models in 71 fittings, not the 62 first counted.
- No site carries a finish; a real release's unknown key is refused, and the real 4x4 loads.
- Skelly's driving blocks carry non-driving keys beside the driving ones (drops, obstruction, engineVoice, tyreVoice), set aside by name so a new driving key is still refused.
- The drivetrain is wired in the blueprint's drive links (engine, gearbox, transfer case, a shaft per axle), not in the parts, so a typed vehicle that ignores them is the same vehicle for any wiring.
- skelly's rolling radius is taken on the placed collision: for an upright wheel the depth of the lowest sidecar box below the hub, 0.375 m.
- The container wants chunks of four bytes, accessors aligned to their component size in view and buffer, and a BIN chunk at most three bytes past the buffer; the scene root and the node holding the mesh are checked, as an ancestor's transform would move the mesh off the sidecar's boxes.
- The pack is GNU tar with directory entries (3649 files).
- A placements site names its model by `part`, and the export is an assembly of parts, not one model. A body node's rotation is a -90 degree turn about y in the models that carry it, which must be applied or the part lies 90 degrees off its sidecar.
- The golden's four hubs are at y = 0.368 m against the 0.375 m rolling radius (the real-pack test), so the assembled pose sits 7 mm into level ground. S4's spawn must take that up in the suspension's rest position rather than treat the assembly as resting on the ground.

## Why it matters
Each is a place where reading skelly by what the design assumed gave a wrong or silently loose result. A pin bump should re-check them against the real files, since the tests run on the fetched pack.
