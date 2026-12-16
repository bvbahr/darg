---
status: accepted
date: 2026-12-16
read_if:
  - you change or replace the font
  - you package darg for distribution
refs:
  - content/font.json
  - REUSE.toml
  - src/content/font.pmr
---

# D-WFUCFJHPF5PVPCGE The overlay font is Spleen 8x16 under BSD-2-Clause, kept as editable content with its notice in REUSE

## Context
The overlay needs a bitmap font whose licence REUSE can state, kept as content a modder can edit.

## Decision
The font is Spleen 8x16 2.3.0 (BSD-2-Clause, Frederic Cambus), kept as content/font.json with glyphs as rows of `#` and `.`, its copyright notice and provenance in REUSE.toml and the licence text in LICENSES/.

## Why
Its notice and SPDX tag are the author's own words, where the public-domain font8x8's claim rests on a derivation from a vendor's font. Rows of characters are editable in place without a converter, and the loader is font-agnostic, so another font is a content change.

## Consequences
Any binary distribution of darg must carry the copyright notice and the licence text with it, as BSD-2-Clause requires.
