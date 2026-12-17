---
created: 2026-12-17
---

# B-D5PXHGVYSTAXVBEJ Let the assembly take a parsed manifest, so the parity tests stop parsing 4.6 MB twice per case

## Why
Each of the 27 parity cases spends 0.3 to 0.4 s, mostly inside `assembly::assemble`. It parses the 4.6 MB manifest once for the accepted baseline and again for the refusal. Sharing the test's own parse saved only about 1 s (D-IYT6K6F75JKW5H4Z). The remaining cost can only be cut where the product parses.

## Done-when
- The assembly can be given an already parsed manifest, and the game's path still parses it once.
- `mise run test-sources` is measured before and after on a quiet host, and the saving is recorded.

## Notes
