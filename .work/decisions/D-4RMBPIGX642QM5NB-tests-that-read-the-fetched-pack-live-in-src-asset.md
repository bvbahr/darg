---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you write a test that reads the skelly pack
  - a world test needs a body's velocity or spin
refs:
  - src/assets/classic_fixture.pmr#Fetched
  - src/sim/scenario_fixture.pmr#body_angular_velocities
---

# D-4RMBPIGX642QM5NB Tests that read the fetched pack live in src/assets and share assets/classic_fixture

## Context
The import check lets sim and content files import only sim, content and a short list of std modules, with no std/os, and only sim may import the Box3D binding. A test that reads the fetched skelly pack needs std/os and a sim world.

## Decision
Tests that read the fetched pack live in src/assets and share setup through assets/classic_fixture. Reads of a body's velocity or spin go through scenario_fixture, never the binding.

## Why
The rule keeps the simulation free of the device and the OS; putting pack tests where that rule does not apply keeps them honest without loosening it.

## Consequences
New pack-reading tests join src/assets. A world test that needs a physics reading adds an accessor to scenario_fixture, as the recovery check did for angular velocity.
