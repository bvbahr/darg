---
date: 2026-12-16
read_if:
  - you handle input, gamepads or window events
  - you write the evaluation of pomar
refs:
  - src/input/devices.pmr#pump
  - src/input/devices_test.pmr
---

# L-RO45IZVQDPFNZUGU SDL3 and its pomar binding in S1: event-queue ownership, trigger rest values, gamepads announced at start

## Observation
- SDL3: a trigger axis's first value at full travel is taken for where it rests, so a virtual pad's trigger set before the first pump reads 0.
- SDL3: gamepads already plugged in are announced as just added once the gamepad subsystem starts, so no start-up scan is needed.
- SDL3: SDL_GetKeyboardState is current only while something drains events.
- The SDL3 binding shipped with pomar: sdl3::GlWindow.poll swallows every event it reads, gamepad arrivals and departures included (D-VCNLNL5GXSESFLWG).

## Why it matters
These are SDL3's and its binding's, not pomar's language, and the evaluation keeps them apart. They explain why devices drains the queue itself and why the virtual-pad tests pump before setting a trigger.
