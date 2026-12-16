---
date: 2026-12-16
read_if:
  - you set up GL, or provision a build or CI image
  - you write the evaluation of C3
refs:
  - c3-vendor:libraries/opengl.c3l/manifest.json
---

# L-W4Z77A4SPZGU4QU3 C3's vendor OpenGL binding links libGL although every call goes through its loader, and its function pointers are null until init returns

## Observation
The opengl.c3l binding at bd2c686 links GL while every call goes through opengl::init with SDL's loader, so libgl-dev must be installed to link, on CI too; a GL call before init returns is a null function pointer, with no compile-time hint.

## Why it matters
A build image without libgl-dev fails to link, and the renderer must order init before the first GL call.
