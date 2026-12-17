---
phase: finalize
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
- criterion 1: F1 (devices::overlay_pressed, not scripted) and -overlay (main_test test_the_command_line_names_the_start_and_the_scripted_handbrake) toggle the panel; lines are overlay::lines, tested in overlay_test (full hand-worked text, negative zero, reverse and no engine, reload shown and wrapped, cuts to the screen's room); the sim read in src/assets/overlay_reading_test (4 tests: standing, full throttle, lifted, reading leaves the car as it was)
- criterion 2: placement and clipping in overlay_test (Panel.of at 1280x720, 1920x1080, 40x30, 8x8); framebuffer under smoke: test_gl_the_panel_inks_its_lines_over_a_darkened_backing_and_leaves_the_rest_of_the_sky and test_gl_a_frame_without_the_panel_is_the_sky_alone, both ok in mise run smoke (8 test_gl_ passed); frames in /scratch/agent1/darg/overlay-U-A7AIGN3QQQOSAJD3/chase (hidden) and chase-overlay (shown)
- criterion 3: content/font.json under its REUSE annotation (D-WFUCFJHPF5PVPCGE) is loaded from the content folder at start; font density case added to main_test (9th loader) and test_the_shipped_font_loads_in_the_bytes_asked_for; the last reload's result is the panel's reload row (refusal text wrapped, cut to FIELD_MOST); mise run check and fmt clean, mise run test 949 passed 0 failed, smoke exit 0

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: the font is loaded in main from the content folder, not into Content: a reload does not upload the atlas again, and a font in Content would let a reload swap what the GPU does not hold
- [ ] decision: overlay::Identity (start, override path) is the one value drive-and-feel extends with build mode, commit and tree id; the panel's rows come from overlay::lines and take it whole
- [ ] decision: what the car does not model is a constant in overlay.pmr, so the owner's list is one place in code until drive-and-feel gives the identity a home for it
- [ ] learning: a pilot keeps the command it told the car (Pilot.told) so the overlay reads what was commanded, never a device; the sim stays free of devices (D-F3G7J4PTL2L7V7IN)
- [ ] learning: pomar strictness met here: then only leaves; in is a keyword; split_byte only in for; str::join wants []Str; a mut Screen in a struct is reachable only through a *mut of the struct; a let mut settled once is a denied warning, so a block builds it
- [ ] learning: five dimensions: toolchain: mise install --locked still fails on node@26 only (B-BHJBRNZXU6N4I4XP), nothing else; development friction: the pomar warnings (settle mut in one expression, name bare bool arguments) cost three rounds on test fixtures; FFI: none, the panel crosses no Box3D boundary and reads the car through sim's reads; correctness: Reading.of is held to change nothing by a twin-run test, and text is cut so the screen's fixed quads cannot overflow; performance: the panel's text is made only in frames it is shown, in a 256 KB arena reset each frame; separating pomar from Box3D: overlay and its sim read sit wholly on the pomar side
- [ ] backlog: B-DI46W4OWPA3ANG2T is done but for putting the font in Content: density case and screen_bytes sizing are in; the lead decides whether Content still wants it given the decision above
- [ ] backlog: the sheet arena in main is exactly the sheet's size and the memory report flags it near cap at exit; give it slack or have GlyphAtlas.upload say its bytes
- [ ] process: the capture task has no way to pass -overlay; the shown frames were made by running the release binary by hand through tools/headless and tools/frames-to-media

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 panel text, its place in a frame and the sim read written and tested; main's loop and the framebuffer check next
- 2026-12-17 panel wired into main (F1, -overlay, last reload), font arena sized from font_files::bytes and screen_bytes, framebuffer tests under smoke; check, fmt, test 949/0 and smoke clean; ready to finalize
- 2026-12-17 phase execute → finalize
