---
date: 2026-12-17
read_if:
  - you change where or how the import check builds its backstop
  - a build folder piles up under DARG_BUILD
refs:
  - tools/check-imports.py#backstop_in
  - mise-tasks/check-imports
---

# L-PWUOIP5KZMHSCWD6 The import check's backstop build was no cache: rebuilt each run, it is made and removed per run

## Observation
The import check's backstop build was keyed by the checkout's path under $DARG_BUILD, as if it were a cache, but stage_program wiped and re-staged it on every run: a second run in the same checkout took as long as the first (37.6 s, 38.7 s). Nothing removed it, so every worktree left about 67 MB behind, and some 200 of them piled up in a day.

## Why it matters
A build folder that is rebuilt from nothing each run buys nothing by surviving it, and naming it after the checkout only multiplies what is left behind. Making it per run, in a fresh folder the check removes itself after a pass, a refusal, an error, a SIGINT or a SIGTERM (the signals are held back while it makes and removes the folder), and fails the check when it cannot remove it, keeps concurrent checks apart and otherwise leaves nothing behind. A folder it cannot remove (reported as a refusal), and one stranded by a signal it does not handle, a SIGKILL among them, stay. Whoever wants the backstop faster should make it reuse its build first, and only then give it a lasting home.
