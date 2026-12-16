---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - A licensed bitmap font as content, its licence in REUSE; render tests place and clip text; a test_gl_ check draws a line of it
  - Its PR into pomar merges after an astra review and green CI, with a learning on the five dimensions
---

# task/render-text

## Purpose
A screen-space layer of rectangles and glyphs in the render contract (S4 PLAN, render-text).

## Scope
In: the bitmap font as content with its loader (content/font.json, src/content/font.pmr, src/loader/font_files.pmr), and the screen layer in src/render (Screen, GlyphAtlas, the pass that draws them), laid out and clipped in whole pixels.
Out: the overlay's lines and panel, wiring the font into `Content` or `main` (overlay and game-drive own those), a way to pick the font at run time.

## Context & constraints
- The layer joins the render contract as an optional `screen` argument of `Renderer.draw`, so `stage::draw` and `main` are untouched; overlay passes its Screen through when it lands. It draws after the scene into the linear frame, before the sRGB encode (D-PLQFWLXNSOCVDPO6), so a colour is a `Colour` and a translucent panel blends in linear light.
- Everything in the layer is a quad drawn from the font's sheet, a rectangle from the sheet's cell of ink, so one shader and one draw call serve both and the CPU side (placement, clipping) is what tests read.
- `render` now imports `content/font`; content imports nothing of render, so the simulation's import check holds.
- The font is Spleen 8x16 2.3.0 (https://github.com/fcambus/spleen), BSD-2-Clause, Frederic Cambus: ASCII and Latin-1 (the degree sign is among them), a hollow box as the fallback glyph. It was chosen over the public-domain 8x8 IBM-derived font8x8 because its notice and SPDX tag are the author's own, where the latter's public-domain claim rests on a derivation from a vendor's font.

## Next
Green CI on PR #40, then merge. Overlay adds the font to `Content` (the density test of main_test covers loaders in `Content`; font_test holds the font's own).

## Evidence
- `tools/pomar test src`: 724 passed, 0 failed (font_test, font_files_test, screen_test hold the font's refusals, the sheet, placement, scale, line feeds, fallback, clip to the pixel and to a part of a magnified texel, the quads' vertices).
- `tools/smoke` (debug build, 30 frames twice, then the test_gl_ tests): (6 test_gl_ tests; the fourth is text over a coloured rectangle, checking inked and uninked pixels) `test_gl_a_line_of_text_is_drawn_on_the_pixels_the_font_inks_and_no_others`, `test_gl_text_is_cut_to_its_clip` and `test_gl_a_translucent_rectangle_blends_in_linear_light_and_stays_in_its_bounds` pass, each comparing every pixel of the frame to the font's own coverage. Flipping the shader's y axis fails all three.
- Criterion 2: astra reviewed PR #40 (five findings, all fixed in 6cc6a8b; re-review "ready to merge"); the five-dimension learning is L-N5LSLUEKIRJNFPLZ.
- A capture of a panel with lines at scales 1 and 3, a clipped line and the fallback glyph: /scratch/agent1/darg/U-GKLAA42MRME5B7FG/text-capture/text.png.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: text is drawn by the render contract as quads from one font sheet (glyphs and rectangles alike), laid out and clipped on the CPU in whole pixels, as an optional layer of `Renderer.draw` after the scene and before the sRGB encode. why: one shader and one call, blending in linear light with the scene, and what a frame shows is what the pure tests read. refs: src/render/screen.pmr, src/render/screen_pass.pmr, D-PLQFWLXNSOCVDPO6.
- [x] decision: the overlay font is Spleen 8x16 (BSD-2-Clause) kept as content/font.json, glyphs as rows of # and ., licence in REUSE.toml and LICENSES/. why: the author's own notice, rows a modder edits in place, a licence REUSE reads. refs: content/font.json, REUSE.toml.
- [x] learning (five dimensions): toolchain: pomar's check caught every shape error here (default parameters, own fields, block parameters) in one pass; `pomar test --run` filters by test name, so a module's tests are run by a word in them. development friction: `tools/pomar test` needs physics/box3d.sh build first in a fresh worktree; the first run says only that the link failed. FFI: the gl binding has what a textured quad pass needs (tex_image_2d with RED8, buffer_f32 on a dynamic buffer, attrib_f32), no raw pointer was written. correctness: a pixel-exact comparison of the whole frame against the font's own coverage found nothing wrong at scales 1 and 2 and failed all three GL checks when the y axis was flipped, so it holds. performance: not measured; the frame builds its quads' vertices into a buffer made at creation and streams them in one draw. separating pomar from Box3D: not touched. refs: src/render/screen_gl_test.pmr.
- [x] backlog: a font whose sheet would pass 1024 pixels tall cannot be written within a document's 64 KiB, so GlyphAtlas.upload asserts it where a loader refusal would be unreachable; revisit when DOCUMENT_MOST or the glyph bound grows.
- [x] backlog: overlay adds content/font.json to `Content` and its density case in main_test, and sizes `Screen.with_cap` from `screen_bytes`.
- [x] process: a worktree needs `physics/box3d.sh build` and `tools/fetch-vehicle` before `tools/pomar test` and `tools/smoke` run; the common brief could say so. (the lead's coder brief now says so)

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 font chosen: Spleen 8x16 2.3.0 (BSD-2-Clause, Frederic Cambus), set as content/font.json with its loader
- 2026-12-16 screen layer in src/render: quads from the font's sheet, optional screen argument of Renderer.draw, tests and test_gl_ checks green
- 2026-12-16 astra review fixes: licence notice verbatim in REUSE, fallback needs ink, surrogates refused, text-over-rectangle GL check, max-size font fixtures
- 2026-12-16 phase execute → finalize
