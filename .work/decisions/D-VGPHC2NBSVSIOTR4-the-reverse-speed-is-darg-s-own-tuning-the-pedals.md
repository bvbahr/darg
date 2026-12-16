---
status: accepted
date: 2026-12-16
read_if:
  - you add a figure to vehicle_tuning.json
refs:
  - content/vehicle_tuning.json#pedals
---

# D-VGPHC2NBSVSIOTR4 The reverse speed is darg's own tuning, the pedals group of vehicle_tuning.json

## Context
D-FPHPJDPBSYO2GXX2 (the Goose line's drive) turns a brake pedal alone into reverse below 1 m/s. Skelly keeps no such figure.

## Decision
The reverse speed is the `pedals` group of content/vehicle_tuning.json, darg's own tuning, and reaches the drive through the rig's Train.

## Why
A figure of darg's gameplay belongs in content, which is moddable, and not in the pack skelly pins or in code.

## Consequences
A refusal of a non-positive value is tested in vehicle_tuning_test; changing the speed is a content edit.
