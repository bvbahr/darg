---
created: 2026-12-16
---

# B-LPYD3IR6FZRSRQFG S5a input: the owner's first-drive feel notes

## Why
The owner's first drive of the 4x4 (sheet s4-feel), verbatim:

> overall, i feel when playing that the coasting has too low drag and that the car understeers too much on all surfaces
> engine power and gearing is off
> it reaches 80 km/h in 1st gear. I don't think that makes sense

## Done-when
- S5a has taken each note in hand

## Notes
- Gears 2.9 / 1.9 / 1.4 / 1.0 / 0.8, reverse 2.6, final drive 3.5; tyre rolling radius 0.375 m; redline 5200 rpm; rolling resistance 0.015.
- Speed at the redline, v = 5200 rpm / (ratio x 3.5) x 2 pi / 60 x 0.375: 1st 72.4 km/h, 2nd 110.5, 3rd 150.0, 4th 210.0, 5th 262.5, reverse 80.8.
- 1st tops out at 72.4 km/h by the gearing; what the owner read as 80 km/h in 1st is not yet explained (the wheel's spin lead is 1.5% at the game's 240 Hz, L-7GPZS5R3EZML2HV3).
- Skelly has a transfer case with a low range of 2.7213 (the golden's lowRange). darg reads it (vehicle::low_range) but the drive does not use it, so the car always runs in high range; in low range 1st would top out at 26.6 km/h.
- vehicle_tuning's drag_coefficient and air_density are read, but no air drag is applied: coasting loses only rolling resistance.
