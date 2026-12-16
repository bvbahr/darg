---
status: accepted
date: 2026-12-16
read_if:
  - you read or change a tyre's grip
refs:
  - src/sim/rig.pmr#tyre_of
---

# D-7RVAN5YMEFSG4HGJ The 4x4's tyre grip is the typed vehicle's, not materials.json's

## Context
The tyre's grip exists twice: in vehicles.json on the typed vehicle, and in materials.json as a duplicate owned by the tuning-integration work.

## Decision
The rig reads grip from the typed vehicle (lateral 0.75, longitudinal 0.8), never from materials.json.

## Why
One source per figure: the vehicle states its tyre, and a bump of the skelly pin must change the car and not a copy of it.

## Consequences
The materials.json duplicate is tuning-integration's to remove. Until then a change there does not reach the 4x4.
