---
status: accepted
date: 2026-12-17
read_if:
  - briefing a worker or reviewer
  - choosing which gates a fix must run
  - a merge into c3 conflicts in a unit's STATE.md
refs:
  - AGENTS.md
  - .githooks/pre-commit
supersedes:
  - D-U6BGMN6YUIDSOTUP
---

# D-O24LY7VQBRAFIUMH The review's end is dev-drive's; darg keeps light gates for records-only fixes and one STATE.md block per PR

## Context
On the C3 line's milestone 1, most of the drive's time went to review-and-fix rounds. Each round re-ran every gate, even for records-only fixes. Every merge into c3 also made the unit's other open PRs conflict in STATE.md, and a conflicting PR gets no CI run. On 2026-12-17 the owner chose three remedies for darg (D-U6BGMN6YUIDSOTUP). Later that day the owner approved new dev-drive rules on a dert sheet. The skill now bounds a review on its own: one fix round, one verification of the fixes only, findings below medium filtered into the backlog in groups, and re-scoping for a medium or high still open after that. It also has a `light-test` key and a one-writer rule for records. This record keeps only what is darg's own.

## Decision
- **How a review ends is the skill's.** darg adds no rule of its own on top of it. A medium or high finding still open after the verification stops the change for re-scoping, not for another round.
- **Light gates for records-only fixes.** A fix that changes no code, test, task or content runs only `mise run check` and `dp check`. The pre-commit hook runs both anyway.
- **One STATE.md block per PR.** Each PR writes its evidence, its counts and its log lines under its own heading in the unit's STATE.md. The lead owns `## Next` and the shared lines.

## Why
- **The review's end.** The owner approved one rule for every repo the skill drives. A darg copy of it would drift.
- **Light gates.** A records-only change cannot move a test result, and `check` and `dp check` are the gates that read records. The rule stays here until AGENTS.md carries it as a `## Drive` `light-test` line.
- **Per-PR blocks.** Separate blocks stop two branches from editing the same lines, so a merge into c3 no longer holds back the other PRs' CI. This is the skill's one-writer rule applied to a unit's STATE.md. A merge driver such as `union` was not chosen, because GitHub's mergeability check, which decides whether CI runs, ignores it.

## Consequences
- **What the lead does:** each brief names the PR's block and tells the worker not to edit `## Next` or another PR's block. A records-only fix's brief names the light gates.
- **What it rules out:** a code, test, task or content change still runs every gate. A review no longer runs round after round until only lows are left.
