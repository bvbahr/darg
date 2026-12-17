---
date: 2026-12-17
read_if:
  - re-encoding a loaded document, or bounding a document's size after a round trip
refs:
  - src/loader/tuning_source.pmr#read
---

# L-6DPLDPNDEX3A5GVO pomar's JSON encoder can lengthen a document that was within its limit as written

## Observation
pomar's encoder writes `\b` and `\f` as six-byte `\u` escapes. A document within a size limit as written can therefore exceed it once re-encoded. The tuning source hands over the text in effect, never a re-encoding of it.

## Why it matters
A limit checked on the written text holds only for that text. Do not check a size limit on a re-encoded document, nor hand one onward expecting the limit to hold. This stops holding if pomar's encoder writes the short escapes.
