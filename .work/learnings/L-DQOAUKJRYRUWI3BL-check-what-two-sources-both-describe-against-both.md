---
date: 2026-12-16
read_if:
  - you add a parity check between the pinned sources
  - you write a lookup keyed by an id from content
refs:
  - src/content/parity.pmr
---

# L-DQOAUKJRYRUWI3BL Check what two sources both describe against both: one-source checks let a pin that moves only the other go unseen

## Observation
Stowage and the wheel radius were each read from the sidecar alone, and the astra review found both: a pin that moved only vehicles.json would have gone unseen. Likewise an id the resolver looks fittings up by must be unique at read, or a renamed fitting resolves to another, and for a path check "absent" and "wrong kind" are different outcomes where only absence may skip a test. A cache named by its digest proves nothing about its contents, so a hit is verified every time.

## Why it matters
The parity design's worth is that each fact is read twice; the review rounds on #16 and #12 were each a fact read once.
