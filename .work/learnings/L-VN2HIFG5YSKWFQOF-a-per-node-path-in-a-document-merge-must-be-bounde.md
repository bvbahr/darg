---
date: 2026-12-17
read_if:
  - writing a path, trail or message for every node of a parsed document
  - bounding memory of a content loader against a malformed override
refs:
  - src/content/override.pmr#merged
  - src/content/override.pmr#path_of
---

# L-VN2HIFG5YSKWFQOF A per-node path in a document merge must be bounded by the input's bytes

## Observation
A path written out for every value of a document costs the length of a long key once per value beneath it. A key of 16000 `\b` is 96 KB quoted; under 16000 values, with the writer's growth, that came to 9.8 GB. The merge now keeps a trail of steps and writes the path once, only when it refuses.

## Why it matters
Text built per node is bounded by what a malformed input can contain, not by what a legal document does. Hold any such text to a bound in the input's bytes. This stops holding only if the merge stops naming where it refused.
