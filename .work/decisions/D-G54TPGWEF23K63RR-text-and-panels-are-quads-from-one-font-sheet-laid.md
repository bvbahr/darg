---
status: accepted
date: 2026-12-16
read_if:
  - you draw text or a panel on screen
  - you change Renderer.draw or the screen layer
refs:
  - src/render/screen.pmr
  - src/render/screen_pass.pmr
  - src/render/render.pmr
---

# D-G54TPGWEF23K63RR Text and panels are quads from one font sheet, laid out on the CPU, drawn as an optional layer after the scene in linear light

## Context
S4's overlay shows speed, commands, wheel contact and tuning over the driven scene, and needs text and panels in the render contract.

## Decision
Everything in the screen layer is a quad drawn from the font's one sheet: a glyph from its cell, a rectangle from the sheet's cell of solid ink. Text is laid out and clipped on the CPU in whole pixels at an integer scale. The layer is an optional argument of `Renderer.draw`, drawn after the scene into the linear frame and before the sRGB encode.

## Why
One shader and one draw call serve text and panels alike, a translucent panel blends in linear light with the scene (D-PLQFWLXNSOCVDPO6), and what a frame shows is what the pure tests read, so placement and clipping are proven without a GPU. An optional argument leaves every existing caller unchanged.

## Consequences
Text cannot be scaled by fractions or rotated; the overlay does not need either. A Screen has a fixed capacity and panics when full, as DrawList does, so its user sizes it.
