---
status: accepted
date: 2026-12-16
read_if:
  - you change what a reset or restart reloads
refs:
  - src/drive/session.pmr#Built.build
---

# D-KUTOSF4ZIWJJDFT3 A reload refuses a changed scene vehicle or target count: the stage keeps its first look

## Context
The GL stage is built once from the first course and the loaded vehicle, and its meshes are untestable headless.

## Decision
A reload that changes the scene's vehicle or the course's target count is refused, saying restart; a refused reload takes the press and leaves the car put (DESIGN s3).

## Why
Redrawing would leave a stage that disagrees with the world, and a vehicle is not reloaded.

## Consequences
Surface colours and geometry edits show only after a restart, until the stage redraw (backlog) lands.
