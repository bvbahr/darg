---
status: accepted
date: 2026-12-17
read_if:
  - speeding up the parity tests
  - sharing state between C3 test cases
refs:
  - src/sources_tests/parity_tests.c3
---

# D-IYT6K6F75JKW5H4Z Scrap sharing one manifest parse across the parity tests: it saves about 1 s of 18

## Context
B-4AXCSUWI3JC6VX6G asked the 27 parity cases to share one parse of the 4.6 MB manifest. The attempt (branch c3-manifest-parse, 72ddf3e) shared the compacted text through a module-level value on the libc allocator with a finalizer, because the runner's leak check counts every `mem` block that outlives its case and a parse's nodes die with the case's pool.

## Decision
Scrapped unmerged. The branch stays on the remote until the owner says otherwise.

## Why
It saved about 1.1 s of CPU time in 18. The rest of each case's cost is in the product: the assembly parses the manifest itself, twice per case. Process-wide test state on a second allocator is a cost to every later reader, and that saving does not pay for it. The saving that matters lies in the assembly (B-D5PXHGVYSTAXVBEJ).

## Consequences
The parity cases stay independent, each parsing what it uses. A faster suite comes from letting the assembly take a parsed manifest.
