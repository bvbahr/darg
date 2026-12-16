---
date: 2026-12-16
read_if:
  - you write or change a CI workflow, or its container's packages
  - a CI step fails on a tool the host has and the image lacks
refs:
  - .github/workflows/c3.yml
  - toolchain/apt-packages.txt
---

# L-VVDFF5RVFTKB2NMH A replay of the CI job in docker with the pinned image finds what the container lacks before GitHub does

## Observation
Running the job's steps in docker with the same pinned image showed what the Debian container lacks (the `file` package for reuse, then make) before the first push, so GitHub's run did not have to find it.

## Why it matters
A pushed workflow costs a round trip each time and a failing one hides the next missing package behind the first. Replay it first.
