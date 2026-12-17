---
date: 2026-12-17
read_if:
  - you size a test arena that loads the 4x4
refs:
  - src/assets/classic_fixture.pmr#W_4X4_BYTES
---

# L-TWFPA7QW46CPPUYG Loading the 4x4 into a test arena peaks near 107 MB

## Observation
Loading the 4x4's vehicle and its assembly peaks at 107,428,784 bytes, in both debug and release. The 64 MB arenas the box car's tests used are too small for it.

## Why it matters
A test that loads the 4x4 needs an arena derived from that peak, with a margin written down (P7). `classic_fixture::W_4X4_BYTES` has the worked figure. The peak has to be measured again if the vehicle's assets or the loader change.
