---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you change the renderer, its targets or its colours
  - you draw see-through surfaces
refs:
  - src/render.goose#draw
  - src/render.goose#placed_centre
  - src/render.goose#linear
  - src/render_check.goose
---

# D-EP52ZWMXUKWJNOT6 The scene is lit and blended in linear light and encoded to sRGB once

## Context
glTF base colours are linear, the look's colours are picked on screen (sRGB), and the 4x4 has see-through glass. gfx's screen is plain RGBA8, and a copy needs one format on both sides.

## Decision
The scene is lit and blended in linear light into an RGBA16F target and encoded to sRGB once, in a last full-screen pass. The look's colours are decoded at draw. See-through surfaces are drawn after the opaque ones, without writing depth, farthest first by their mesh's placed centre.

## Why
Lighting and blending in sRGB darkens midtones and blends glass wrongly; an sRGB target would be decoded and encoded again on its way to the RGBA8 screen. A model's primitives share one placement, so sorting by placement origin cannot order its panes.

## Consequences
S1's game keeps its look but for slightly lighter midtones. The renderer needs RGBA16F render targets and refuses to start without them.
