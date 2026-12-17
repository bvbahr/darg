---
created: 2026-12-17
---

# B-DATZJ62AIO6KCF4V check-imports leaves a backstop build folder for every checkout it ever ran in

## Why
check-imports builds its backstop in a folder keyed by the checkout's path, and nothing removes it: every worktree a drive makes leaves one behind. On 2026-12-17 the build root held 285 of them, 19 GB, about 67 MB each; the lead removed the 203 older than three hours by hand.

## Done-when
- a check leaves no per-checkout backstop folder behind once it ends (pass or fail), or the folders are bounded without anyone removing them by hand
- two checks running at once in different worktrees still do not share or clobber a folder

## Notes
TODO
