---
phase: execute
parent: U-CYOKJ7DQOPD7RTFN
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - S5a has taken each note in hand
  - Acceleration, braking and cornering at road speed (100 km/h) have gates on the 4x4, each derived from skelly's values or a stated physical bound, at the game's step
  - A slip-angle sweep at fixed speeds measures side-slip against lateral acceleration; the decision whether the tyre needs a slip curve is recorded, and lean, grip and slide are progressive by a stated measure
  - Each grip patch's effect on braking and cornering is gated
  - Coasting applies the air drag skelly's values imply, the transfer case's ranges are decided and the gearing makes sense against skelly, and the owner's 80 km/h in 1st is explained
  - The owner's off-centre drift question has an answer with measurements and options, on a dert sheet
  - The owner judges the road feel on a dert sheet, against an identified build and tuning
---

# slice/road-and-surfaces

## Purpose
Make the 4x4 right on paved ground at road speed: acceleration, braking and cornering, progressive lean, grip and slide, and the grip patches; take the owner's first-drive feel notes in hand and answer their off-centre drift question.

## Scope
In: TODO
Out: TODO

## Context & constraints
TODO: what is already true, what must stay true, resources available.

### Origin
Promoted from backlog: B-LPYD3IR6FZRSRQFG S5a input: the owner's first-drive feel notes

### Why
The owner's first drive of the 4x4 (sheet s4-feel), verbatim:

> overall, i feel when playing that the coasting has too low drag and that the car understeers too much on all surfaces
> engine power and gearing is off
> it reaches 80 km/h in 1st gear. I don't think that makes sense

### Done-when
- S5a has taken each note in hand

### Notes
- Gears 2.9 / 1.9 / 1.4 / 1.0 / 0.8, reverse 2.6, final drive 3.5; tyre rolling radius 0.375 m; redline 5200 rpm; rolling resistance 0.015.
- Speed at the redline, v = 5200 rpm / (ratio x 3.5) x 2 pi / 60 x 0.375: 1st 72.4 km/h, 2nd 110.5, 3rd 150.0, 4th 210.0, 5th 262.5, reverse 80.8.
- 1st tops out at 72.4 km/h by the gearing; what the owner read as 80 km/h in 1st is not yet explained (the wheel's spin lead is 1.5% at the game's 240 Hz, L-7GPZS5R3EZML2HV3).
- Skelly has a transfer case with a low range of 2.7213 (the golden's lowRange). darg reads it (vehicle::low_range) but the drive does not use it, so the car always runs in high range; in low range 1st would top out at 26.6 km/h.
- vehicle_tuning's drag_coefficient and air_density are read, but no air drag is applied: coasting loses only rolling resistance.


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
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
