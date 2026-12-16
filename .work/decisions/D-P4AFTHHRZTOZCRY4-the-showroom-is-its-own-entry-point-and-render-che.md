---
status: accepted
date: 2026-12-16
read_if:
  - you add a view or an entry point
  - you add a render check or a screenshot to CI
refs:
  - content/showroom.json
supersedes:
  - D-DP6IB4CYJS2KLGGY
---

# D-P4AFTHHRZTOZCRY4 The showroom is its own entry point, and render checks never publish their frames

## Context
The imported vehicle needs to be looked at before it can drive, and the release's models may not be published (D-JO7PNQYUUANSDMVD). D-DP6IB4CYJS2KLGGY ran the render checks on Goose gfx's headless device, which the C3 line does not have: it draws with SDL3 and OpenGL (D-YD3AIBGP4RRUNQEF).

## Decision
The orbit view is its own entry point, `showroom`, with no simulation, not a mode of the game. Render checks never upload or publish their frames. How a check draws without a display on this line is for the slice that adds it.

## Why
The game then never needs the vehicle sources to start, and the frames show the release's models.

## Consequences
CI's render smoke proves each view draws its subject but publishes no picture of it.
