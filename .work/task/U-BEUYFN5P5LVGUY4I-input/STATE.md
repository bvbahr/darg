---
phase: finalize
parent: U-CZPIW4VEQATBJEAG
owner:
  - claude
created: 2026-12-16
success_criteria:
  - Trigger deadzone beside the stick's, rescaled to reach 1; a pad pulled out reads as all zeros
  - Keyboard steering at a rate to the lock and back, less lock with speed, from content/tuning.json; seconds and speed as arguments
  - content/controls.json binds handbrake, reset, restart, overlay, the chase camera's turn, zoom and recentre, and any reload key Q7 settles; each reset or restart press is kept until exactly one step takes it
  - bindings_test holds each rule with a mutation that fails it
  - Its PR into pomar merges after an astra review and green CI, with a learning on the five dimensions
---

# task/input

## Purpose
Keys and pad into a command a person can drive with (S4 PLAN, input).

## Scope
In: the device side of driving and of the chase camera: trigger deadzone, keyboard steering assistance, handbrake, reset, restart, overlay and the chase camera's turn, zoom and recentre, as content and as pure bindings with tests.
Out: acting on a reset, restart or overlay press (game-drive), the chase camera itself (chase-camera), the reload (tuning-integration).

## Context & constraints
- Q7(a) holds: reset and restart are the two commands and there is no third key, so restart is Backspace and the pad's Start (DESIGN §2; F5 is Q7(b)'s). Presses of one action between two steps are one: reset and restart are idempotent at a step and DESIGN's exactly-once rule is per step. The press latch is `bindings::Presses`, taken once per step with `devices::take_presses`; main takes and drops it until game-drive acts on it.
- The chase camera's mouse turn is the free camera's one mouse look button (a second button would need its own pointer hold); its stick axes and zoom buttons are `content/controls.json`'s.
- The key steering's wheel is the caller's to carry between frames (`bindings::Driven.keys_steer`), so the simulation never reads a device (D-F3G7J4PTL2L7V7IN).

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Green CI on PR #39, then merge; game-drive then wires the presses, the chassis speed and the chase view.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- tools/pomar test src: 723 passed, 0 failed (box3d.sh test 92 passed); tools/check clean; tools/smoke 2 passed. bindings_test holds each rule (trigger zone, rescale, key steer rise/fall/half-lock/reverse/stop-on-goal, stick untouched, handbrake, press latch, chase view) and each was run against a mutation that failed it; devices_test drives a virtual pad for unplug-to-zeros, press latch and chase readings.
- review fixes: restart is Backspace/Start (Q7a); bindings_test uses fall 0.25 and half speed 25 (shipped 0.2, 20) and asserts speed through drive; devices_test pushes keyboard R, F1, C, Backspace and repeats. 725 passed, 0 failed; check, smoke pass. Mutations failed: drive speed 0, fall hardcoded 0.2, half speed hardcoded 20, note_key reset/overlay dropped.
- Criterion 5: astra reviewed PR #39 (four findings: three fixed, press coalescing kept as D-ST72VUWVRY4FZCSU; re-review "ready to merge", its two nits fixed in 3ca3835); the five-dimension learning is L-PHCE3U5UFAKX3DS6.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [x] learning: five dimensions - toolchain: tools/pomar test needs physics/box3d.sh test run first in a fresh build folder; development friction: a pomar fn returning a type of its module must be declared on the type (fn T.name), bare bool arguments warn so tests name them; FFI: SDL virtual joystick buttons coalesce between updates, a test must pump between a press and its release; correctness: a coalesced press and release is never seen, so latch on the down event; performance: none seen; separation from Box3D: input touches none of it.
- [x] backlog: owner to judge keyboard steering feel (0.35 s rise, 0.2 s fall, half lock at 20 m/s) and the pad's button layout on a real pad (B-ATUWHLHXZDVQNXX2)
- [x] decision: presses of one action between two steps are one; reset and restart are idempotent at a step and DESIGN's exactly-once rule is per step, so test_two_presses_before_a_step_are_one stays. refs: src/input/bindings.pmr#merged

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 input bindings, controls and tests done; presses latched, not yet acted on
- 2026-12-16 review fixes: Backspace restart, tuning fixture apart from shipped, keyboard press tests
- 2026-12-16 re-review: Backspace repeat tested after the first take; stick assertions at the fixture's 25 m/s
- 2026-12-16 phase execute → finalize
