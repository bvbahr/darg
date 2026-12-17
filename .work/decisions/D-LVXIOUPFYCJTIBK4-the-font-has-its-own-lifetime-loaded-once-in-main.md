---
status: accepted
date: 2026-12-17
read_if:
  - you move the font into Content or let a reload swap it
refs:
  - src/main.pmr#play
---

# D-LVXIOUPFYCJTIBK4 The font has its own lifetime: loaded once in main, not in Content

## Context
The overlay needs a bitmap font in the screen layer. Content holds what a reload derives again, and backlog item B-DI46W4OWPA3ANG2T asked for the font to join it.

## Decision
The overlay font is read once from the content folder by main and kept for the run, beside the atlas and screen built from it. It is not a member of Content, so a reload never touches it.

## Why
A reload builds a new Content generation but does not upload the glyph atlas again, so a font in Content could change on disk and in memory while the GPU still holds the old sheet. The font's bounds are tested on their own: its density case in main_test and test_the_shipped_font_loads_in_the_bytes_asked_for. Restarting darg is how a changed font is taken.

## Consequences
A modder edits content/font.json and restarts darg; a reload does not show the change. Font loading has its own bound (font_files::bytes) and its own density case, and Content's documents stay those a reload can swap whole.
