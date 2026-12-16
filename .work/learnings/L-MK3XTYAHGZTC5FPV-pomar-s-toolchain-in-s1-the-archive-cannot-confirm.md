---
date: 2026-12-16
read_if:
  - you script a pomar fetch, test or build
  - you write the evaluation of pomar
refs:
  - tools/pomar
  - toolchain/pomar.pin
---

# L-MK3XTYAHGZTC5FPV pomar's toolchain in S1: the archive cannot confirm its commit, and pomar test takes a project folder only

## Observation
- The release archive runs in place: tools/pomar fetches, digest-checks and unpacks it into a digest-keyed cache in 2 s, and reruns in 14 ms.
- `pomar --version` prints only 'pomar 0.1.0', so the commit in the pin is provenance; nothing in the archive confirms it. The archive's sha256 is the check.
- `pomar test` takes the project folder only: a single module file fails with 'cannot read module …', since imports resolve from the file's folder.
- A folder module (src/render) shares private names across its files; its tests are its _test files.
- pomar's C object cache follows XDG_CACHE_HOME, which tools/env points under DARG_BUILD.

## Why it matters
Evidence for the evaluation's toolchain dimension, pomar alone. It is why the pin's digest, not the version, is what tools/pomar verifies, and why every tool hands pomar src rather than a file.
