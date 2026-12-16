---
date: 2026-12-16
read_if:
  - you write or change a git hook
  - a ref or submodule reads as missing only during a commit
refs:
  - .githooks/pre-commit
---

# L-LFM3TBTZALMDLX5Z Git hooks export GIT_DIR, so git in another repository acts on the committing one

## Observation
Git runs hooks with GIT_DIR and GIT_INDEX_FILE exported, so a git command a hook runs in another repository (a submodule, a fetched package, dev-proc's lookups of sibling repos) acts on the committing repository instead.

## Why it matters
The symptom is far from the cause: refs into skelly read as "file not found" during commits only. The pre-commit hook clears both before anything else, and honours an alternate index only where it compares the committed snapshot.
