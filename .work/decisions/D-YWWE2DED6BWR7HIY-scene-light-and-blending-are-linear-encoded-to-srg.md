---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you change the renderer, its targets or its colours
  - you draw see-through surfaces
refs:
  - content/look.json
supersedes:
  - D-EP52ZWMXUKWJNOT6
---

# D-YWWE2DED6BWR7HIY Scene light and blending are linear, encoded to sRGB once; the GL frame that does it is the renderer slice's call

## Context
glTF base colours are linear, the look's colours are picked on screen (sRGB), and the 4x4 has see-through glass. The Goose line drew into an RGBA16F target and encoded in a last full-screen pass because its gfx screen was plain RGBA8 and a copy needed one format on both sides; that reason does not carry to SDL3 and OpenGL. pomar's D-PLQFWLXNSOCVDPO6 (on origin/pomar) reached the same rule on GL 3.3 and chose a half-float framebuffer because an sRGB window framebuffer cannot be confirmed through its binding; it is context for the renderer slice, not a choice made here.

## Decision
The scene is lit and blended in linear light and encoded to sRGB exactly once on its way to the screen. The look's colours are decoded to linear at draw. See-through surfaces are drawn after the opaque ones, without writing depth, farthest first by their mesh's placed centre. Which GL framebuffer and pass realise the single encode is decided by the renderer slice.

## Why
Lighting and blending in sRGB darkens midtones and blends glass wrongly, and decoding and encoding more than once drifts colours. A model's primitives share one placement, so sorting by placement origin cannot order its panes.

## Consequences
The renderer slice records its framebuffer choice as its own decision, with the evidence that the driver gives what it asks for.
