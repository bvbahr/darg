---
date: 2026-12-16
read_if:
  - pushes to a pull request start no CI run
  - a slice branch lives long beside main
refs:
  - .github/workflows/ci.yml
---

# L-2YCOL7CEIZYZ6R2A A conflicting pull request gets no CI run

## Observation
GitHub starts no pull_request run for a pull request that conflicts with its base, since it cannot build the merge commit; pushes then look ignored.

## Why it matters
A long-lived slice branch drifts into conflict when its unit's documents change on main, so merge main in (rather than rebase, when others build on the branch) before expecting CI.
