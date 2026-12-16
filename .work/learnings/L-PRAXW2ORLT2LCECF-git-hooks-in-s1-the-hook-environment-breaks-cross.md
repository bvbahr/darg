---
date: 2026-12-16
read_if:
  - you change the git hooks or mise-tasks/install-hooks
  - you write the evaluation of pomar
refs:
  - .githooks/lib
  - .githooks/pre-push
  - mise-tasks/install-hooks
---

# L-PRAXW2ORLT2LCECF Git hooks in S1: the hook environment breaks cross-repo tools, a shared hooksPath leaks across worktrees, and only the push location knows what it holds

## Observation
- git exports GIT_DIR and GIT_INDEX_FILE into hooks, which broke dev-proc's refs into other repos; .githooks/lib drops them and gives GIT_INDEX_FILE back only to what reads the staged snapshot.
- core.hooksPath in the shared config made every worktree run another line's hooks. A per-worktree setting needs extensions.worktreeConfig, honoured only from the clone's own config; in a clone with one worktree, `git config --worktree` without it writes the shared config silently.
- Remote-tracking refs go stale when a branch is deleted elsewhere, a push by URL has none, and a remote's pushurl may differ from where it fetches. Only `git ls-remote` of the hook's second argument says what the push destination holds.
- A push to a new remote makes all history outgoing; commits from before the checks existed cannot pass it, so the checks start at the commits that brought it in.

## Why it matters
Friction that is git's, not pomar's, and the evaluation keeps it apart. It is why the hooks look as they do; each point came from a review finding or a broken run.
