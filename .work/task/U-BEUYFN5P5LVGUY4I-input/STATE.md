---
phase: execute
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
- Q7(a) holds: reset and restart are the two commands and there is no third key, so F5 is restart. The press latch is `bindings::Presses`, taken once per step with `devices::take_presses`; main takes and drops it until game-drive acts on it.
- The chase camera's mouse turn is the free camera's one mouse look button (a second button would need its own pointer hold); its stick axes and zoom buttons are `content/controls.json`'s.
- The key steering's wheel is the caller's to carry between frames (`bindings::Driven.keys_steer`), so the simulation never reads a device (D-F3G7J4PTL2L7V7IN).

## Next
<!-- The cursor of the unit being worked: what is about to happen, and for a held unit the reason first.
     Rewrite it freely. A unit with open children keeps none: its present is its children. -->
Review, then game-drive wires the presses, the chassis speed and the chase view.

## Evidence
<!-- Proof against success_criteria: test runs, commits, measurements. -->
- tools/pomar test src: 723 passed, 0 failed (box3d.sh test 92 passed); tools/check clean; tools/smoke 2 passed. bindings_test holds each rule (trigger zone, rescale, key steer rise/fall/half-lock/reverse/stop-on-goal, stick untouched, handbrake, press latch, chase view) and each was run against a mutation that failed it; devices_test drives a virtual pad for unplug-to-zeros, press latch and chase readings.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] learning: five dimensions - toolchain: tools/pomar test needs physics/box3d.sh test run first in a fresh build folder; development friction: a pomar fn returning a type of its module must be declared on the type (fn T.name), bare bool arguments warn so tests name them; FFI: SDL virtual joystick buttons coalesce between updates, a test must pump between a press and its release; correctness: a coalesced press and release is never seen, so latch on the down event; performance: none seen; separation from Box3D: input touches none of it.
- [ ] backlog: owner to judge keyboard steering feel (0.35 s rise, 0.2 s fall, half lock at 20 m/s) and the pad's button layout on a real pad (B-ATUWHLHXZDVQNXX2)

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 input bindings, controls and tests done; presses latched, not yet acted on
