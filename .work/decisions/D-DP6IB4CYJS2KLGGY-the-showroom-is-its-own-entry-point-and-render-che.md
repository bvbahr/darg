---
status: accepted
date: 2026-12-16
read_if:
  - you add a view or an entry point
  - you add a render check or a screenshot to CI
refs:
  - src/showroom.goose#main
  - mise-tasks/render-smoke
---

# D-DP6IB4CYJS2KLGGY The showroom is its own entry point, and render checks run headless and unpublished

## Context
The imported vehicle needs to be looked at before it can drive, and the release's models may not be published (D-JO7PNQYUUANSDMVD).

## Decision
The orbit view is its own entry point, `showroom`, with no simulation, not a mode of the game. The render checks run on gfx's headless device and their frames are never uploaded.

## Why
The game then never needs the vehicle sources to start. A headless device needs no display server in CI, and the frames show the release's models.

## Consequences
CI's render smoke proves each view draws its subject but publishes no picture of it.
