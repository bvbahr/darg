---
created: 2026-12-16
---

# B-FPSMVYZSMPXNBSR4 Slice briefs name a branch git can hold and expect a worktree to track it under a local name

## Why
S1's brief named the branch pomar/toolchain-loop-ci, which cannot exist beside the branch pomar (git keeps refs as files), and asked for `git checkout -B` of a branch another worktree already held, which git refuses. Each later slice of the pomar line would meet both.

## Done-when
- The lead's brief template names slice branches pomar-<slice> and tells a worker in a worktree to push a local branch to that name

## Notes
- S1 worked on local s1-window and pushed to origin pomar-toolchain-loop-ci.
