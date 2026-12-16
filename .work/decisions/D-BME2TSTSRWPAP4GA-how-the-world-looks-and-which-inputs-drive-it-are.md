---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you add a tunable, a look or a binding
  - you write a content loader
refs:
  - content/scene.json
  - content/controls.json
  - src/content/reader.pmr
---

# D-BME2TSTSRWPAP4GA How the world looks and which inputs drive it are content, with loaders in src/content

## Context
darg keeps code as logic and content as moddable. S1 needs a window size, a camera, a light, a sky, the stand-in's shape and the keys and axes that drive it.

## Decision
They are documents, content/scene.json and content/controls.json, read by loaders in src/content that refuse a bad value by its key. Colours are sRGB as a picker gives them and lit in linear light in the shader.

## Why
A look or a binding changed by editing a document needs no build and no knowledge of the code; a loader that names the key it refuses keeps a modder's mistake readable.

## Consequences
- Each later slice adds its looks and bindings as content, under the document size bound of src/content/reader.pmr.
