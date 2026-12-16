---
date: 2026-12-16
read_if:
  - you verify a fetched file's digest in pomar
  - you write the evaluation of pomar
refs:
  - src/content/tar_test.pmr
---

# L-CX5FZW2CLUG6IQUQ pomar's std has no SHA-256: a test matches an archive entry by CRC-32 and length

## Observation
pomar's std has no SHA-256, so a test that checks one entry of the real vehicle pack matches it by its CRC-32 and length, while S1's fetch step verifies the archive by sha256.

## Why it matters
The two checks use different digests, so a test cannot quote the fetch step's figure. A std digest would let them share one, and until then the entry's sha256 is kept beside the test for that day.
