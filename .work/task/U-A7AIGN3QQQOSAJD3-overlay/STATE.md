---
phase: execute
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-17
success_criteria:
  - F1 and -overlay toggle the panel; its lines (DESIGN §3 Overlay) come from a pure function tested in overlay_test
  - Text placement and clipping tested as the draw list's; a framebuffer check under smoke shows the panel's pixels where its lines are and none when hidden
  - The font is content under its own licence line (REUSE); the last reload's result shows on the panel
---

# task/overlay

## Purpose
What the owner sees while driving and tuning: a panel toggled by F1 or -overlay that reads the sim and changes nothing

## Scope
In: the panel's lines as a pure function (src/overlay), the read of the sim into them, the panel's place in a frame, F1 and -overlay in main's loop, the font loaded from content/font.json into the screen layer, the last reload's result, the framebuffer check
Out: the identity block's build mode, commit, tree and content tree id (drive-and-feel, which extends overlay::Identity); the font's own content and licence line (they exist, D-WFUCFJHPF5PVPCGE); legibility (the owner's, on drive-and-feel's sheet)

## Context & constraints
render-text's screen layer, glyph atlas and font.json are on pomar; overlay uses them and leaves src/render alone. The simulation reads no device (D-F3G7J4PTL2L7V7IN): the panel reads the car through sim's public reads and changes nothing. The font is not a tuning document, so it is loaded once at start and not through the override or a reload.


## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 panel text, its place in a frame and the sim read written and tested; main's loop and the framebuffer check next
