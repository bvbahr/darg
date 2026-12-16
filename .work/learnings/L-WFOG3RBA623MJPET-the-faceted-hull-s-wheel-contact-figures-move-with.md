---
date: 2026-12-16
read_if:
  - you quote a hull wheel's swing or hub offset
  - you choose the wheel contact shape
refs:
  - physics/wheel_contact_test.pmr
---

# L-WFOG3RBA623MJPET The faceted hull's wheel contact figures move with the rig's start and ground length

## Observation
Moving #24 rig's ground length and start together changed the held hull's swing at 60 Hz and 30 m/s from 34.6 to 22.2 mm, and its largest hub offset at 240 Hz and 30 m/s from 20.1 to 45.9 mm. Sphere and capsule figures did not move this way.

## Why it matters
A faceted hull's figures depend on where its facets meet the ground, so one run's hull row is one sample, not a property. W's wheel contact shape decision quotes #24's table and must read the hull figures as samples.
