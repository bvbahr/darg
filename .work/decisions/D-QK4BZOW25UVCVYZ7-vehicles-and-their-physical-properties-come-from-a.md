---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you import a vehicle, a model or its mass, centre or collision
  - you are about to hand-write a vehicle's physical value in darg
  - you change which skelly-assets release darg pins
refs:
  - skelly:packages/deadvox/docs/vehicles.md
  - skelly-assets:docs/decisions/0002-model-frame.md
  - skelly-assets:models/vehicles/classic_4x4.libsonnet
---

# D-QK4BZOW25UVCVYZ7 Vehicles and their physical properties come from a pinned skelly-assets release

## Context
The lead's kickoff default was primitive visuals, with skelly-assets only as an experiment. The owner overruled it: darg uses skelly-assets from the start, physical properties included (kickoff sheet, question defaults).

## Decision
Vehicles come from a pinned skelly-assets release: their models and their exported physical properties (mass, centre of mass, collision). The first vehicle is the classic 4x4. darg authors no second copy of these values; a value the export lacks is added to the export, not hand-written in darg.

## Why
skelly keeps one physical authority per vehicle, the export, so that disassembly, inventory and fitting share one identity (skelly:packages/deadvox/docs/vehicles.md, "Export contract"). A second copy in darg would drift from it. A real vehicle at published dimensions and kerb weight is also a dependable yardstick for judging feel.

## Consequences
- Milestone 1 needs an import path from the release's files into Goose physics and gfx, in glTF's frame (+z forward, +y up), so no axis conversion is needed.
- What the export lacks for driving (tyre, suspension, drivetrain values) must be added upstream in skelly-assets, or decided as darg-side tuning content, case by case.
- The assets are CC-BY-NC-SA-4.0, which matters before anything is published.
