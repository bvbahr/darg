---
date: 2026-12-16
read_if:
  - CI fails with no change in the repo
  - you change the CI image, the system packages or the reuse lock
  - you write the evaluation of pomar
refs:
  - toolchain/apt-packages.txt
  - .github/workflows/pomar.yml
  - tools/reuse
---

# L-QTB4UO662RKVY4CD The platform under pomar in S1: SDL3 only in a Debian container, apt drift under a pinned image, reuse wanting charset-normalizer

## Observation
- Ubuntu 24.04, GitHub's runner, has no SDL3 package; Debian 13 has 3.2.10 (D-7BBKXTFJTUQJVHSQ).
- A container image's digest fixes only the starting filesystem: `apt-get update` fetches the day's indexes, so a bare-named package can change between runs. Locking a package by version fails once Debian ships a fix, since the superseded version is dropped.
- reuse 6.3.0 from PyPI fails in a bare Debian 13 container (NoEncodingModuleError) without libmagic or charset-normalizer. It showed only when CI's steps ran in the pinned container.
- A source archive in a hash-locked pip install would fetch its build tools unlocked, so the reuse lock installs from wheels only; every locked package has a wheel for Debian 13's Python 3.13.
- actions/checkout in a container with no git downloads an archive, which serves the checks; git is installed later, for the hook tests.

## Why it matters
None of this is pomar's cost, and the evaluation must not count it as such. It is also the first place to look when CI breaks without a code change.
