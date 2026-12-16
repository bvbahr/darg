---
status: accepted
date: 2026-12-16
read_if:
  - you change the stand-in body, the ground or their colours
  - you add a second reader of the stand-in's extent
refs:
  - content/tuning.json
  - content/look.json
  - src/sim/tuning.c3#parse_stand_in
  - src/view/look.c3#parse
  - src/sim/sim.c3
  - src/app/render.c3#Renderer.draw
---

# D-5QPQAKHDDV467M6W The stand-in body's numbers and the scene's colours are content, with one half-extent for collision and drawing

## Context
S1 moves a stand-in body before Box3D exists, and the pillars say a designer's number belongs in validated content, not in code.

## Decision
The stand-in body's numbers and the scene's colours and sizes are content: the tuning's `stand_in` section and the look's `ground` and `stand_in` sections, read by the loaders cued above. The stand-in has one `half_extent`, which both collision and drawing read.

## Why
A number in code is one only a programmer can change, so a designer edits these in the content files. One extent for collision and drawing cannot drift apart: a drawn body that differs from the one that collides would be a bug no test of either alone would see.

## Consequences
A change to the body's feel or look is a content edit. Whoever replaces the stand-in takes its sections with it. A new reader of the extent reads the one key, never a copy.
