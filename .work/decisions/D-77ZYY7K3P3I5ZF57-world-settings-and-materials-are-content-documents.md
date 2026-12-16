---
status: accepted
date: 2026-12-16
read_if:
  - you add a world setting or a surface or tyre figure
  - you remove a stand-in vehicle
refs:
  - src/content/world_settings.pmr
  - src/content/materials.pmr
  - src/sim/physics_world.pmr#mix_friction
---

# D-77ZYY7K3P3I5ZF57 World settings and materials are content documents of their own; the friction rule is code

## Context
The shared world needs gravity, sub-steps, workers, contact and joint softness, and the tyre and surface figures that the friction callback multiplies.

## Decision
World settings and materials are content documents of their own (content/world_settings.json, content/materials.json), each with a loader, and not a section of the tuning document. The friction rule is code, in one pomar callback; the figures it multiplies are data.

## Why
Settings that every vehicle shares must survive when a stand-in vehicle's tuning is removed, and a figure kept as content can be changed by the owner and judged by a test without touching the rule.

## Consequences
- Removing the box car leaves the world settings and materials standing.
- No test asserts the dry figure; the callback is tested against the rule's product on the loaded figures.
