---
date: 2026-12-16
read_if:
  - you change CI or the checks
  - you set up a host to build darg
refs:
  - toolchain/apt-packages.txt
  - .github/workflows/ci.yml
---

# L-6LCK7XGZGTJRWDGQ goose check fetches packages without building their C

## Observation
`goose check` fetches a package but does not build its C, so the checks and headless tests need no system packages; building gfx needs SDL's development packages (toolchain/apt-packages.txt).

## Why it matters
It is why CI can run checks and tests first on a bare runner, and why a host without those packages still checks and tests.
