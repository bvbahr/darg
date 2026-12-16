---
date: 2026-12-16
read_if:
  - you write tests in darg
  - you size an arena for parsing
  - you write the evaluation of pomar
refs:
  - src/main_test.pmr
  - src/render/camera_test.pmr
  - src/content/reader.pmr#read_bytes
---

# L-KXW7PNLK3NMGFBTO Correctness in S1: pomar's checker caught slips before runs; std/json reads a full arena as bad JSON; GL handedness needs its own tests

## Observation
- pomar: every test passed on its first run once it compiled. The checker caught what passes silently elsewhere: a let mut never changed, an undeclared op::eq on a struct compared in a test, unused imports and private functions, each ownership slip in the window code.
- pomar std: json::as_int returns none for 50.5, so an integer key is refused as 'must be an integer'.
- pomar std: std/json reports a full allocator as BadJson "JSON does not fit in the allocator" from checked_array while keep panics, so an arena too small for a document can read as malformed JSON. The dense-document test passed with a halved allowance until it also required each shape to parse.
- GL, not pomar: winding is tested by signed volume, and camera handedness (world +x left shows screen left) by projecting points, since a mirrored view passes every other test.

## Why it matters
Evidence for the evaluation's correctness dimension, pomar apart from GL. The std/json point is why a size test must assert what was parsed, not only that a loader refused.
