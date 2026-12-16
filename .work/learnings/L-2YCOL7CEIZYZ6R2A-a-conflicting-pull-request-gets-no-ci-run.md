---
date: 2026-12-16
read_if:
  - pushes to a pull request start no CI run
  - a slice branch lives long beside its PR's base branch
refs:
---

# L-2YCOL7CEIZYZ6R2A A conflicting pull request gets no CI run

## Observation
GitHub starts no pull_request run for a pull request that conflicts with its base, since it cannot build the merge commit; pushes then look ignored.

## Why it matters
A long-lived slice branch drifts into conflict when its unit's documents change on the PR's base branch, so merge that base branch in (rather than rebase, when others build on the branch) before expecting CI.
