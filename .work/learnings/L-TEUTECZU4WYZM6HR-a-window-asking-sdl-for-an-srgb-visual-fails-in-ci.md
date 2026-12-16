---
date: 2026-12-16
read_if:
  - the sRGB start check or render-check fails on a driver
  - you add a window request for the framebuffer
refs:
  - src/gl/context.c3#verify_encoding
---

# L-TEUTECZU4WYZM6HR A window asking SDL for an sRGB visual fails in CI's container while the default visual is granted sRGB

## Observation
In debian:trixie with libSDL3 3.2.10 and Mesa 25.0.7 under Xvfb, asking SDL for SDL_GL_FRAMEBUFFER_SRGB_CAPABLE makes createWindow fail with "Invalid window driver data", though it passed on the development host. Without the request the default visual is granted sRGB, and Mesa's llvmpipe reports GL_SRGB for the back buffer's colour encoding. A half-opaque blend lands one step under the ideal (187 and 136 for 188 and 137), inside the check's 2. The owner's own GPU (turd1, Mesa 25.0.7, GL 4.6 core) granted sRGB too and read the same overlap (187, 0, 136).

## Why it matters
The request is not what decides whether the frame is encoded once; the start check that reads the grant is. A driver that grants it by default needs no request, and a request can make a window impossible where the grant would have been given.
