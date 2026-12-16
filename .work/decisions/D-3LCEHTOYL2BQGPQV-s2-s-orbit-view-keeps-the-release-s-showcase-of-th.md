---
status: accepted
date: 2026-12-16
read_if:
  - you change what the orbit view or the showcase draws
  - you draw the drivable 4x4
refs:
  - src/assets/vehicle_load.pmr#Loaded.load
  - src/content/assembly.pmr#Assembly.build
---

# D-3LCEHTOYL2BQGPQV S2's orbit view keeps the release's showcase of the 4x4, and S4 draws exactly the parts it simulates

## Context
S2's fifth criterion says the assembled 4x4 is drawn in the orbit view. The view draws skelly-assets' placements for the vehicle (77 sites from 62 models, without the stowed spare), while the physics assembles skelly's build (71 fittings plus the spare as chassis kit, and four road wheels). The two descriptions of one car do not list the same parts.

## Decision
The owner accepted the release's showcase for S2 (answer accept-showcase, drive-calls/pomar-s2-showcase). S4 draws and drives the assembled body, and draws exactly the parts it simulates, the spare included.

## Why
The showcase proves the import, the drawing and the orbit view, which is what S2 owns; drawing the assembled build is work S4 does anyway when it builds the body, so doing it twice buys nothing.

## Consequences
- Until S4 lands, the picture and the mass come from two part lists; S4's criteria carry the obligation.
- B-BJUSX2YU7N7JEEFB (the spare on its carrier) is then S4's to settle with its drawing.
- S4's drawing landed early, in task showroom-from-assembly, so the two part lists are one: drawing the assembly did not wait for the body.
