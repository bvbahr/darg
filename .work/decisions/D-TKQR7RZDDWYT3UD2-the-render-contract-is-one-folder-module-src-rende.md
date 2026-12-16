---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you draw something new or change the renderer
  - you start the course or the vehicle slice
refs:
  - src/render/render.pmr#Renderer
  - src/render/camera.pmr#Camera.looking
  - src/stage/stage.pmr#draw
---

# D-TKQR7RZDDWYT3UD2 The render contract is one folder module, src/render, and what a slice shows lives apart from it

## Context
S1 draws a stand-in; S2 and S3 draw the course and the vehicle through the same transform, render and camera contract.

## Decision
The contract is the folder module src/render (Camera.looking, Mesh.upload, placing, Renderer with begin, draw and finish). What S1 shows lives in src/stage, outside the contract.

## Why
A folder module shares private names across its files, so GL handles stay private to the contract and no slice reaches past it. Keeping S1's scene out of it means later slices inherit only the contract, not S1's content.

## Consequences
- A new kind of thing to draw is a new caller of src/render, not a change to it, unless the contract itself grows.
