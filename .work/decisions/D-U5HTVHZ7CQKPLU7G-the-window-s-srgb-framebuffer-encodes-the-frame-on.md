---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you change the renderer's framebuffer, its start check or its blending
  - a driver refuses the sRGB framebuffer
refs:
  - src/gl/context.c3#verify_encoding
  - src/render_check/main.c3#main
---

# D-U5HTVHZ7CQKPLU7G The window's sRGB framebuffer encodes the frame once, verified at start

## Context
D-YWWE2DED6BWR7HIY fixes that light and blending are linear and the frame is encoded once, and leaves the GL frame that does it to the renderer slice. pomar chose a half-float target and an encode pass because its binding could not ask whether a window framebuffer was granted sRGB; this line's GL binding can, so the grant is checked rather than assumed.

## Decision
The window's own framebuffer, as the driver grants it by default, is used with GL_FRAMEBUFFER_SRGB on (the window does not ask SDL for an sRGB-capable visual: SDL 3.2.10's X11 window then fails to create in CI's container, and the grant is read at start anyway): shaders write linear light, GL encodes on write and blends in linear. Every windowed program verifies at start that the back buffer's colour encoding is sRGB, prints it beside GL_VERSION, and refuses to start otherwise. The half-float path stays the alternative for a driver that refuses the grant, as a replacement and never a second path beside this one.

## Why
One framebuffer and no pass is the least that can encode once: no second target, no resize handling, no full-screen pass whose cost shows under a software driver. The encode lives in the driver, where a mistake would be invisible, so the start check and the render check's panes are what make it a fact: the check reads the encoding, and only the panes show that blending happened in linear, since the encoding alone shows the format and not the pixels.

## Consequences
Mesa's software driver under Xvfb grants the sRGB framebuffer (the start line and the panes are what mise run smoke reads). The owner's own GPU agrees (turd1, Mesa 25.0.7, GL 4.6 core, sRGB framebuffer, the overlap (187, 0, 136) against (188, 0, 137), all six panes passing, at 46010ce), so the half-float path stays unused; a driver that refuses the grant moves the renderer to it under the same criterion.
