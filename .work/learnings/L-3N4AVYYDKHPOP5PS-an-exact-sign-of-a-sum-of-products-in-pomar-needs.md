---
date: 2026-12-16
read_if:
  - you add exact or error-free arithmetic in pomar
  - you change the compiler flags the binding's replay assumes
refs:
  - physics/exact.pmr
---

# L-3N4AVYYDKHPOP5PS An exact sign of a sum of products in pomar needs Dekker's split and expansions, and a fused multiply-add breaks a rounded error term

## Observation
pomar's std has no fma or 128-bit integer, so deciding the sign of a sum of products exactly (a tensor's determinant) took Dekker's split and Shewchuk's expansions in f64. A product kept as a rounded value plus an error term is not safe under fma contraction: under -mfma -ffp-contract=fast the error term was wrong in every one of 2,000,000 random products, and none under the pinned flags. The four exact partial products of 26-bit halves, nothing rounded, were exact in all cases under both. pomar's C build uses ISO mode with no -march, and Box3D builds with -ffp-contract=off, so nothing fuses today.

## Why it matters
Correctness here must not rest on a compiler flag; the f32 replays of Box3D's own arithmetic still assume its flag.
