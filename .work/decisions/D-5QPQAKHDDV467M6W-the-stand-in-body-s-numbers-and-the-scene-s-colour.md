---
status: accepted
date: 2026-12-16
read_if:
  - you change the stand-in body, the ground or their colours
  - S2 replaces the stand-in with Box3D and the vehicle section
refs:
  - content/tuning.json
  - content/look.json
  - src/sim/tuning.c3#parse_stand_in
  - src/view/look.c3#parse
---

# D-5QPQAKHDDV467M6W The stand-in body's numbers and the scene's colours are content, with one half-extent for collision and drawing

## Context
S1 moves a stand-in body before Box3D exists, and the pillars say a designer's number belongs in validated content, not in code.

## Decision
The stand-in body's push, brake, drag, spawn height and extent are the tuning's `stand_in` section. The ground's and body's colours and the ground's size are the look's `ground` and `stand_in` sections. The one `stand_in.half_extent` is both the collision extent and the drawn size.

## Why
A number in code is one only a programmer can change. One extent for collision and drawing cannot drift apart.

## Consequences
S2 replaces the body with Box3D and the vehicle section, and the stand_in sections go with it. Until then a change to the body's feel or look is a content edit.
