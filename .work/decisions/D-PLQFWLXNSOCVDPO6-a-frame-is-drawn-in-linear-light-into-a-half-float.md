---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you add a draw that blends or a colour to the render contract
  - you consider an sRGB window framebuffer or tone mapping
refs:
  - src/render/colour.pmr#Colour
  - src/render/linear_frame.pmr#LinearFrame
---

# D-PLQFWLXNSOCVDPO6 A frame is drawn in linear light into a half-float framebuffer and encoded to sRGB once, and colours are linear RGBA

## Context
The 4x4's glass blends, and glTF gives colours in linear light while content gives sRGB. S1 drew with a 2.2 power, which blends in the wrong space.

## Decision
The render contract's colours are linear RGBA (Colour), made from sRGB content by sRGB's exact transfer function or taken as glTF's linear factors. A frame is drawn and blended into a linear half-float framebuffer and encoded to sRGB in one full-window pass.

## Why
Asking the window for an sRGB-capable framebuffer holds only where the driver grants it, and the gl binding has no query to confirm the grant, so the fallback would go untested. The linear frame is one path every GL 3.3 driver supports and CI exercises, and it is where tone mapping lands later.

## Consequences
- S1's scene shifts slightly in tone, since the 2.2 power is gone.
- A mirrored draw sets its front face per draw from the transform's determinant; glTF alpha counts only for alphaMode BLEND.
