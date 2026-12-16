---
date: 2026-12-16
read_if:
  - you capture headless evidence or measure frame time
  - you write the evaluation of C3
refs:
  - c3-vendor:libraries/sdl3.c3l/version.c3i
---

# L-TT4KOVHUOS4ALAVL Headless GL evidence on this host: Mesa gives a newer context than asked, llvmpipe floors a frame at 0.6 ms, and screenshots go through BMP

## Observation
Under Xvfb, a request for a GL 3.3 core context got 4.5 core from Mesa 25.0.7 (llvmpipe). A lit box on a ground slab at 1280x720 cost 0.6 to 0.8 ms a frame, a floor of software GL rather than a measure of C3. The host has no ffmpeg or ImageMagick, and SDL 3.2.10 has SDL_SaveBMP but not SDL_SavePNG, so the spike's evidence went BMP, then Pillow to PNG and GIF. No real GPU driver was tried.

## Why it matters
Tests that assume the requested GL version must read GL_VERSION; frame times under llvmpipe compare lines only on the same host and driver; and capture tooling must come from mise or Pillow, not the system.
