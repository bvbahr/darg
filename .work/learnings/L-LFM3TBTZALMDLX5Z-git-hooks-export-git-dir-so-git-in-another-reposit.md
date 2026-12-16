---
date: 2026-12-16
read_if:
  - you write or change a git hook
  - a ref or submodule reads as missing only during a commit
  - a check passes in a shell and fails under git rebase --exec
  - you write a test that runs git in a repository of its own
refs:
  - .githooks/pre-commit
  - mise-tasks/pins#without_repository
  - mise-tasks/pins-test#isolated
  - mise-tasks/hook-test
---

# L-LFM3TBTZALMDLX5Z Git hooks export GIT_DIR, so git in another repository acts on the committing one

## Observation
Git runs hooks with GIT_DIR and GIT_INDEX_FILE exported, so a git command a hook runs in another repository (a submodule, a fetched package, dev-proc's lookups of sibling repos) acts on the committing repository instead.

## Why it matters
The symptom is far from the cause: refs into skelly read as "file not found" during commits only. The pre-commit hook clears both before anything else, and honours an alternate index only where it compares the committed snapshot.

## Beyond hooks
`git rebase --exec` exports GIT_DIR too, which is why `mise run check` failed inside a rebase: the pin check read the surrounding repository for the submodule. The same leak turns a test's fixture repositories into writes on the real one: an unguarded pins-test run with GIT_DIR exported committed its stand-in sources onto the real branch, and likely set core.bare in the shared config. Anything that runs git in a repository of its own therefore drops what names a repository (the pin check) or every GIT_* variable (the tests), and a test of that is first tried against a disposable outer repository, never the real checkout.
