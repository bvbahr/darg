---
date: 2026-12-16
read_if:
  - you test a world setting
  - you change the friction callback
refs:
  - src/sim/physics_world.pmr#mix_friction
  - src/sim/workers_fixture.pmr
---

# L-Z2GLHLWE6XCE6QHU Box3D's friction mixing is set at world creation and the contact tuning cannot be read back

## Observation
Box3D takes its friction mixing as a world callback set at creation. b3World_Get functions exist for gravity, worker count and maximum speed but not for the contact tuning, so a test cannot read the contact settings back and instead measures their effect.

## Why it matters
A test that must show a setting reached the world has to run a scene and read the behaviour, not call a getter. Revisit if the pinned Box3D gains getters.
