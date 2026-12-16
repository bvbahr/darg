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
- **In:**
  - air drag; engine braking; the automatic gearbox's rule and shift time;
  - drive shares by axle load; brake balance;
  - steering to the grip;
  - gates G1–G9 on paved ground and the grip patches;
  - the drift answer and the owner's s5a-feel sheet;
  - B-XOIRITSN4EDKGIRA and B-5OBP6ABKE24XUF6S, both dropped when S5a closes.
- **Out:**
  - Low range selection, slopes, standstill on slopes, and the gear held in the air (B-DTCOKS3Q6YYFOX7M): S5b.
  - Moving contact and drag on a moving deck: S5c.
  - The slip-curve tyre: a follow-up task after the owner's choice (DESIGN approach 8).

## Context & constraints
- Box3D's tyre force is its isotropic Coulomb contact friction. Goose exposes no friction callback, so any slip curve comes from game code, through `physics::set_friction` per step.
- Skelly's values are the reference (classic 4x4 at skelly 2fef84e1).
- Gates hold at the game's step (D-2DG5BJ2GEKOAFV5T).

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
Design done (DESIGN.md, PLAN.md). Next: the lead reviews the design, and the owner answers DESIGN's "For the owner" questions. Then PLAN steps 1–4 start; they do not wait on the answers.

## Evidence
All measurements were taken with a throwaway probe, since removed. Game step (240 Hz × 8), ground 0.9 (μ 0.6975 with the tyre's 0.775), the 4x4 fixture.

- **Rig.** 1687 kg; wheelbase 2.54 m; centre-of-gravity height 0.648 m; rear share 0.495. Centre x −0.023 m. Corner shares FL 0.244, FR 0.261, RL 0.239, RR 0.256. Frontal area by skelly's rule 2.11 × 1.85 = 3.91 m².
- **Full throttle.**
  - 1st to 72.1 km/h; shifts at 72, 109, 148 and 201 km/h.
  - 0–100 km/h in 6.39 s.
  - Launch wheelspin: wheels at 53 km/h against the car's 34 km/h at 2 s.
  - Heading −0.97° and x −2.23 m at 9 s.
- **Coast from 100 km/h.** 0.143 m/s² (rolling resistance only), in 2nd.
- **"80 in 1st".** 1st is shown at 85.8 km/h 0.75 s into a full-pedal stop from 100 km/h, and at 97.5 km/h under the handbrake.
- **Steer sweeps.**
  - Peak lateral acceleration: 0.679 g at 36 km/h, 0.655 g at 72 km/h, 0.678 g at 100 km/h.
  - U at 72 km/h: 0.016° at 0.08 g, 0.08° at 0.34 g, 0.33° at 0.47 g, 1.0° at 0.59 g.
  - At the limit the front slips 3.5–4.2° and the rear 1.65°.
  - Below the limit the slip angle is 0.05° at 0.08 g: an effective stiffness of 94·Fz per rad, against skelly's 4.17·Fz.
  - Roll is linear, 0.19° to 3.06°.
- **Constant steer for a 30 m radius, speed ramped.** The radius holds at 30 m up to 0.4 g and reaches 39.9 m at 0.6 g.
- **Understeer candidates at 72 km/h**, peak lateral acceleration:

  | Change | Peak |
  |---|---|
  | base | 0.655 g |
  | centre of mass 0.3 m forward | 0.661 g |
  | centre of mass 0.3 m back | 0.639 g |
  | front tyre +10 % | 0.717 g |
  | contact 60 Hz | 0.662 g |

- **Held key**, radius done against radius asked, then front and rear slip:
  - 72 km/h (half lock): 60.2 m against 9.3 m; front slip −14.6°, rear −1.7°.
  - 100 km/h: 117 m against 11.1 m.
  - 36 km/h: 15.0 m against 7.0 m.
  - 36 km/h on ice: 111 m against 7.0 m.
  - At 0.95 of the peak's steer at 72 km/h: 77 m against 61.5 m.
- **Drift options at 9 s full throttle**, heading and sideways:

  | Option | Heading | x |
  |---|---|---|
  | none | −0.97° | −2.23 m |
  | yaw assist k = 0.5 s | −0.57° | −1.50 m |
  | yaw assist k = 2 s | −0.37° | −0.91 m |
  | yaw assist k = 8 s | −0.26° | −0.48 m |
  | 16 sub-steps | −0.70° | |
  | contact 60 Hz | −1.19° | |
  | centred centre of mass | +0.013° | 0.016 m |
  | drive shares by load | +0.11° | 0.21 m |

- **Brakes from 100 km/h**, stop time, distance and heading:

  | Setting | Time | Distance | Heading |
  |---|---|---|---|
  | full pedal | 3.14 s | 60.2 m | +103.7° (rear left locks) |
  | full pedal, centred centre of mass | 3.51 s | 63.9 m | −101.6° |
  | handbrake | 2.48 s | 58.9 m | −100.7° |
  | pedal 0.8 | 6.26 s | 86.9 m | −0.15° |
  | pedal 0.6 | not stopped at 8 s | 114.6 m | −0.20° |
  | rear ×0.7 | 5.88 s | 81.6 m | −0.13° |
  | rear ×0.5 | 6.60 s | 91.7 m | −0.11° |
  | rear ×0.7, wet 0.55 | 6.63 s | 92.3 m | −0.03° |

- **Slip-curve spike** (friction = μ·clamp(s, 0.05, 1), with s skelly's combined slip):
  - At 72 km/h: the front slip runs 0.3° → 10.3° at 0.66 g; U 0.17° → 1.23°; side-slip −7.8° at the peak.
  - At 100 km/h: peak 0.629 g.
  - 0–100 km/h in 7.19 s.
  - Drift −3.75° (x −6.75 m); with drive shares by load, +0.37°.
  - Full pedal: 103° spin with skelly's brakes, and also with the rear at 0.7.
  - Held key at 72 km/h: side-slip −45°, a spin.
  - At the peak's steer: R 82.9 m against 58.5 m.

## Harvest
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->
- [ ] decision: drive shares within an axle follow the wheels' static load shares, because the 4x4's locked halves split torque by traction (supersedes the equal 0.25 split)
- [ ] decision: the automatic gearbox follows skelly's rule (5 % margin, hold off throttle, 0.25 s shift) with over-rev protection on road speed
- [ ] decision: air drag uses skelly's rule, at the centre of mass against the full velocity, with frontal area derived from the rig
- [ ] decision: steering to the grip replaces steering by speed (after owner question 3)
- [ ] decision: the tyre stays Coulomb in S5a; a slip curve is a scheduled-friction spike with a kill criterion (after owner question 5)
- [ ] learning: Box3D's Coulomb tyre corners like a rail: 0.05° of slip at 0.08 g, 94·Fz per rad, about 22× skelly's tyre; balance changes barely move the limit, because friction is linear in load
- [ ] learning: the 4x4's hard-stop spin comes from rear lock under skelly's 900/850 brakes, not from the off-centre centre of mass
- [ ] learning: a slip curve multiplies the off-centre pull four times (−0.97° → −3.75° in 9 s), because a compliant tyre turns the yaw moment into heading
- [ ] backlog: ABS as a later alternative to brake balance
- [ ] backlog: tell S5b that drag changes J1's lip speed (B-FT6UP4XCLR5DH2AK) and that the gearbox now holds its gear off throttle (B-DTCOKS3Q6YYFOX7M)

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 design: measured coast, gearing, understeer sweeps, drift, braking and a slip-curve spike; wrote DESIGN.md and PLAN.md
