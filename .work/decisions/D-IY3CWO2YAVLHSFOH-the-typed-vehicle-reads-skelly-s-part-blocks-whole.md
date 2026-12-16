---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you read or add a driving value
  - you add a stand-in for a skelly code constant
  - the typed vehicle refuses a part
refs:
  - src/vehicle.goose#read
  - src/vehicle.goose#walk
  - src/vehicle_tuning.goose#cited
  - content/vehicle_tuning.json
  - src/tests/vehicle_tests.goose
---

# D-IY3CWO2YAVLHSFOH The typed vehicle reads skelly's part blocks whole, and stand-ins cite the pinned commit

## Context
skelly holds the driving values on its part items' `vehicle` blocks, except a few it keeps as drive-spike code constants (steering lock, spring, damping, drag).

## Decision
The typed vehicle reads roles, ratios, torques, brakes, tyre grip and suspension kind from skelly's part blocks and walks the drive as skelly's `carModelOf` does. It refuses what darg cannot drive (a track, an unspun wheel or a spinning non-wheel, a tyre-less wheel, an engine reaching no final drive) and every unknown key, rather than reading it partly. Each stand-in for a skelly code constant lives in tuning content with a `{ commit, file, symbol }` citation, whose commit must equal the skelly pin.

## Why
A part read partly drives wrongly without saying so. A stand-in that must cite the pinned commit cannot lose its origin, and moving the pin makes every stand-in be checked again.

## Consequences
That the cited file and symbol exist at the commit is not checked, as darg fetches only two of skelly's files. The stand-ins go once skelly moves them into content.
