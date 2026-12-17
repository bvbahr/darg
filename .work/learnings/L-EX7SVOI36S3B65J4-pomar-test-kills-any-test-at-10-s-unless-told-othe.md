---
date: 2026-12-17
read_if:
  - a pomar test fails with a timeout under load
  - adding a slow test
refs:
  - mise-tasks/test
---

# L-EX7SVOI36S3B65J4 pomar test kills any test at 10 s unless told otherwise

## Observation
`pomar test` gives every test a 10 s deadline by default, and `--timeout 0` turns it off. With 40 busy loops on the host, four correct tests failed by that deadline alone.

## Why it matters
The deadline is a timing assertion hidden in every test, so a loaded host fails correct code. darg's suites pass `--timeout 0` (D-UHUV5DQKHQWUEAN4). A hung test is then caught by CI's job timeout instead. This stops holding if pomar changes its default or its flag; check `pomar test --help` after a pin bump.
