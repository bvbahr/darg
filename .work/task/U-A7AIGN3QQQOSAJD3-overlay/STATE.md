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
- review fixes: Pilot.told kept through a zero-step frame (pilot_test), Standing.after carries F1 and the kept reload (overlay_test, 2 tests), first/holds_at_most walk to the cut (overlay_test), font's own refusal per density case, forward-gear assertion, wording 'no override'; each rule's removal fails its test
- round 2: first/holds_at_most advance by utf8::decode(...).size as chars_count and the renderer do; test_malformed_bytes_count_one_character_each_as_the_renderer_does (70000 stray 0x80, truncated sequence, overlong lead, lines held to COLUMNS); skipping continuation bytes again fails it
- astra review: round 1 ready after 6 fixes, round 2 ready after the malformed-UTF-8 walk and a backlog path; both in dcedade, checked by the lead against them
- CI green on 3e3f7fe (pomar merged); merged (#78)

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] decision: the font has its own lifetime, loaded once in main and not in Content (D-LVXIOUPFYCJTIBK4)
- [x] decision: overlay::Identity as the one value drive-and-feel extends, and the unmodelled list as a constant: implementation reasons, kept in the code comments, no record
- [x] learning: Pilot.told keeps what the car was last told: an implementation reason, in its code comment, no record
- [x] learning: pomar strictness and the five dimensions, folded into one record (L-SWACU3XLX6VX6V5Y)
- [x] backlog: B-DI46W4OWPA3ANG2T answered by D-LVXIOUPFYCJTIBK4 and dropped
- [x] backlog: the sheet arena at its cap is fine by contract: no item
- [x] process: mise run capture passing flags such as -overlay is recorded as B-L6MOW4MIJYZVGQ2N

## Log
- 2026-12-17 initialized
- 2026-12-17 phase initialize → execute
- 2026-12-17 panel text, its place in a frame and the sim read written and tested; main's loop and the framebuffer check next
- 2026-12-17 panel wired into main (F1, -overlay, last reload), font arena sized from font_files::bytes and screen_bytes, framebuffer tests under smoke; check, fmt, test 949/0 and smoke clean; ready to finalize
- 2026-12-17 phase execute → finalize
- 2026-12-17 phase finalize → execute
- 2026-12-17 phase execute → finalize
