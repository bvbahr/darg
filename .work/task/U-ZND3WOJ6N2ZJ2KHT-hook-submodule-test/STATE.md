---
phase: finalize
parent: U-VZCXZTHN4IJ3PDPF
owner:
  - BR
  - claude
created: 2026-12-16
success_criteria:
  - A test commits in a real repository with the submodule and shows the hook's copy carries the sources at the gitlink revision, and that a wrong revision there is refused.
---

# task/hook-submodule-test

## Purpose
A hook that stopped handing the checks the pinned Box3D sources would go unseen until a commit failed for the wrong reason; this shows it in real commits.

## Scope
In: `mise-tasks/hook-test`, run by `mise run check` (so by CI); the pins checks' git calls losing the repository a hook or rebase exports.
Out: the pre-push side (the C3 line has none); changing the hook's behaviour.

## Context & constraints
The hook cuts a copy of the index, archives the submodule at the gitlink into it and runs the checks there with DARG_BOX3D_GITLINK. The test needs no network: its submodule is a local toy repository, and its repositories live under DARG_OUT, never /tmp or the checkout. mise and dp are stood in for; the hook and the pin check are the real files.

### Origin
Promoted from backlog: B-7GZICWBD46TS6556 A hook test that the pre-commit snapshot carries the Box3D submodule at its gitlink revision

### Why
`mise-tasks/pins-test` covers the pin check's own refusals but nothing covers the pre-commit hook handing the check the pinned Box3D sources, so a hook that stopped doing so would go unseen until a commit failed for the wrong reason. Cues: `.githooks/pre-commit`, `mise-tasks/pins-test`; pomar's tools/test-hooks holds the same on its line.

### Done-when
- A test commits in a real repository with the submodule and shows the hook's copy carries the sources at the gitlink revision, and that a wrong revision there is refused.

### Notes
Learned from pomar's tools/test-hooks: a two-revision toy submodule, the checkout kept at the other revision, a check stub that logs what the copy holds.


## Next
Finalize: harvest, close.

## Evidence
- `mise-tasks/hook-test` attempts four real commits, two of which are made and two refused by the hook: gitlink and checkout at the recorded revision passes; checkout at another revision still hands the checks the gitlink's sources; a gitlink the record does not name is refused (`is pinned at X, not the recorded Y`) with the copy holding the gitlink's sources; a gitlink the checkout lacks is refused (`has no commit`).
- Hook broken (`git archive HEAD` for the revision) makes the test fail on the second and third cases.
- `mise-tasks/pins`, `pins-test` and `hook-test` pass with GIT_DIR and GIT_INDEX_FILE exported, as `git rebase --exec` does.

## Harvest
- [x] learning (into L-LFM3TBTZALMDLX5Z): `git rebase --exec` exports GIT_DIR, which made `pins` read the surrounding repository for the submodule and `pins-test` commit its stand-in sources onto the real branch; that is the rebase failure's cause. The pins checks now drop the variables that name a repository (L-LFM3TBTZALMDLX5Z holds the hook's side).
- [x] learning (into L-LFM3TBTZALMDLX5Z): the unfixed pins-test run with GIT_DIR exported ran `git init` and commits against the shared repository, the likely cause of the 19:20 core.bare=true; after the fix the same run with GIT_DIR and GIT_INDEX_FILE exported leaves core.bare false.
- [x] process (into L-LFM3TBTZALMDLX5Z): running a git-heavy test with GIT_DIR exported against the real checkout commits into it; try such a run in a throwaway clone.
<!-- Candidates found along the way. Finalize promotes or drops every unchecked item:
     - [ ] decision: …   → record decision
     - [ ] learning: …   → record learning
     - [ ] backlog: …    → record backlog
     - [ ] process: …    → retrospective (change the process, or drop it)
-->

## Log
- 2026-12-16 initialized
- 2026-12-16 phase initialize → execute
- 2026-12-16 phase execute → finalize
