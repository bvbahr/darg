---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you place, move or orient anything in the world
  - you import a model or write a command, camera or layout
refs:
  - src/frame.goose
---

# D-3AVGS3PLOADD4OHI darg's world frame is glTF's: +z forward, +y up, metres

## Context
The vehicles come from skelly-assets' glTF exports (D-VI6GHHVTED4CSCEW); S1's first loop had forward as -z.

## Decision
darg's world frame is glTF's: +z forward, +y up, metres, defined in one place.

## Why
The imported models then need no axis conversion, so there is no second frame for code to translate between, and no place for a sign error to hide.

## Consequences
Commands, cameras, the course layout and the vehicle import all speak this frame.
