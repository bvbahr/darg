---
status: accepted
importance: structural
date: 2026-12-16
read_if:
  - you change the CI job, the system packages or the SDL3 version
  - you add a platform or a library to CI
refs:
  - .github/workflows/pomar.yml
  - toolchain/apt-packages.txt
---

# D-7BBKXTFJTUQJVHSQ CI runs in a Debian 13 container pinned by digest, with SDL3 3.2.10 from Debian's package

## Context
D-DZYKDUKDU4SMWJHG gives the pomar line a CI job of its own on GitHub. The renderer spike (U-N7KCLZ2K4L2NWWTC) proved SDL3 3.2.10 with Mesa; Ubuntu 24.04, GitHub's runner, has no SDL3 package at all.

## Decision
The job runs in a debian:trixie-slim container locked by digest on ubuntu-24.04. libsdl3-0 and libsdl3-dev are locked to 3.2.10; the other packages are named but not locked. SDL3 is not built from source here (D-GLYVNFVVMUSZ3XRD covers a later source build).

## Why
Debian 13 packages the SDL3 the spike proved, so the container gives CI and a developer's host the same library with no build of it. A version lock on every package would break CI at Debian's next security update, which drops the superseded version, so only the one library whose version the program depends on is locked.

## Consequences
- The bare-named packages (compiler, Mesa, Xvfb) can change between runs, since `apt-get update` fetches the day's indexes; the owner chose to keep them floating rather than freeze them through snapshot.debian.org (2026-12-16), so a CI failure with no change in the repo is read against this first.
- A Debian SDL3 fix release fails CI until toolchain/apt-packages.txt names it.
