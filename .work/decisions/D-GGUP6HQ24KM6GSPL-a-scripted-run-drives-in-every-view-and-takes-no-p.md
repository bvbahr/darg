---
status: accepted
date: 2026-12-16
read_if:
  - you change what a script or the devices tell the car in a view
  - you add a capture of a view that does not drive
refs:
  - src/drive/pilot.pmr#told
  - src/drive/pilot.pmr#presses_taken
---

# D-GGUP6HQ24KM6GSPL A scripted run drives in every view and takes no press from a device

## Context
The slice's design has only the chase view drive the car from the devices. Capturing every view needs the same driven run in each.

## Decision
A scripted run drives in every view and takes no reset or restart press from a device. Devices drive only in Chase and give IDLE in the other views.

## Why
A capture of Orbit or Home of a car that stands still shows nothing of the drive, and a physical press would let the run of a capture differ from the script's own; the script is the one source of commands and presses, as D-3HXIK776YJZPUUJP says.

## Consequences
- The exception is tested on the effective command in src/assets/pilot_test.pmr.
